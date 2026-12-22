/* Builds the three places out of simple shapes and keeps them in step with the rules. North is -z. */
const World = (() => {
  const C = { navy: 0x1d2a4a, gold: 0xf5b921, teal: 0x1f8f93, tealD: 0x15686e, cream: 0xe8d8b8, creamD: 0xcdb993, dark: 0x23262e, steel: 0x8a919c,
    road: 0x4d4f57, line: 0xf0d27a, white: 0xf4f1e8, skin: [0xd9a07a, 0x8a5a3c, 0xc68a62, 0xf0c39c], cyan: 0x35e6f0, red: 0xd9412f, green: 0x3ddc6b, wood: 0x8a6238 };
  const rnd = seed => () => (seed = (seed * 16807) % 2147483647) / 2147483647;
  const mat = new THREE.MeshLambertMaterial({ vertexColors: true });
  const glow = c => new THREE.MeshBasicMaterial({ color: c });
  const G = {
    box: new THREE.BoxGeometry(1, 1, 1).toNonIndexed(),
    cyl: new THREE.CylinderGeometry(1, 1, 1, 8).toNonIndexed(),
    cone: new THREE.ConeGeometry(1, 1, 7).toNonIndexed(),
    ball: new THREE.IcosahedronGeometry(1, 0),
    mesa: new THREE.CylinderGeometry(.72, 1, 1, 9).toNonIndexed()
  };
  if (G.ball.index) G.ball = G.ball.toNonIndexed();

  // Collects many coloured shapes into a single mesh, which keeps phones fast
  class Bake {
    constructor() { this.p = []; this.c = []; }
    add(g, color, x, y, z, sx = 1, sy = 1, sz = 1, ry = 0, rx = 0, rz = 0) {
      const m = new THREE.Matrix4().compose(new THREE.Vector3(x, y, z), new THREE.Quaternion().setFromEuler(new THREE.Euler(rx, ry, rz, 'YXZ')), new THREE.Vector3(sx, sy, sz));
      const a = g.attributes.position, v = new THREE.Vector3(), k = new THREE.Color(color);
      for (let i = 0; i < a.count; i++) { v.fromBufferAttribute(a, i).applyMatrix4(m); this.p.push(v.x, v.y, v.z); this.c.push(k.r, k.g, k.b); }
      return this;
    }
    // y is the underside for box, cyl, cone and mesa
    box(w, h, d, c, x = 0, y = 0, z = 0, ry = 0, rx = 0, rz = 0) { return this.add(G.box, c, x, y + h / 2, z, w, h, d, ry, rx, rz); }
    cyl(r, h, c, x = 0, y = 0, z = 0) { return this.add(G.cyl, c, x, y + h / 2, z, r, h, r); }
    cone(r, h, c, x = 0, y = 0, z = 0, ry = 0) { return this.add(G.cone, c, x, y + h / 2, z, r, h, r, ry); }
    mesa(r, h, c, x, y, z, ry = 0) { return this.add(G.mesa, c, x, y + h / 2, z, r, h, r, ry); }
    ball(r, c, x, y, z, sy = 1) { return this.add(G.ball, c, x, y, z, r, r * sy, r, x + z); }
    wheel(r, w, x, z) { return this.add(G.cyl, C.dark, x, r, z, r, w, r, 0, 0, Math.PI / 2); }
    quad(a, b, c, d, color) {
      const k = new THREE.Color(color);
      for (const v of [a, b, c, a, c, d]) { this.p.push(v[0], v[1], v[2]); this.c.push(k.r, k.g, k.b); }
      return this;
    }
    geo() {
      const g = new THREE.BufferGeometry();
      g.setAttribute('position', new THREE.Float32BufferAttribute(this.p, 3));
      g.setAttribute('color', new THREE.Float32BufferAttribute(this.c, 3));
      g.computeVertexNormals(); return g;
    }
    mesh(cast = true, receive = true) { const m = new THREE.Mesh(this.geo(), mat); m.castShadow = cast; m.receiveShadow = receive; return m; }
  }

  const shape = f => { const b = new Bake(); f(b); return b.geo(); };
  const VEH = {
    truck: shape(b => { b.box(2.5, 2.7, 4.8, 0xf0b429, 0, .9, 1.1).box(2.5, .3, 7, C.dark, 0, .6, 0).box(2.3, 2, 1.7, C.cream, 0, .7, -2.7).box(2.1, .8, .1, 0x2f4858, 0, 1.6, -3.56).box(2.34, .7, .8, 0x2f4858, 0, 1.65, -2.8).box(.5, .25, .1, 0xfff3b0, -.75, .95, -3.58).box(.5, .25, .1, 0xfff3b0, .75, .95, -3.58);
      for (const z of [-2.6, 1.2, 2.6]) b.wheel(.5, .4, -1.1, z).wheel(.5, .4, 1.1, z); }),
    jeep: shape(b => { b.box(2, .9, 4.2, C.creamD, 0, .5, 0).box(1.9, .8, 2.5, C.cream, 0, 1.4, .5).box(1.94, .5, 2.2, 0x2f4858, 0, 1.55, .5).box(1.8, .5, .1, 0x2f4858, 0, 1.5, -.78);
      for (const z of [-1.4, 1.4]) b.wheel(.45, .35, -.95, z).wheel(.45, .35, .95, z); })
  };
  const car = col => shape(b => { b.box(1.8, .65, 4, col, 0, .4, 0).box(1.6, .6, 2, col, 0, 1.05, .3).box(1.64, .42, 1.8, 0x2f4858, 0, 1.12, .3).box(1.45, .4, 2.04, 0x2f4858, 0, 1.12, .3);
    for (const z of [-1.25, 1.25]) b.wheel(.38, .3, -.85, z).wheel(.38, .3, .85, z); });
  VEH.red = car(0xc4503c); VEH.blue = car(0x3f77a8); VEH.whiteCar = car(0xe9e6dc); VEH.green = car(0x5f8f63);
  const MIX = [['red', 'whiteCar', 'truck', 'blue', 'jeep', 'green'], ['truck', 'truck', 'truck', 'whiteCar', 'truck', 'jeep'], ['whiteCar', 'truck', 'blue', 'green', 'truck', 'red']];
  const LABEL = { truck: 'This truck', jeep: 'This 4x4', red: 'This car', blue: 'This car', whiteCar: 'This car', green: 'This car' };

  // A person: body in one mesh, two legs that swing
  const LEG = shape(b => b.box(.26, .72, .3, C.navy, 0, -.72, 0).box(.28, .22, .44, 0xb48a55, 0, -.86, -.05));
  const body = (skin, hat, extra) => shape(b => {
    b.box(.72, .78, .4, C.navy, 0, .86, 0).box(.76, .1, .44, 0x9c7a4c, 0, .86, 0).box(.2, .12, .42, C.gold, -.32, 1.56, 0).box(.2, .12, .42, C.gold, .32, 1.56, 0);
    b.box(.18, .66, .22, C.navy, -.46, .92, 0).box(.18, .66, .22, C.navy, .46, .92, 0).box(.16, .16, .2, skin, -.46, .78, 0).box(.16, .16, .2, skin, .46, .78, 0);
    b.box(.4, .42, .4, skin, 0, 1.7, 0);
    if (hat === 'hard') b.box(.5, .16, .54, C.gold, 0, 2.04, -.03).box(.4, .12, .4, C.gold, 0, 2.18, 0);
    if (hat === 'cap') b.box(.44, .16, .44, 0x2b3a60, 0, 2.06, 0).box(.4, .05, .22, 0x2b3a60, 0, 2.06, -.3);
    if (hat === 'hair') b.box(.46, .2, .46, 0x2b1b16, 0, 2.02, .02).box(.46, .3, .12, 0x2b1b16, 0, 1.78, .2).ball(.2, 0x2b1b16, 0, 2.2, .26);
    if (extra) b.box(.56, .16, .52, C.gold, 0, 1.6, 0).box(.2, .5, .08, C.gold, .16, 1.15, .4).box(.5, .6, .26, 0x4a4d57, 0, 1, .32).box(.05, .7, .05, C.dark, -.2, 1.6, .36).box(.24, .08, .04, C.cyan, 0, 1.25, .46);
    else b.box(.42, .5, .2, 0x8c6d45, 0, 1, .28);
  });
  const BODY = [body(C.skin[0], 'hard'), body(C.skin[1], 'cap'), body(C.skin[2], 'cap'), body(C.skin[3], 'hard')], HERO = body(C.skin[0], 'hair', true);
  function person(kind = 0, hero = false) {
    const g = new THREE.Group(), b = new THREE.Mesh(hero ? HERO : BODY[kind % 4], mat); b.castShadow = true; g.add(b);
    const l = [-.18, .18].map(x => { const m = new THREE.Mesh(LEG, mat); m.position.set(x, .87, 0); m.castShadow = true; g.add(m); return m; });
    g.userData = { l, ph: kind * 1.7 }; return g;
  }
  function stride(p, moving, dt) { const u = p.userData; u.ph += dt * 10; const a = moving ? Math.sin(u.ph) * .7 : 0; u.l[0].rotation.x = a; u.l[1].rotation.x = -a; }

  function sign(w, h, pxw, pxh) {
    const c = document.createElement('canvas'); c.width = pxw; c.height = pxh;
    const tex = new THREE.CanvasTexture(c); tex.anisotropy = 4;
    const mesh = new THREE.Mesh(new THREE.PlaneGeometry(w, h), new THREE.MeshBasicMaterial({ map: tex }));
    return { mesh, last: null, draw(key, f) { if (key === this.last) return; this.last = key; const x = c.getContext('2d'); f(x, pxw, pxh); tex.needsUpdate = true; } };
  }

  const PLACES = [
    { sky: 0xa9dcef, ground: 0xd8a862, ground2: 0xc99550, path: [[128, 270], [112, 205], [52, 172], [62, 128], [34, 88], [3, 52], [0, 22], [0, 0], [0, -50], [14, -120], [44, -270]],
      pads: [[17, 42], [-24, 74]], spawn: [6, 20] },
    { sky: 0xb7dff2, ground: 0xcf9560, ground2: 0xbf8250, path: [[-60, 280], [-44, 215], [-8, 172], [0, 130], [0, 90], [0, 45], [0, 22], [0, 0], [0, -50], [-18, -120], [-60, -270]],
      pads: [[20, 27], [-22, 29]], spawn: [6, 20] },
    { sky: 0xa5e3f0, ground: 0x86b765, ground2: 0x76a857, path: [[40, 285], [34, 220], [8, 170], [0, 130], [0, 90], [0, 45], [0, 22], [0, 0], [0, -50], [20, -120], [30, -270]],
      pads: [[19, 28], [-22, 30]], spawn: [6, 20] }
  ];
  const GEN = [15, 3], CAP = 30, GAP = 8.2;

  function towerGeo(num) {
    return shape(b => {
      b.mesa(3.1, 8, C.cream, 0, 0, 0).box(1.4, 2.3, .3, C.tealD, 0, 0, 2.75);
      b.box(6.4, .4, 6.4, C.creamD, 0, 8, 0).box(6.4, .9, .14, C.gold, 0, 8.4, 3.2).box(6.4, .9, .14, C.gold, 0, 8.4, -3.2).box(.14, .9, 6.4, C.gold, 3.2, 8.4, 0).box(.14, .9, 6.4, C.gold, -3.2, 8.4, 0);
      for (const x of [-2, 2]) for (const z of [-2, 2]) b.box(.3, 3.4, .3, C.tealD, x, 8.4, z);
      b.add(G.cone, C.teal, 0, 12.7, 0, 4.4, 1.8, 4.4, .4).box(.08, 3, .08, C.dark, 0, 13, 0).ball(.22, C.red, 0, 16, 0);
      if (num) b.box(.1, .1, .1, C.dark, 0, 0, 0);
    });
  }

  function makePlace(i) {
    const P = PLACES[i], g = new THREE.Group(), R = rnd(77 + i * 991), solids = [];
    const solid = (x, z, w, d) => solids.push([x - w / 2, x + w / 2, z - d / 2, z + d / 2]);
    // Road, sampled evenly by distance
    const curve = new THREE.CatmullRomCurve3(P.path.map(([x, z]) => new THREE.Vector3(x, 0, z))); curve.arcLengthDivisions = 1500;
    const N = 700, pts = curve.getSpacedPoints(N), len = curve.getLength(), step = len / N;
    let sGate = 0, best = 1e9; pts.forEach((p, k) => { const d = p.x * p.x + p.z * p.z; if (d < best) { best = d; sGate = k * step; } });
    const at = s => {
      const u = Math.max(0, Math.min(N - 1.001, s / step)), k = Math.floor(u), f = u - k, a = pts[k], b = pts[k + 1];
      const tx = (b.x - a.x) / step, tz = (b.z - a.z) / step; return { x: a.x + (b.x - a.x) * f, z: a.z + (b.z - a.z) * f, tx, tz };
    };
    const nearRoad = (x, z, r) => { for (let k = 0; k < N; k += 6) { const p = pts[k]; if ((p.x - x) ** 2 + (p.z - z) ** 2 < r * r) return true; } return false; };
    const wet = (x, z) => i === 0 ? x < -78 : i === 1 ? z > 48 && z < 84 : z > 52;

    // Ground with a little colour variation
    const pg = new THREE.PlaneGeometry(900, 900, 70, 70).toNonIndexed(); pg.rotateX(-Math.PI / 2);
    const col = [], c1 = new THREE.Color(P.ground), c2 = new THREE.Color(P.ground2), tmp = new THREE.Color();
    for (let k = 0; k < pg.attributes.position.count; k += 3) { tmp.copy(c1).lerp(c2, R()); for (let j = 0; j < 3; j++) col.push(tmp.r, tmp.g, tmp.b); }
    pg.setAttribute('color', new THREE.Float32BufferAttribute(col, 3)); pg.computeVertexNormals();
    const ground = new THREE.Mesh(pg, mat); ground.receiveShadow = true; g.add(ground);

    const S = new Bake(), flat = new Bake();
    const rect = (x0, x1, z0, z1, y, c) => flat.quad([x0, y, z1], [x1, y, z1], [x1, y, z0], [x0, y, z0], c);
    if (i === 0) { rect(-86, -66, -450, 450, .05, 0xf0dca4); rect(-450, -78, -450, 450, .09, 0x2495ab); rect(-82, -78, -450, 450, .12, 0xd9f4f2); }
    if (i === 1) { rect(-450, 450, 44, 88, .05, 0xb9ad98); rect(-450, 450, 48, 84, .09, 0x2f8c9c); }
    if (i === 2) { rect(-450, 450, 52, 450, .09, 0x1fa3b5); rect(-450, 450, 48, 52, .1, 0xc9c2b0); }
    // Road surface, edges and dashes
    const side = (k, o, y) => { const p = at(k * step); return [p.x - p.tz * o, y, p.z + p.tx * o]; };
    for (let k = 0; k < N - 2; k += 2) {
      flat.quad(side(k, 6, .16), side(k + 2, 6, .16), side(k + 2, -6, .16), side(k, -6, .16), C.road);
      if (k % 12 < 6) flat.quad(side(k, .14, .22), side(k + 2, .14, .22), side(k + 2, -.14, .22), side(k, -.14, .22), C.line);
      for (const o of [5.5, -5.5]) flat.quad(side(k, o + .1, .22), side(k + 2, o + .1, .22), side(k + 2, o - .1, .22), side(k, o - .1, .22), C.white);
      if (i === 2 && at(k * step).z > 50) for (const o of [6.3, -6.3]) { const p = side(k, o, 0); S.box(.5, 1, 2.2, C.creamD, p[0], 0, p[2], Math.atan2(at(k * step).tx, at(k * step).tz)); }
    }
    rect(-26, -7, -26, 14, .13, 0x9b978f); rect(7, 26, -26, 14, .13, 0x9b978f);
    for (let k = 0; k < 5; k++) rect(10 + k * 3.4, 10.2 + k * 3.4, -25, -18, .2, C.white);

    // Fence, running east to west with the gate in the middle
    const fx0 = i === 0 ? -78 : -230;
    for (let x = fx0; x < 230; x += 5) {
      if (Math.abs(x + 2.5) < 14) continue;
      S.box(.22, 2.7, .22, C.steel, x, 0, 0).box(5, .1, .08, C.steel, x + 2.5, 2.5, 0).box(5, .1, .08, C.steel, x + 2.5, .35, 0);
      for (let k = 1; k < 5; k++) S.box(.06, 2.1, .06, 0x767d88, x + k, .4, 0);
      if (Math.round(x / 5) % 6 === 0) { S.box(.2, 6, .2, C.dark, x, 0, -1.4).box(1.1, .35, .5, C.cream, x, 6, -1.4); }
    }
    solid((fx0 - 11.5) / 2, 0, 11.5 * -1 - fx0, 1.2); solid(121, 0, 219, 1.2);

    // Gatehouse
    for (const x of [-7.4, 7.4]) { S.box(1, 6, 1, C.cream, x, 0, 2.5).box(1, 6, 1, C.cream, x, 0, -2.5); solid(x, 0, 1.6, 6.4); }
    S.box(18, .5, 8, C.creamD, 0, 6, 0).box(18.4, .4, 5, C.teal, 0, 7.1, 2.3, 0, .42).box(18.4, .4, 5, C.teal, 0, 7.1, -2.3, 0, -.42);
    S.box(4.6, 3.4, 6, C.cream, -11.5, 0, 0).box(4.9, .4, 6.4, C.teal, -11.5, 3.4, 0).box(3.4, 1.2, .1, 0x2f5f70, -11.5, 1.4, 3.03).box(.1, 1.2, 4, 0x2f5f70, -9.18, 1.4, 0).box(1.1, 2.2, .1, C.tealD, -11.5, 0, -3.03);
    solid(-11.5, 0, 5, 6.6); S.box(4, 2.7, .3, C.steel, 11.5, 0, 0); solid(11.5, 0, 6, 1.2);
    for (const x of [-6.2, 6.2]) S.box(.7, 1.1, .7, C.gold, x, 0, 3.6);
    // Office, flag, parked 4x4s, crates
    S.box(12, 3.6, 7, C.cream, -18, 0, -18).box(12.8, .5, 7.8, C.teal, -18, 3.6, -18).box(1.4, 2.4, .1, C.tealD, -18, 0, -14.45);
    for (const x of [-22, -14.5]) S.box(1.8, 1.2, .1, 0x2f5f70, x, 1.3, -14.45);
    solid(-18, -18, 12.6, 7.6);
    S.box(.16, 9, .16, C.steel, 9.5, 0, -7).box(2.8, 1.7, .08, C.navy, 11, 7.1, -7).box(1.2, .28, .12, C.gold, 10.7, 7.9, -7, 0, 0, .6).box(1.2, .28, .12, C.gold, 11.4, 7.9, -7, 0, 0, -.6);
    for (const [x, z] of [[-9, -10], [-10.4, -9.2], [23, -4], [24, -2.6]]) S.box(1.2, 1.1, 1.2, 0x7b7a4e, x, 0, z, .2);
    for (const x of [-8.4, -8.4 - 2.6]) S.box(2.2, .9, .6, C.gold, x, 0, 8).box(.5, .92, .62, C.dark, x, 0, 8);

    // Region character
    const tree = (x, z) => {
      if (i === 1) { const h = 1.5 + R() * 1.4; S.cyl(.16, h, C.wood, x, 0, z).ball(1.2 + R() * .6, 0x6f8f4a, x, h + .6, z, .8); return; }
      const h = 5 + R() * 3.5; S.cyl(.2, h, 0x9a7446, x, 0, z);
      for (let k = 0; k < 6; k++) { const a = k * 1.047 + x; S.add(G.box, k % 2 ? 0x4d9150 : 0x3d7d46, x + Math.cos(a) * 1.15, h - .15, z + Math.sin(a) * 1.15, 2.6, .12, .6, -a, 0, -.35); }
    };
    const scatter = (n, f, r = 11) => { for (let k = 0, tries = 0; k < n && tries < n * 12; tries++) { const x = R() * 300 - 150, z = R() * 330 - 130; if (wet(x, z) || nearRoad(x, z, r) || (Math.abs(x) < 31 && z < 38 && z > -30) || Math.abs(z) < 3 || P.pads.some(p => Math.hypot(p[0] - x, p[1] - z) < 9)) continue; f(x, z); k++; } };
    scatter(i === 1 ? 70 : 85, tree);
    scatter(110, (x, z) => S.ball(.4 + R() * .7, i === 2 ? 0x5d9a4c : 0x7f9150, x, .25, z, .7), 8);
    scatter(45, (x, z) => S.ball(.5 + R() * 1.1, i === 0 ? 0xb87f4c : 0xa8764f, x, .3, z, .7), 8);
    const house = (x, z) => {
      const w = 7 + R() * 4, d = 6 + R() * 3, ry = Math.round(R() * 3) * Math.PI / 2;
      if (i === 1) { const h = 3.4 + R() * 3; S.box(w, h, d, [0xb9683f, 0xc9784a, 0xad5e3a][k3()], x, 0, z, ry).box(w * .9, .3, d * .9, 0xd9925f, x, h, z, ry).box(1.4, .9, 1.2, C.steel, x + 1, h + .2, z); }
      else { const h = i === 2 ? 4 + R() * 7 : 3.4; S.box(w, h, d, i === 2 ? [0xf3b7a4, 0xf7e3a8, 0x9fd9d0][k3()] : 0xefe0c2, x, 0, z, ry); if (i === 2) S.box(w + .5, .4, d + .5, C.white, x, h, z, ry).box(w + .1, .7, d + .1, 0x3d7f92, x, h * .5, z, ry); else S.add(G.cone, 0xc7623c, x, h + 1.1, z, w * .78, 2.2, d * .8, ry + .45); }
      solid(x, z, Math.max(w, d) + .5, Math.max(w, d) + .5);
    };
    function k3() { return Math.floor(R() * 3) % 3; }
    const homes = []; for (let k = 0; k < 400 && homes.length < 46; k++) { const x = R() * 260 - 130, z = -48 - R() * 95; if (nearRoad(x, z, 17) || wet(x, z) || (i === 0 && x < -70) || homes.some(h => Math.hypot(h[0] - x, h[1] - z) < 15)) continue; homes.push([x, z]); house(x, z); }
    if (i === 0) for (let k = 0; k < 16; k++) S.mesa(14 + R() * 20, 9 + R() * 20, [0xb8693c, 0xc9794a, 0xa85c36][k3()], 150 + R() * 70, 0, 190 - k * 24, R() * 3);
    if (i === 0) for (let k = 0; k < 26; k++) S.ball(1.5 + R() * 3, 0x9a6d48, -80 - R() * 7, .3, 160 - k * 12, .7);
    if (i === 1) {
      for (let k = 0; k < 22; k++) { const x = -260 + k * 25; S.add(G.cone, k % 2 ? 0x9c5a44 : 0xb06a4e, x, 18 + R() * 12, -230 - R() * 30, 34 + R() * 14, 46 + R() * 34, 34, R() * 3); }
      for (let k = 0; k < 6; k++) S.box(9, 16 + R() * 26, 9, k % 2 ? 0x7f98aa : 0xc4a583, 60 + k * 14, 0, -155 - R() * 14);
      for (const x of [-7.3, 7.3]) { // the teal arch bridge
        S.box(.5, 1.1, 48, C.creamD, x, .1, 66); let py, pz;
        for (let k = 0; k <= 14; k++) { const a = Math.PI * k / 14, z = 66 + Math.cos(a) * 24, y = Math.sin(a) * 13; if (k) { const l = Math.hypot(y - py, z - pz); S.add(G.box, C.teal, x, (y + py) / 2 + .3, (z + pz) / 2, .9, .9, l + .5, 0, -Math.atan2(y - py, z - pz)); } if (k > 1 && k < 13) S.box(.3, y, .3, C.tealD, x, .3, z); py = y; pz = z; }
      }
      for (let k = 4; k <= 10; k++) { const a = Math.PI * k / 14; S.box(15, .5, .5, C.teal, 0, Math.sin(a) * 13 + .2, 66 + Math.cos(a) * 24); }
      // Tower 07
      S.box(6.5, 11, 6.5, C.cream, 21, 0, -12).box(8.6, .5, 8.6, C.creamD, 21, 11, -12).box(7.4, 2.6, 7.4, 0x2b7f88, 21, 11.5, -12).box(9.2, .7, 9.2, C.teal, 21, 14.1, -12).box(.12, 5, .12, C.red, 19, 14.8, -13).box(.12, 4, .12, C.dark, 20, 14.8, -13).cyl(.2, 1.4, C.steel, 23, 14.8, -12).ball(1.4, C.white, 23, 16.6, -11.6, .5);
      solid(21, -12, 7, 7);
      const n = sign(3.6, 2.6, 128, 96); n.draw('07', (x, w, h) => { x.fillStyle = '#e8d8b8'; x.fillRect(0, 0, w, h); x.fillStyle = '#23262e'; x.font = '700 92px "Barlow Condensed",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillText('07', w / 2, h / 2 + 4); }); n.mesh.position.set(21, 7.4, -8.72); g.add(n.mesh);
    }
    if (i === 2) {
      for (const x of [-34, 34]) { S.box(22, 1.2, 10, C.creamD, x, 0, 53).box(.6, 9, .6, C.gold, x - 8, 0, 46).box(9, .6, .6, C.gold, x - 5, 8.6, 46); for (let k = 0; k < 5; k++) S.box(2.6, 2.4, 5.6, [0xc4503c, 0x3f77a8, 0xf0b429][k % 3], x - 6 + k * 3.4, k === 2 ? 2.4 : 0, 42); }
      S.cyl(2.2, 13, C.white, 74, 0, 50).cyl(2.25, 3, C.red, 74, 5, 50).cyl(1.6, 2, C.gold, 74, 13, 50).cone(2.4, 1.8, C.red, 74, 15, 50);
    }
    g.add(S.mesh()); const fm = flat.mesh(false, true); g.add(fm);
    // Water stays off limits on foot, apart from the road across it
    if (i === 0) solid(-270, 0, 384, 900);
    if (i === 1) { solid(-157, 66, 300, 38); solid(157, 66, 300, 38); }

    // Moving and changing parts
    const add = (geo, x, z, vis = false) => { const m = new THREE.Mesh(geo, mat); m.position.set(x, 0, z); m.castShadow = m.receiveShadow = true; m.visible = vis; g.add(m); return m; };
    const towers = P.pads.map(([x, z]) => add(towerGeo(), x, z));
    const pads = P.pads.map(([x, z]) => { const m = new THREE.Mesh(new THREE.RingGeometry(3.6, 4.2, 28), new THREE.MeshBasicMaterial({ color: C.cyan, transparent: true, opacity: .8 })); m.rotation.x = -Math.PI / 2; m.position.set(x, .3, z); g.add(m); return m; });
    const lamp = [-3, 3].map(x => { const m = new THREE.Mesh(new THREE.BoxGeometry(2, .7, .3), glow(C.red)); m.position.set(x, 5.4, 4.05); g.add(m); return m; });
    const armGeo = shape(b => { for (let k = 0; k < 6; k++) b.box(.95, .28, .2, k % 2 ? C.dark : C.gold, .5 + k * .95, 0, 0); });
    const arms = [-1, 1].map(s => { const m = new THREE.Mesh(armGeo, mat); m.position.set(s * 6.1, 1.2, 3.6); m.rotation.y = s < 0 ? 0 : Math.PI; m.castShadow = true; g.add(m); return m; });
    const cones = add(shape(b => { for (let k = 0; k < 4; k++) b.cone(.42, 1, 0xf07a2b, 1.4 + k * 1.1, 0, 7.5 + k * .4).box(.9, .1, .9, 0xf07a2b, 1.4 + k * 1.1, 0, 7.5 + k * .4); }), 0, 0, true);
    const gen = add(shape(b => b.box(4, 2, 2.2, C.gold, 0, 0, 0).box(1, 1.2, .1, C.dark, -1, .4, 1.12).cyl(.3, 1.2, C.dark, 1.2, 2, 0).box(4.6, .2, 2.8, C.dark, 0, 0, 0)), 15.5, 9);
    const grid = i === 1 ? add(shape(b => b.box(3, 2.2, 1.8, 0x74784f, 0, 0, 0).box(2.4, .3, 1.9, C.dark, 0, 1.4, 0)), GEN[0], GEN[1], true) : null; if (grid) solid(GEN[0], GEN[1], 3.4, 2.4);
    const scan = i === 1 ? [
      add(shape(b => b.box(1, 5, 6, C.cream, -3, 0, 0).box(1, 5, 6, C.cream, 3, 0, 0).box(7.4, 1, 6.4, C.cream, 0, 5, 0).box(3, 2, .1, C.navy, 0, 5, 3.3)), -18, 6, true),
      add(shape(b => { b.box(3.6, .8, 13, C.dark, 0, 0, 0).box(.2, .5, 13, C.gold, -1.9, .8, 0).box(.2, .5, 13, C.gold, 1.9, .8, 0).box(2.4, 2.2, 4, 0x6f3f86, 0, .8, 1); }), -18, 6),
      (() => { const m = new THREE.Mesh(new THREE.TorusGeometry(2.4, .22, 6, 4, Math.PI * 2), glow(C.cyan)); m.position.set(-18, 2.8, 9.2); m.rotation.z = Math.PI / 4; m.visible = false; g.add(m); return m; })()] : null;
    if (scan) solid(-18, 6, 7.4, 7);
    const board = sign(9, 1.7, 540, 102); board.mesh.position.set(0, 7.15, 4.85); g.add(board.mesh);

    // Gate staff and patrols
    const people = [], put = (x, z, ry, k, walk) => { const p = person(k); p.position.set(x, 0, z); p.rotation.y = ry; p.scale.setScalar(1.15); g.add(p); people.push({ p, x, z, walk, k }); };
    put(-7.4, 6.4, -2.4, 0); put(7.6, 6.6, 2.2, 1); put(-7.8, -6, -1.5, 3); put(12, -10, 1, 2);
    for (let k = 0; k < 6; k++) put(-30 - (k % 3) * 1.9, -6 - Math.floor(k / 3) * 2, 0, k, 1);
    for (let k = 0; k < 6; k++) put(31 + (k % 3) * 1.9, -7 - Math.floor(k / 3) * 2, 0, k + 1, 2);
    const reserve = new THREE.Group(); g.add(reserve); reserve.visible = false;
    const rs = []; for (let k = 0; k < 8; k++) { const p = person(k + 1); p.scale.setScalar(1.15); p.position.set((k % 4) * 1.8 - 2.7, 0, Math.floor(k / 4) * 1.9); const r = new THREE.Mesh(new THREE.RingGeometry(.65, .85, 18), glow(C.cyan)); r.rotation.x = -Math.PI / 2; r.position.set(p.position.x, .26, p.position.z); reserve.add(p, r); rs.push(p); }

    const ferries = i === 2 ? [0, 1].map(k => { const m = add(shape(b => { b.box(9, 2.6, 24, k ? 0x2f6f9c : C.white, 0, -.4, 0).add(G.box, k ? 0x2f6f9c : C.white, 0, .9, -12, 6.4, 2.6, 6.4, Math.PI / 4).box(7.4, 2.4, 15, C.cream, 0, 2.2, 2).box(7.5, .8, 13, 0x2f5f70, 0, 3.1, 2).box(5, 1.8, 6, C.white, 0, 4.6, 0).cyl(.9, 2.4, k ? C.gold : C.red, 0, 6.2, 4); }), k ? -48 : 48, 150, true); m.scale.setScalar(1.15); return m; }) : null;
    let rain = null;
    if (i === 2) { const p = []; for (let k = 0; k < 1500; k++) p.push(R() * 160 - 80, R() * 60, R() * 160 - 80); const rg = new THREE.BufferGeometry(); rg.setAttribute('position', new THREE.Float32BufferAttribute(p, 3)); rain = new THREE.Points(rg, new THREE.PointsMaterial({ color: 0xdff4ff, size: .35, transparent: true, opacity: .75 })); rain.visible = false; g.add(rain); }

    const veh = [], gone = []; let serial = 0;
    const spawn = s => { const kind = MIX[i][(serial * 7 + (serial >> 2)) % 6], m = new THREE.Mesh(VEH[kind], mat); m.castShadow = true; g.add(m); serial++; const v = { m, kind, s, o: -2.8, on: false }; veh.push(v); return v; };
    const place = v => { v.m.visible = v.s > 1 && v.s < len - 3; const p = at(v.s); v.m.position.set(p.x - p.tz * v.o, .16, p.z + p.tx * v.o); v.m.rotation.y = Math.atan2(-p.tx, -p.tz); };
    const slot = (n, lanes) => sGate - 9.5 - Math.floor(n / lanes) * GAP;
    let opening = 0;

    return {
      g, P, solids,
      // Miami's road crosses open water, so only the road itself is walkable there
      wet: (x, z) => i === 2 && z > 50 && !nearRoad(x, z, 6.4),
      // Snap traffic to where it belongs, used when a saved game comes back
      settle(r) { const lanes = r.lane ? 2 : 1; while (veh.length < Math.min(r.q, CAP)) spawn(0); veh.forEach((v, n) => { v.s = slot(n, lanes); v.o = lanes > 1 && n % 2 ? 2.8 : -2.8; place(v); }); },
      update(s, dt, time, speed) {
        const r = s.regions[i], lanes = r.lane ? 2 : 1, d = dt * Math.min(speed, 3), dark = i === 1 && !s.power;
        // During the opening the queue is only for show
        let want = r.q;
        if (!s.turn) { opening += d; want = i === 1 ? (dark ? 9 : 4) : 4; if (!dark && veh.length && opening > 5) { opening = 0; gone.push(veh.shift()); } }
        else while (veh.length > Math.min(want, CAP)) gone.push(veh.shift());
        while (veh.length < Math.min(want, CAP)) { const last = veh[veh.length - 1]; spawn(Math.min(-4, last ? last.s - GAP : 0, sGate - 200)); }
        let passing = [false, false];
        veh.forEach((v, n) => {
          const to = slot(n, lanes), side = lanes > 1 && n % 2 ? 2.8 : -2.8;
          v.s += Math.min(Math.max(0, to - v.s), d * (v.s < 0 ? 70 : 30)); v.o += (side - v.o) * Math.min(1, d * 2); place(v);
        });
        for (let k = gone.length - 1; k >= 0; k--) { const v = gone[k]; v.s += d * 15; place(v); if (Math.abs(v.s - sGate) < 9) passing[v.o > 0 ? 1 : 0] = true; if (v.s > len - 3) { g.remove(v.m); gone.splice(k, 1); } }
        // Lane 0 sits on the west side for northbound traffic
        arms.forEach((a, k) => { const up = passing[k] ? 1.25 : 0, sgn = 1; a.rotation.z += (up * sgn - a.rotation.z) * Math.min(1, dt * 7); });
        lamp[0].material.color.setHex(dark ? 0x3a1512 : C.green); lamp[1].material.color.setHex(dark ? 0x3a1512 : r.lane ? C.green : C.red);
        cones.visible = !r.lane; gen.visible = r.generator;
        towers.forEach((t, k) => { t.visible = r.towers[k]; pads[k].visible = !r.towers[k]; pads[k].material.opacity = .55 + Math.sin(time * 3) * .3; });
        if (scan) { scan[1].visible = r.scanner !== 'basic'; scan[2].visible = r.scanner === 'deep' || r.scanner === 'fast'; }
        board.draw(dark ? 'dark' : s.turn ? `q${r.q}` : 'open', (x, w, h) => {
          x.fillStyle = '#0c1a2e'; x.fillRect(0, 0, w, h); x.font = '700 74px "Barlow Condensed",sans-serif'; x.textAlign = 'center'; x.textBaseline = 'middle'; x.fillStyle = dark ? '#3b4658' : r.q > Sim.rules(s).limit ? '#ffc93c' : '#5ff0f5';
          x.fillText(dark ? 'NO POWER' : s.turn ? `WAITING  ${r.q}` : 'OPEN', w / 2, h / 2 + 5);
        });
        people.forEach(q => { if (q.walk) { const a = (time * 1.6 + q.walk * 9) % 28, back = a > 14, dir = q.walk === 1 ? -1 : 1; q.p.position.x = q.x + dir * (back ? 28 - a : a); q.p.rotation.y = (back ? 1 : -1) * dir * Math.PI / 2; stride(q.p, true, dt * .7); } });
        const v = s.reserve, coming = v.to === i, here = v.at === i; reserve.visible = coming || here;
        if (reserve.visible) { const f = coming ? v.eta / 30 : 0; reserve.position.set(13 + f * 8, 0, -9 - f * 105 + (f ? 0 : 0)); reserve.rotation.y = Math.PI; rs.forEach(p => stride(p, coming && speed > 0, dt)); }
        if (ferries) {
          const first = s.ferry === 'B' ? 1 : 0, since = s.ferry ? s.t - s.ferryT : -1;
          ferries.forEach((f, k) => { let x = k ? -48 : 48, z = 150; if (s.ferry) { if (k === first) { if (since < 45) { x = 34; z = 74; } else { x = 120; z = 190; } } else if (since > 55) { x = 34; z = 74; } } else z = 125; const e = Math.min(1, d * .35); f.position.x += (x - f.position.x) * e; f.position.z += (z - f.position.z) * e; f.position.y = Math.sin(time + k) * .15; });
        }
        if (rain) { rain.visible = s.turn === 3; if (rain.visible) { const a = rain.geometry.attributes.position; for (let k = 0; k < a.count; k++) { let y = a.getY(k) - dt * 55; if (y < 0) y += 60; a.setY(k, y); } a.needsUpdate = true; } }
        return { dark, storm: i === 2 && s.turn === 3 };
      },
      rain,
      nearest(x, z, r) { let b = null, bd = 6.5; veh.forEach((v, n) => { const d = Math.hypot(v.m.position.x - x, v.m.position.z - z); if (v.m.visible && d < bd) { bd = d; b = { n: n + 1, label: LABEL[v.kind] }; } }); return b; }
    };
  }
  return { makePlace, person, stride, PLACES, GEN, C };
})();
