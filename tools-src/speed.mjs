// Times the browser version: node tools-src/speed.mjs --web=<folder> --scenes=tx_near,tx_line [options]
// It plays fixed scenes (walk/measure.gd) at 2560x1440 (--size=1920x1080 for another size) with the frame rate let loose, and measures every frame from the page.
//   --chip=default  ask for no particular graphics chip, the way the page did before web_head.html asked for the fast one
//   --chip=soft     no graphics chip at all: everything drawn by the processor, as a stand-in for a very weak one
//   --slow=4        the page gets a quarter of the processor (DevTools throttling)
//   --split         also time shadows, picture and lens apart on the card, and count draws and calls in each (this itself costs time)
//   --calls        time every kind of call to the card, for the ones that make the page wait (this costs time too)
//   --all          without web_calls.html, which drops the calls that change nothing
//   --profile       where the page spends its time, by function
//   --capped       leave the frame rate at the screen's 60
//   --pics=<folder> with --scenes=pics:<scenes>: one picture of each, always of the same moment
//   --args=a,b      more arguments for the game     --sec=5  seconds per scene     --json=<file>  add the results to this file, one per line
// Run it through gpu-run. BROWSER_HELPER is the module with openWindowsChrome() and launchBrowser().
import { spawn } from "node:child_process";
import { appendFileSync, mkdirSync } from "node:fs";
import { loadavg } from "node:os";
import { dirname, join } from "node:path";
import { fileURLToPath } from "node:url";

const helper = process.env.BROWSER_HELPER ?? "/home/natkins/projects/apps/n8-games/lobby/test/browser.mjs";
const { openWindowsChrome, launchBrowser } = await import(helper);
const root = join(dirname(fileURLToPath(import.meta.url)), "..");
const opt = Object.fromEntries(process.argv.slice(2).map((a) => a.replace(/^--/, "").split(/=(.*)/s).slice(0, 2)).map(([k, v]) => [k, v ?? true]));
const web = opt.web ?? join(root, "build/web");
const port = 8180 + (process.pid % 10);
const [width, height] = (opt.size ?? "2560x1440").split("x").map(Number);
const soft = opt.chip === "soft";
if (opt.pics) mkdirSync(opt.pics, { recursive: true });

