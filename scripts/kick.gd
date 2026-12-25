extends RefCounted
## Both kinds of kick use the same mark, posts and swept centroid test.

const LINE_Y := 84.0
const LEFT := 120.0
const RIGHT := 256.0
enum Verdict { FLYING, GOOD, MISS }


static func judge(previous: Vector2, current: Vector2, stopped: bool) -> Verdict:
	if previous.y > LINE_Y and current.y <= LINE_Y:
		var fraction := (previous.y - LINE_Y) / (previous.y - current.y)
		var x := lerpf(previous.x, current.x, fraction)
		return Verdict.GOOD if x > LEFT and x < RIGHT else Verdict.MISS
	return Verdict.MISS if stopped else Verdict.FLYING
