/** Seeded random generator (mulberry32). The combat core never calls Math.random. */
export class Rng {
  /** @param {number} seed */
  constructor(seed = 1) { this.s = seed >>> 0; }
  /** @returns {number} a float in [0, 1) */
  next() {
    let t = (this.s = (this.s + 0x6d2b79f5) >>> 0);
    t = Math.imul(t ^ (t >>> 15), t | 1);
    t ^= t + Math.imul(t ^ (t >>> 7), t | 61);
    return ((t ^ (t >>> 14)) >>> 0) / 4294967296;
  }
  /** @param {number} a @param {number} b @returns {number} an integer in [a, b] */
  int(a, b) { return a + Math.floor(this.next() * (b - a + 1)); }
  /** Picks an item by its `w` weight. @template T @param {T[]} items @returns {T} */
  weighted(items) {
    const total = items.reduce((s, it) => s + (it.w ?? 1), 0);
    let r = this.next() * total;
    for (const it of items) { r -= it.w ?? 1; if (r < 0) return it; }
    return items[items.length - 1];
  }
}