/** Runs in the page before anything else: watches frames, draws and the card. */
function watch({ split, calls }) {
  const rec = { on: false, frames: [], marks: [], gpu: [], pass: {}, calls: {}, late: [], n: 0, asks: 0, chip: "", asked: null };
  let gl, ext;
  let now = "", open = null, splitting = false; // the picture being drawn into, the running timer
  const waiting = [];
  const get = HTMLCanvasElement.prototype.getContext;
  HTMLCanvasElement.prototype.getContext = function (kind, attrs) {
    const c = get.call(this, kind, attrs);
    if (kind === "webgl2" && c && this.isConnected) { // not the one Godot makes to see whether it could
      gl = c;
      this.addEventListener("webglcontextlost", (e) => console.log("LOST the graphics card: " + e.statusMessage));
      rec.asked = c.getContextAttributes().powerPreference;
      const info = c.getExtension("WEBGL_debug_renderer_info");
      rec.chip = c.getParameter(info ? info.UNMASKED_RENDERER_WEBGL : c.RENDERER);
      ext = c.getExtension("EXT_disjoint_timer_query_webgl2");
    }
    return c;
  };
  const end = () => {
    if (!open) return;
    gl.endQuery(ext.TIME_ELAPSED_EXT);
    waiting.push(open);
    open = null;
  };
  const begin = (label) => {
    const q = gl.createQuery();
    gl.beginQuery(ext.TIME_ELAPSED_EXT, q);
    open = { q, label, frame: rec.n };
  };
  if (split) {
    const P = WebGL2RenderingContext.prototype;
    const kinds = new WeakMap();
    let bound = null, flat = false, skin = false;
    for (const name of Object.getOwnPropertyNames(P)) {
      const d = Object.getOwnPropertyDescriptor(P, name);
      if (typeof d.value !== "function" || name === "constructor") continue;
      P[name] = function (...a) {
        rec.asks++;
        if (name === "beginTransformFeedback") skin = true;
        else if (name === "endTransformFeedback") skin = false;
        else if (a[0] === 0x0b71 && name === "enable") flat = false; // DEPTH_TEST: off for everything flat, like the interface
        else if (a[0] === 0x0b71 && name === "disable") flat = true;
        return d.value.apply(this, a);
      };
    }
    for (const name of ["framebufferTexture2D", "framebufferRenderbuffer", "framebufferTextureLayer"]) {
      const was = P[name];
      P[name] = function (t, at, ...rest) {
        if (bound) {
          const k = kinds.get(bound) ?? {};
          if (at === 0x8ce0) k.color = true;
          if (at === 0x8d00 || at === 0x821a) k.depth = true;
          kinds.set(bound, k);
        }
        return was.call(this, t, at, ...rest);
      };
    }
    const label = () => {
      if (skin) return "bodies";
      if (!bound) return "screen";
      const k = kinds.get(bound) ?? {};
      return !k.color ? "shadow" : k.depth ? (flat ? "flat" : "scene") : "copy";
    };
    const bind = P.bindFramebuffer;
    P.bindFramebuffer = function (t, f) {
      if (t !== 0x8ca8) bound = f; // not for reading only
      return bind.call(this, t, f);
    };
    for (const [name, at, many] of [["drawElements", 1], ["drawArrays", 2], ["drawElementsInstanced", 1, 4], ["drawArraysInstanced", 2, 3]]) {
      const was = P[name];
      P[name] = function (...a) {
        if (rec.on) {
          const l = label();
          if (l !== now) {
            now = l;
            if (splitting) {
              end();
              begin(now);
            }
          }
          const p = (rec.pass[now] ??= { draws: 0, tris: 0, calls: 0 });
          p.calls += rec.asks; // every call since the last draw was to get this one ready
          rec.asks = 0;
          p.draws++;
          p.tris += (a[0] === 4 ? a[at] / 3 : a[0] === 5 ? a[at] - 2 : 0) * (many ? a[many] : 1);
        }
        return was.apply(this, a);
      };
    }
  }
  {
    // shaders prepared while the game runs: the page stands still until each is done
    const P = WebGL2RenderingContext.prototype;
    const text = new WeakMap(), parts = new WeakMap();
    const { shaderSource, attachShader, linkProgram, getProgramParameter } = P;
    P.shaderSource = function (s, t) {
      text.set(s, t);
      return shaderSource.call(this, s, t);
    };
    P.attachShader = function (p, s) {
      parts.set(p, (parts.get(p) ?? "") + "\n" + (text.get(s) ?? ""));
      return attachShader.call(this, p, s);
    };
    P.linkProgram = function (p) {
      p.since = performance.now();
      return linkProgram.call(this, p);
    };
    P.getProgramParameter = function (p, what) {
      const out = getProgramParameter.call(this, p, what);
      if (p.since && what === this.LINK_STATUS) {
        const all = parts.get(p) ?? "";
        const names = [...new Set([...all.matchAll(/^#define (\w+)\s*$/gm)].map((m) => m[1]))].filter((k) => /^(DISABLE_|USE_|MODE_|RENDER_|BASE_|ADDITIVE|INSTANC|BLEND|SHADOW)/.test(k));
        const own = [...all.matchAll(/uniform[^;]* m_(\w+)/g)].map((m) => m[1]).slice(0, 6).join(",");
        if (rec.on) rec.late.push([p.since, performance.now() - p.since, names.join(" ") + " | " + own]);
        p.since = 0;
      }
      return out;
    };
  }
  if (calls) {
    const P = WebGL2RenderingContext.prototype;
    for (const name of Object.getOwnPropertyNames(P)) {
      const d = Object.getOwnPropertyDescriptor(P, name);
      if (typeof d.value !== "function" || name === "constructor") continue;
      P[name] = function (...a) {
        const t = performance.now();
        const out = d.value.apply(this, a);
        if (rec.on) {
          const c = (rec.calls[name] ??= [0, 0, 0]);
          const ms = performance.now() - t;
          c[0]++;
          c[1] += ms;
          c[2] = Math.max(c[2], ms);
        }
        return out;
      };
    }
  }
  const raf = window.requestAnimationFrame.bind(window);
  let last = 0;
  window.requestAnimationFrame = (f) =>
    raf((t) => {
      const a = performance.now();
      const timing = rec.on && ext && gl && !open;
      if (timing) {
        now = "";
        splitting = split;
        begin(split ? "start" : "all");
      }
      f(t);
      if (rec.skip) {
        rec.skip = false;
        if (timing) end();
        last = 0;
        return;
      }
      if (timing) {
        end();
        splitting = false;
      }
      const b = performance.now();
      if (rec.on) {
        rec.frames.push([a, last ? a - last : 0, b - a]);
        rec.n++;
      }
      last = a;
      while (waiting.length && gl.getQueryParameter(waiting[0].q, gl.QUERY_RESULT_AVAILABLE)) {
        const w = waiting.shift();
        if (!gl.getParameter(ext.GPU_DISJOINT_EXT)) rec.gpu.push([w.frame, w.label, gl.getQueryParameter(w.q, gl.QUERY_RESULT) / 1e6]);
        gl.deleteQuery(w.q);
      }
    });
  const log = console.log;
  console.log = function (...a) {
    const s = String(a[0] ?? "");
    if (s.startsWith("MEASURE begin")) {
      rec.asks = 0;
      Object.assign(rec, { on: true, frames: [], marks: [], gpu: [], pass: {}, calls: {}, late: [], n: 0 });
      last = 0;
    } else if (s.startsWith("MEASURE skip")) rec.skip = true; // the test set something up here, which is not the game
    else if (s.startsWith("MEASURE step")) rec.marks.push([performance.now(), s.slice(13).trim()]);
    else if (s.startsWith("MEASURE end")) {
      rec.on = false;
      log("RESULT " + JSON.stringify(rec));
      for (let e, i = 0; i < 8 && (e = gl.getError()); i++) log(`WebGL: getError says 0x${e.toString(16)} by the end of ${s.slice(12, 40)}`); // it waits for the card, so not while timing
    }
    return log.apply(console, a);
  };
}

const at = (list, p) => (list.length ? [...list].sort((a, b) => a - b)[Math.min(list.length - 1, Math.floor(list.length * p))] : 0);
const mean = (list) => (list.length ? list.reduce((a, b) => a + b, 0) / list.length : 0);
const r = (x, n = 1) => Number(x.toFixed(n));

/** Milliseconds as [mean, 95%, 99%, longest]. gap: from one frame to the next. work: the longer of script and card, which run side by side. */
function report(scene, raw, extra) {
  const four = (l) => [mean(l), at(l, 0.95), at(l, 0.99), at(l, 1)].map((x) => r(x));
  const gaps = raw.frames.slice(1).map((f) => f[1]).filter((g) => g > 0);
  const script = raw.frames.slice(1).map((f) => f[2]);
  const cards = {};
  for (const [frame, , ms] of raw.gpu) cards[frame] = (cards[frame] ?? 0) + ms;
  const card = raw.frames.map((_, i) => cards[i]).slice(1).filter((x) => x !== undefined);
  const n = raw.frames.length;
  const out = {
    scene, frames: n, fps: r(1000 / mean(gaps), 0), over: r((100 * gaps.filter((x) => x > 16.7).length) / gaps.length, 2), gap: four(gaps), quick: [0.1, 0.5].map((q) => r([...gaps].sort((a, b) => a - b)[Math.floor(gaps.length * q)], 1)), // the quickest tenth and the middle: what other work on the PC disturbs least
    missed: r((100 * gaps.filter((x) => x > 25).length) / gaps.length, 2), // with --capped: frames that came a turn of the 60 Hz screen late, or more
    heavy: r((100 * script.filter((s, i) => Math.max(s, cards[i + 1] ?? 0) > 16.7).length) / Math.max(1, script.length), 2), // frames whose work alone takes longer than a turn
    uneven: r(mean(gaps.slice(1).map((g, i) => Math.abs(g - gaps[i]))), 2), // how much one frame differs from the next, on average
    work: four(script.map((s, i) => Math.max(s, cards[i + 1] ?? 0))), script: four(script), card: [mean(card), at(card, 0.99)].map((x) => r(x, 2)), load: r(loadavg()[0], 0), ...extra,
  };
  if (opt.split) {
    out.draws = Object.fromEntries(Object.entries(raw.pass).map(([k, v]) => [k, [r(v.draws / n, 0), r(v.tris / n / 1000, 0), r(v.calls / n, 0)]])); // draws, thousands of triangles, calls to the card
    const by = {};
    for (const [, label, ms] of raw.gpu) by[label] = (by[label] ?? 0) + ms;
    out.cardparts = Object.fromEntries(Object.entries(by).map(([k, v]) => [k, r(v / Math.max(1, Object.keys(cards).length), 2)]));
  }
  if (opt.calls) out.calls = Object.fromEntries(Object.entries(raw.calls).sort((a, b) => b[1][1] - a[1][1]).slice(0, 14).map(([k, v]) => [k, [r(v[0] / n, 1), r(v[1] / n, 3), r(v[2], 1)]])); // times a frame, ms a frame, longest
  if (raw.late.length) out.late = raw.late.map(([t, ms, what]) => `${r(ms, 0)} ms ${raw.marks.filter((m) => m[0] <= t).at(-1)?.[1] ?? ""} ${what}`); // shaders prepared while playing
  const slow = raw.frames.slice(1).filter((f) => f[1] > 16.7).sort((a, b) => b[1] - a[1]).slice(0, 8);
  out.slow = slow.map((f) => {
    const step = raw.marks.filter((m) => m[0] <= f[0]).at(-1); // the gap ends when this frame starts
    return `${r(f[1], 0)} ms${step ? `, ${step[1]} +${r((f[0] - step[0]) / 1000)} s` : ""}`;
  });
  return out;
}

/** The functions that took the most time by themselves, and with everything they called. The engine's own have numbers instead of names. */
function profile({ nodes, samples, timeDeltas }) {
  const name = (n) => (n.callFrame.functionName || "?") + (n.callFrame.functionName.startsWith("wasm") ? "" : ":" + n.callFrame.lineNumber);
  const by = new Map(nodes.map((n) => [n.id, n]));
  for (const n of nodes) for (const c of n.children ?? []) by.get(c).up = n;
  const own = {}, whole = {};
  let sum = 0;
  samples.forEach((id, i) => {
    const ms = timeDeltas[i] / 1000;
    sum += ms;
    const met = new Set();
    for (let n = by.get(id); n; n = n.up) met.add(name(n));
    own[name(by.get(id))] = (own[name(by.get(id))] ?? 0) + ms;
    for (const k of met) whole[k] = (whole[k] ?? 0) + ms;
  });
  const top = (o, k) => Object.entries(o).sort((a, b) => b[1] - a[1]).slice(0, k).map(([f, ms]) => `${r((100 * ms) / sum)}% ${f}`).join(", ");
  console.log(`profile of ${r(sum, 0)} ms\n  by itself: ${top(own, 45)}\n  with what it calls: ${top(whole, 70)}`);
}

const server = spawn("python3", ["-I", join(root, "tools-src/web_serve.py"), String(port), web], { stdio: "ignore" });
process.on("exit", () => server.kill());
const loose = opt.capped ? [] : ["--disable-gpu-vsync", "--disable-frame-rate-limit"];
const win = soft ? await launchBrowser({ software: true, args: ["--use-angle=swiftshader", "--enable-unsafe-swiftshader", ...loose] }) : await openWindowsChrome({ width, height, uncapped: !opt.capped });
let bad = 0;
try {
  const ctx = await win.newContext({ viewport: { width, height }, deviceScaleFactor: 1 });
  const page = await ctx.newPage();
  await page.addInitScript(watch, { split: !!opt.split, calls: !!opt.calls });
  const args = ["--", "--measure=" + opt.scenes, "--sec=" + (opt.sec ?? 5), ...(opt.args ? opt.args.split(",").map((a) => "--" + a) : [])];
  await page.route(/\/(\?.*)?$/, async (route) => {
    const res = await route.fetch();
    let body = (await res.text()).replace('"args":[]', '"args":' + JSON.stringify(args));
    if (opt.chip === "default") body = body.replace('powerPreference: "high-performance"', 'powerPreference: "default"');
    await route.fulfill({ response: res, body });
  });
  const cdp = await ctx.newCDPSession(page);
  if (opt.profile) await cdp.send("Profiler.enable");
  let raw = null, told = false, told_ = null, done;
  const over = new Promise((ok) => (done = ok));
  const t0 = Date.now();
  page.on("console", async (m) => {
    const s = m.text();
    if (opt.profile && s.startsWith("MEASURE begin")) await cdp.send("Profiler.start");
    if (opt.profile && s.startsWith("MEASURE end")) told_ = cdp.send("Profiler.stop").then((p) => profile(p.profile));
    if (s.startsWith("RESULT ")) raw = JSON.parse(s.slice(7));
    else if (s.startsWith("MEASURE end ")) {
      const [, , scene, ...rest] = s.split(" ");
      const out = report(scene, raw, JSON.parse(rest.join(" ")));
      if (!told) console.log(`chip: ${raw.chip}, asked for: ${raw.asked}`);
      told = true;
      if (opt.json) appendFileSync(opt.json, JSON.stringify({ ...out, chip: raw.chip, asked: raw.asked, how: process.argv.slice(2).join(" ") }) + "\n");
      console.log(JSON.stringify(out));
    } else if (s.startsWith("MEASURE picture ")) await page.screenshot({ path: join(opt.pics, s.slice(16).trim() + ".png") });
    else if (s.startsWith("READY ")) console.log(`ready after ${r((Date.now() - t0) / 1000)} s`);
    else if (s.startsWith("MEASURE note")) console.log(s.slice(13));
    else if (s.startsWith("DONE")) done();
    else if (/^ERROR: Pages in use exist at exit in PagedAllocator: N16WorkerThreadPool5GroupE\s*$/.test(s)) return; // Godot says this now and then while it quits; nothing is wrong
    else if (/rror|INVALID_|WebGL: |context.?lost|^LOST/i.test(s)) {
      bad++;
      console.log("  console:", s.slice(0, 300));
    }
  });
  page.on("dialog", (d) => (bad++, console.log("  page says:", d.message().slice(0, 200)), d.dismiss(), done())); // Godot tells of a lost graphics card this way
  page.on("crash", () => (bad++, console.log("  the page crashed"), done()));
  page.on("pageerror", (e) => (bad++, console.log("  page error:", e.message.slice(0, 200))));
  if (opt.slow) await cdp.send("Emulation.setCPUThrottlingRate", { rate: Number(opt.slow) });
  await page.goto(`http://localhost:${port}/${opt.all ? "?calls=all" : ""}`);
  await Promise.race([over, page.waitForTimeout(Number(opt.wait ?? 600) * 1000).then(() => (bad++, console.log("ran out of time")))]);
  await told_;
} finally {
  await win.close();
  server.kill();
}
process.exit(bad ? 1 : 0);
