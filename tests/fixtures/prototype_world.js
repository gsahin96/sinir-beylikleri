// Prototipin (reference/sinir-beylikleri-web-prototip.html) harita üretimini birebir çalıştırır ve
// test verisi üretir: node tests/fixtures/prototype_world.js > tests/fixtures/prototype_world.json
// test_world.gd, Godot'daki World.terrain / World.generate_sites çıktısını bununla karşılaştırır.
const RES = ['wood', 'clay', 'iron', 'crop'];
const R = 7;
const clamp = (v, a = 0, b = 1) => Math.max(a, Math.min(b, v));
function hash2(x, y, seed) { let h = (Math.imul(x, 374761393) + Math.imul(y, 668265263) + Math.imul(seed, 1442695041)) | 0; h = Math.imul(h ^ (h >>> 13), 1274126177); return ((h ^ (h >>> 16)) >>> 0) / 4294967296 }
function vnoise(x, y, seed) { const xi = Math.floor(x), yi = Math.floor(y), xf = x - xi, yf = y - yi, s = t => t * t * (3 - 2 * t); const a = hash2(xi, yi, seed), b = hash2(xi + 1, yi, seed), c = hash2(xi, yi + 1, seed), d = hash2(xi + 1, yi + 1, seed); const u = s(xf), v = s(yf); return a + (b - a) * u + (c - a) * v + (a - b - c + d) * u * v }
function mulberry(a) { return () => { a |= 0; a = a + 0x6D2B79F5 | 0; let t = Math.imul(a ^ a >>> 15, 1 | a); t = t + Math.imul(t ^ t >>> 7, 61 | t) ^ t; return ((t ^ t >>> 14) >>> 0) / 4294967296 } }
function terrain(x, y, seed) { if (x === 0 && y === 0) return 'grass'; const n = vnoise(x / 3.1 + 50, y / 3.1 + 50, seed) * .72 + hash2(x, y, seed + 7) * .28; const m = vnoise(x / 2.4 + 9, y / 2.4 + 9, seed + 3); if (n < .24) return 'water'; if (m > .6) return 'forest'; if (n > .7) return 'hill'; return 'grass' }
function genSites(seed) {
  const sites = {}; const rnd = mulberry(seed); let camps = 0, oases = 0, guard = 0;
  while ((camps < 10 || oases < 6) && guard++ < 2000) {
    const x = Math.floor(rnd() * (2 * R + 1)) - R, y = Math.floor(rnd() * (2 * R + 1)) - R; const d = Math.hypot(x, y);
    if (d < 2 || terrain(x, y, seed) === 'water' || sites[x + ',' + y]) continue;
    if (camps < 10) {
      const lvl = clamp(Math.round(d / 2.4 + rnd() * .8), 1, 4); const base = { eskiya: 4 + lvl * 5 + Math.floor(rnd() * 4) }; if (lvl >= 3) base.okcu = lvl * 3 + Math.floor(rnd() * 3);
      sites[x + ',' + y] = { kind: 'camp', lvl, base }; camps++;
    } else {
      const lvl = clamp(Math.round(d / 3 + rnd() * .7), 1, 3); const res = RES[Math.floor(rnd() * 4)];
      const base = lvl === 1 ? { kurt: 5 + Math.floor(rnd() * 4) } : lvl === 2 ? { kurt: 6, domuz: 4 + Math.floor(rnd() * 3) } : { domuz: 6, ayi: 3 + Math.floor(rnd() * 2) };
      sites[x + ',' + y] = { kind: 'oasis', res, lvl, base }; oases++;
    }
  }
  return sites;
}
const out = {};
for (const seed of [42, 123456789, 987654321, 4000000000]) {
  const terr = {};
  for (let y = -R; y <= R; y++) for (let x = -R; x <= R; x++) terr[x + ',' + y] = terrain(x, y, seed);
  out[seed] = { terrain: terr, sites: genSites(seed) };
}
console.log(JSON.stringify(out, null, 1));
