class_name Rng
extends RefCounted
## Seeded random generator (mulberry32), bit-identical to the web version (src/core/rng.js).
## The combat core never calls randf(): same seed + same inputs = same fight.

const MASK := 0xFFFFFFFF
var s: int


func _init(seed_value: int = 1) -> void:
	s = seed_value & MASK


## 32-bit multiplication modulo 2^32 (JavaScript Math.imul), without 64-bit overflow.
static func imul(a: int, b: int) -> int:
	a &= MASK
	b &= MASK
	var ah := (a >> 16) & 0xFFFF
	var al := a & 0xFFFF
	var bh := (b >> 16) & 0xFFFF
	var bl := b & 0xFFFF
	return (al * bl + ((((ah * bl) + (al * bh)) & 0xFFFF) << 16)) & MASK


## Returns a float in [0, 1).
func next() -> float:
	s = (s + 0x6d2b79f5) & MASK
	var t := s
	t = imul(t ^ (t >> 15), t | 1)
	t = (t ^ ((t + imul(t ^ (t >> 7), t | 61)) & MASK)) & MASK
	return float((t ^ (t >> 14)) & MASK) / 4294967296.0


## Returns an integer in [a, b].
func range_int(a: int, b: int) -> int:
	return a + int(floor(next() * (b - a + 1)))


## Picks an item (Dictionary) by its "w" weight.
func weighted(items: Array) -> Dictionary:
	var total := 0.0
	for it in items:
		total += float(it.get("w", 1))
	var r := next() * total
	for it in items:
		r -= float(it.get("w", 1))
		if r < 0:
			return it
	return items[items.size() - 1]
