class_name SealExamples
extends RefCounted
## The example seals (run 220, out of sigil/seal.gd, which still answers to Seal.EXAMPLES):
## seals to load on the board and take apart (sandbox, key E), each showing an idea worth
## stealing. A row: its name, a line about the idea, and the seal (Seal.recipe's shorthand).

const ALL := [
	{"name": "Wildfire", "note": "Trail: the bolt burns the whole way, not only where it lands.", "seal": {"fire": 1, "wind": 1, "arrows": [0.0], "trail": true}},
	{"name": "Chain lightning", "note": "Bounce: one bolt, four creatures.", "seal": {"lightning": 2, "arrows": [0.0], "bounce": true, "eye": true}},
	{"name": "Hydra", "note": "Fork on three bolts: nine more fly on from where they land.", "seal": {"frost": 2, "arrows": [-30.0, 0.0, 30.0], "fork": true}},
	{"name": "Storm cloak", "note": "Orbit with no line out: the bursts circle you, and spare you.", "seal": {"water": 1, "lightning": 1, "orbit": true}},
	{"name": "Lighthouse", "note": "Orbit with a line out: the bolt is fired all the way round.", "seal": {"fire": 2, "arrows": [0.0], "orbit": true}},
	{"name": "Grudge", "note": "Curse: nothing happens until the marked creature falls. Then everything does.", "seal": {"earth": 1, "wind": 2, "arrows": [0.0], "curse": true, "dots": 1}},
	{"name": "Plague", "note": "Curse and bounce: every creature it jumps to is marked too.", "seal": {"fire": 1, "lightning": 1, "arrows": [0.0], "curse": true, "bounce": true}},
	{"name": "Glacier road", "note": "Trail, fork and a row: a lot of ice, very quickly.", "seal": {"frost": 1, "earth": 1, "arrows": [0.0], "trail": true, "fork": true, "rows": [90.0]}},
	{"name": "Thunder garden", "note": "A seeking ward that sets off rows of lightning, over and over.", "seal": {"lightning": 4, "ward": true, "eye": true, "rows": [90.0], "dots": 4, "arrows": [0.0]}},
	{"name": "Watchtower", "note": "Sentry: the bolt lands and stays, firing three smaller bolts at whatever comes nearest.", "seal": {"lightning": 2, "arrows": [0.0], "sentry": true}},
	{"name": "Fuse", "note": "Delay with a line out: the bolt lands, a ring closes in, then it bursts. Lure them onto it.", "seal": {"fire": 2, "arrows": [0.0], "delay": true}},
	{"name": "Ripple mine", "note": "Delay with no line out and dots: step away before it goes, then it pulses where you stood.", "seal": {"water": 1, "lightning": 1, "delay": true, "dots": 2}},
	{"name": "Second wind", "note": "Aura with no line out: wind and earth wrap you, fast and hard to hurt, for a while.", "seal": {"wind": 1, "earth": 1, "aura": true}},
	{"name": "Boomerang", "note": "Return: out and back. It bursts where it lands, then again in front of you on the way home.", "seal": {"frost": 2, "arrows": [0.0], "return": true}},
	{"name": "Whirlpool", "note": "Pull: the crowd is dragged in, then a wide burst of water catches them all.", "seal": {"water": 2, "arrows": [0.0], "pull": true}},
	{"name": "Domino", "note": "Shatter on a huge bolt: each kill bursts again, smaller, and those kills burst too.", "seal": {"lightning": 3, "arrows": [0.0], "shatter": true}},
	{"name": "Firework", "note": "Scatter: one bolt, then a ring of five smaller bursts around where it lands. Add dots and the ring pulses too.", "seal": {"fire": 2, "arrows": [0.0], "scatter": true}},
	{"name": "Long shot", "note": "Grow: aim far. A small bolt that has flown the length of the clearing lands twice as wide.", "seal": {"fire": 1, "wind": 1, "arrows": [0.0], "grow": true}},
	{"name": "Back to back", "note": "Mirror: three forking bolts ahead and the same three straight behind, all at once. Nothing gets round you.", "seal": {"lightning": 2, "arrows": [-30.0, 0.0, 30.0], "fork": true, "mirror": true}},
	{"name": "Starfall", "note": "Comet and Scatter: one bolt arcs over everything, lands, and five more bursts come down around it. Shields do not help.", "seal": {"fire": 2, "arrows": [0.0], "comet": true, "scatter": true}},
	{"name": "Mortar", "note": "Comet and Sentry: the bolt arcs over walls and shields, lands, and its rune keeps firing from there.", "seal": {"fire": 1, "earth": 1, "arrows": [0.0], "comet": true, "sentry": true}},
	{"name": "Hive", "note": "Scatter and Sentry: a ring of five small bursts where it lands, then three bolts fired at whatever is left.", "seal": {"frost": 2, "arrows": [0.0], "scatter": true, "sentry": true}},
	{"name": "Leech", "note": "Siphon and Shatter on a huge burst: every kill gives mana back, and so does every kill its shards make.", "seal": {"lightning": 3, "arrows": [0.0], "siphon": true, "shatter": true}},
	{"name": "Everything", "note": "Fork, bounce, trail, orbit and curse at once. Expensive. Try it with a full surge.", "seal": {"fire": 2, "water": 2, "arrows": [-45.0, 0.0, 45.0], "fork": true, "bounce": true, "trail": true, "orbit": true, "curse": true}},
]
