// The start screen of the browser version. It is on the page at once and downloads the game behind itself.
// The game (walk/front.gd) talks to it through window.borderMenu:
//   step(text)   what it is getting ready; "... 3 of 20" moves the line
//   ready(go)    it is standing by and waits until go() is called
//   shown()      its first pictures are on the canvas, so this screen fades and is taken off the page, film and all
//   music(level) how loud the music should be where you are now, 0 to 1; at 0 it sleeps
//   changed()    the settings were changed in the game
// A question before the first day, such as which city, belongs in enter(): a view of its own, like the others.
(() => {
  const $ = (s, from = document) => from.querySelector(s);
  const menu = $("#menu"), canvas = $("#canvas"), film = $(".film"), say = $(".say"), bar = $(".load"), sound = $(".sound");
  const test = GODOT_CONFIG.args.length > 0 && !location.search.includes("menu");  // a test run goes straight into the game
  const calm = matchMedia("(prefers-reduced-motion: reduce)").matches;

  // ---- settings, kept where walk/options.gd finds them too
  const KEY = "border-command", USUAL = { volume: 1, music: true, mouse: 1, invert: false, picture: "auto" };
  let set = { ...USUAL };
  const read = () => {
    try {
      set = { ...USUAL, ...JSON.parse(localStorage.getItem(KEY) || "{}") };
    } catch {}  // a browser that keeps nothing still plays
  };
  const keep = (name, value) => {
    set[name] = value;
    try {
      localStorage.setItem(KEY, JSON.stringify(set));
    } catch {}
    show();
  };
  const sliders = ["volume", "mouse"].map((name) => [name, $("#s-" + name)]);
  const picks = [...document.querySelectorAll("[data-set]")];
  const show = () => {
    for (const [name, s] of sliders) {
      s.value = set[name];
      s.style.setProperty("--at", ((s.value - s.min) / (s.max - s.min)) * 100 + "%");
      s.nextElementSibling.value = Math.round(set[name] * 100) + "%";
    }
    for (const g of picks) for (const b of g.children) b.setAttribute("aria-pressed", String(String(set[g.dataset.set]) === b.dataset.to));
    tune();
  };

  // The film and the music never hold up the game. On a line that proves fast they come at once.
  // Otherwise the music waits for the whole download, and the film until the game stands by: it rests while the game starts anyway.
  let clear;
  const room = new Promise((r) => (clear = r));

  // ---- sound: nothing before the first click, as browsers want it
  const Sound = window.AudioContext, all = [];
  if (Sound) window.AudioContext = class extends Sound {  // the game's own one starts asleep if it is made before you click
    constructor(how) {
      super(how);
      all.push(this);
    }
  };
  let band = null, level = 1, touched = false, was = false, got = null, nap = 0;
  const wake = () => {
    if (document.hidden) return;
    for (const c of all) if (c.state === "suspended") c.resume().catch(() => {});
  };
  const tune = () => {
    const on = touched && set.music;
    sound.setAttribute("aria-pressed", String(on));
    sound.lastElementChild.textContent = on ? "Music on" : "Music off";
    if (!band) return;
    const loud = on && !document.hidden ? 0.8 * set.volume * level : 0;
    clearTimeout(nap);
    band.gain.gain.setTargetAtTime(loud, band.ctx.currentTime, 0.5);
    if (loud) band.ctx.resume().catch(() => {});
    else nap = setTimeout(() => band.ctx.suspend().catch(() => {}), 3000);
  };
  const bed = () => (got ??= room.then(() => fetch("menu/bed.ogg", { priority: "low" })).then((r) => (r.ok ? r.arrayBuffer() : Promise.reject(new Error("no music")))));
  const play = async () => {
    const ctx = new Sound({ latencyHint: "playback" }), gain = ctx.createGain();
    gain.gain.value = 0;
    gain.connect(ctx.destination);
    const buf = await ctx.decodeAudioData(await bed());
    // round and round from second 1 to second 49, with the seam blended, see tools-src/music.py
    const at = buf.sampleRate, n = Math.round(at / 10), end = 49 * at;
    for (let c = 0; c < buf.numberOfChannels; c++) {
      const x = buf.getChannelData(c);
      for (let i = 0; i < n; i++) x[end - n + i] += (x[at - n + i] - x[end - n + i]) * (i / n);
    }
    const s = new AudioBufferSourceNode(ctx, { buffer: buf, loop: true, loopStart: 1, loopEnd: 49 });
    s.connect(gain);
    s.start(0, 1);
    band = { ctx, gain, buf };
    tune();
  };
  const touch = () => {
    wake();
    if (touched) return;
    touched = true;
    if (Sound) play().catch(() => {});
    tune();
  };
  // what the sound button showed when you went for it, because the same click also starts the music
  const note = () => (was = sound.getAttribute("aria-pressed") === "true");
  const ears = [["pointerdown", note], ["keydown", note], ["pointerup", touch], ["keydown", touch]];
  for (const [e, f] of ears) addEventListener(e, f, true);
  document.addEventListener("visibilitychange", () => tune());

  // ---- the views
  let wanted = false, go = null, gone = false;
  const view = (name) => {
    menu.dataset.view = name;
    menu.scrollTop = 0;
    const first = { menu: '[data-do="start"]', wait: ".lead", how: "h2", settings: "h2", credits: "h2" }[name];
    if (first) $(`#v-${name} ${first}`).focus({ preventScroll: true });
  };
  const enter = () => {
    wanted = true;
    if (!go) return view("wait");
    if (gone) return;
    gone = true;
    say.textContent = "";
    go();
  };
  const act = {
    start: enter,
    menu() {
      wanted = false;
      view("menu");
    },
    how: () => view("how"),
    settings: () => view("settings"),
    credits: () => view("credits"),
    sound: () => keep("music", !was),
    anyway() {
      view("menu");
      load();
    },
    reload: () => location.reload(),
  };
  menu.addEventListener("click", (e) => {
    const b = e.target.closest("button");
    if (!b) return;
    if (b.dataset.do) act[b.dataset.do]();
    else if (b.dataset.to) keep(b.parentElement.dataset.set, { true: true, false: false }[b.dataset.to] ?? b.dataset.to);
  });
  for (const [name, s] of sliders) s.addEventListener("input", () => keep(name, Number(s.value)));
  const steer = (e) => {
    if (e.key === "Escape" && ["how", "settings", "credits", "wait"].includes(menu.dataset.view)) act.menu();
    if (menu.dataset.view !== "menu" || (e.key !== "ArrowDown" && e.key !== "ArrowUp")) return;
    const items = [...document.querySelectorAll("#v-menu .item")], at = items.indexOf(document.activeElement);
    items[at < 0 ? 0 : (at + (e.key === "ArrowDown" ? 1 : items.length - 1)) % items.length].focus();
    e.preventDefault();
  };
  addEventListener("keydown", steer);

  // ---- keys and mouse, from walk/data/howto.json
  const SIDES = '<path class="way" d="M3 25h18M6 22l-3 3 3 3M18 22l3 3-3 3"/>';
  const MOUSE = {
    click: ["Left mouse button", 23, '<path class="lit" d="M11 3.5a6.5 6.5 0 0 0-6 6.5v2h6z"/>'],
    scroll: ["Mouse wheel", 23, '<path class="way" stroke-width="3" d="M12 6v5"/>'],
    drag: ["Hold the right mouse button and move", 17, '<path class="lit" d="M13 3.5a6.5 6.5 0 0 1 6 6.5v1h-6z"/>' + SIDES],
    look: ["Move the mouse", 17, SIDES],
  };
  const key = (k) => (MOUSE[k] ? `<svg class="mouse" viewBox="0 0 24 29" role="img" aria-label="${MOUSE[k][0]}">${MOUSE[k][2]}<rect x="5" y="3" width="14" height="${MOUSE[k][1]}" rx="7"/></svg>` : `<kbd>${k}</kbd>`);
  const keys = (list) => list.map(key).join("");
  $(".columns").innerHTML = HOWTO.columns.map((c) => `<div><h3>${c.title}</h3><p class="about">${c.about}</p><dl>${c.keys.map(([k, t]) => `<dt>${keys(k)}</dt><dd>${t}</dd>`).join("")}</dl></div>`).join("");
  $(".always").innerHTML = HOWTO.always.map(([k, t]) => `<span>${keys(k)}${t}</span>`).join("");
  $(".tips").innerHTML = HOWTO.tips.map((t) => `<li>${t}</li>`).join("");

  // ---- who made what, from walk/data/credits.json
  $(".thanks").textContent = CREDITS.about;
  $(".made").innerHTML = CREDITS.rows.map((q) => `<dt>${q.what}</dt><dd><a href="${q.link}" target="_blank" rel="noopener">${q.by}</a></dd><dd>${q.license}</dd>`).join("");
  $(".by").textContent = "Recordings: " + CREDITS.recordings.join(", ") + ".";

  // ---- the film
  const roll = () => {
    if (calm || gone || navigator.connection?.saveData) return;
    if (!film.src) film.src = "menu/film.mp4";
    film.play().catch(() => {});  // the still stays, which is fine
  };
  film.addEventListener("playing", () => film.classList.add("on"));
  // Starting the game stops the page for seconds. A film that stutters looks broken, one that rests looks meant.
  const hold = (on) => {
    menu.classList.toggle("held", on);
    if (on) film.pause();
    else roll();
  };
  /** Takes the whole screen off the page, so that nothing of it costs anything during play. */
  const leave = () => {
    film.pause();
    film.removeAttribute("src");
    film.load();
    menu.remove();
    removeEventListener("keydown", steer);
    for (const [e, f] of ears) removeEventListener(e, f, true);
  };

  // ---- the download: the bytes that really came, then what the game says it is doing
  const sizes = GODOT_CONFIG.fileSizes, names = Object.keys(sizes);
  const total = PARTS ? PARTS.size : names.reduce((sum, n) => sum + sizes[n], 0);
  const FAST = 12e6;  // bytes a second: there the film and the music together cost the game under 0.3 seconds
  let came = 0, since = 0, judged = false, done = false, line = 0, drawn = 0;
  $(".size").textContent = Math.round(total / 1e6);
  const to = (part, text) => {
    line = Math.min(1, Math.max(line, part));  // never back
    bar.firstElementChild.style.transform = `scaleX(${line})`;
    bar.setAttribute("aria-valuenow", Math.round(line * 100));
    if (say.textContent !== text) say.textContent = text;
  };
  const count = (n) => {
    since ||= performance.now();
    came += n;
    const ms = performance.now() - since;
    if (!judged && !done && ms > 1000) {
      judged = true;
      if (came / ms * 1000 > FAST) {
        clear();
        if (!test) roll();
      }
    }
    if (came >= total && !done) {
      done = true;
      to(0.7, "Getting the border ready");
      clear();
      if (!test) {
        hold(true);
        bed().catch(() => {});
      }
    } else if (!done && performance.now() - drawn > 100) {
      drawn = performance.now();
      to((came / total) * 0.7, `Loading, ${Math.floor(came / 1e6)} of ${Math.round(total / 1e6)} MB`);
    }
  };
  const get = window.fetch.bind(window);
  /** Hands on the bytes of a file as they come. When the line breaks it asks again and leaves out what it had. */
  const pull = async (url, out) => {
    let have = 0;
    for (let n = 1; ; n++) {
      try {
        const r = await get(url);
        if (!r.ok) throw new Error(url + " " + r.status);
        let at = 0;
        for (const from = r.body.getReader(); ; ) {
          const { done: end, value } = await from.read();
          if (end) return;
          at += value.length;
          if (at <= have) continue;
          const fresh = value.subarray(Math.max(0, value.length - (at - have)));
          have = at;
          out(fresh);
          count(fresh.length);
        }
      } catch (e) {
        if (n === 4) throw e;
        await new Promise((r) => setTimeout(r, 1000 * n));
      }
    }
  };
  const whole = {};
  /** Asks for every piece at once, before the engine is even there. The engine then finds the files under their old names. */
  const start = () => {
    for (const name of names) {
      const parts = (PARTS ? PARTS[name].map((p) => "data/" + p) : [name]).map((url) => {
        const heap = [];
        let ring = null, end = false, broken = null;
        const bell = () => ring?.();
        pull(url, (x) => (heap.push(x), bell())).then(() => (end = true), (e) => {
          broken = e;
          failed(e);  // the engine would wait for ever without a word
        }).then(bell);
        return async () => {
          while (!heap.length && !end && !broken) await new Promise((r) => (ring = r));
          if (broken && !heap.length) throw broken;
          return heap.shift();
        };
      });
      let body = new ReadableStream({
        async pull(c) {
          while (parts.length) {
            const x = await parts[0]();
            if (x) return c.enqueue(x);
            parts.shift();
          }
          c.close();
        },
      });
      if (PARTS) body = body.pipeThrough(new DecompressionStream("gzip"));
      whole[name] = new Response(body, { headers: { "Content-Type": name.endsWith(".wasm") ? "application/wasm" : "application/octet-stream" } });
    }
    window.fetch = (what, how) => {
      const name = String(what?.url ?? what).split("/").pop(), r = whole[name];
      delete whole[name];
      return r ? Promise.resolve(r) : get(what, how);
    };
  };
  const failed = (e) => {
    console.error(e);
    const why = String(e?.message ?? e);
    hold(false);
    menu.hidden = false;
    $("#v-failed .lead").textContent = why.startsWith("missing ") ? "This browser cannot run the game. It needs: " + why.slice(8) + "." : "The game did not load. Check your connection and try again.";
    view("failed");
    say.textContent = "";
  };
  const load = () => {
    start();
    const js = document.createElement("script");
    js.src = GODOT_CONFIG.executable + ".js";
    js.onerror = () => failed(new Error("no engine"));
    js.onload = () => {
      const missing = Engine.getMissingFeatures({ threads: false });
      if (missing.length) return failed(new Error("missing " + missing.map((m) => m.split(" - ")[0]).join(", ")));
      new Engine({ ...GODOT_CONFIG, canvas, focusCanvas: test }).startGame({}).catch(failed);
    };
    document.body.append(js);
  };

  window.borderMenu = {
    step(text) {
      if (go) return;
      const [, i, n] = text.match(/(\d+) of (\d+)/) ?? [];
      to(i ? 0.72 + 0.2 * (i / n) : line + 0.02, "Getting the border ready");
    },
    ready(f) {
      go = f;
      if (test) return f();
      menu.classList.add("is-ready");
      to(1, "Ready");
      if (wanted) enter();
      else hold(false);
    },
    shown() {
      if (test) return;
      wake();
      menu.classList.add("gone");
      canvas.focus();
      setTimeout(leave, 1000);
    },
    music(much) {
      level = much;
      tune();
    },
    changed() {
      read();
      show();
    },
  };
  read();
  show();
  if (test) {
    menu.hidden = true;
    load();
  } else if (matchMedia("(any-pointer: fine)").matches) load();
  else view("phone");  // nothing big is downloaded until you say so
})();
