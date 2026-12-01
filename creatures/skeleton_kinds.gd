class_name SkeletonKinds
extends RefCounted
## The kinds of skeleton (creatures/skeleton.gd), split out of it (loop run 195) so the numbers
## Nika may want to change sit on their own: a row per kind. `Skeleton.KINDS` is this table.

## Each kind: how tough, how fast, how hard it hits, how big, what colour, and its quirks.
##   immune       states it cannot be put in          armour   taken off every hit, unless it is frozen or stunned
##   burn_damage  what each burn tick does to it       hurt_by_water   a soaking hurts it
##   word         a line telling the mage about it the first time one appears
##   model        which skeleton model it wears (Minion if not given)
##   windup       seconds its attack takes to land (attack_windup if not given)
##   ranged       it keeps its distance and throws hexes       calls   it keeps its distance and raises this many skeletons at a time
##   weave        it runs in a zigzag                           bursts  it blows up when it reaches the mage, and when it falls
##   slam         it hits everything on the ground this far around it      heavy   shoves barely move it
##   hover        it floats above the ground, out of reach of spells going off below it (creatures/hover.gd)
##   guard        it carries a shield: spells landing in front of it are blocked (creatures/shield.gd)
##   sweep        a boss's second attack, every other one: its axe swings round this far, on the ground or not
##   boss_name    a boss's name over its health bar (ui/hud.gd)
##   burrows      far from the mage, it goes under the ground and comes up beside them (creatures/burrow.gd; run 247)
##   splits       when it falls, this many splitlings climb out of its bones (world/waves.gd; run 229)
const KINDS := {
	"training": {"health": 6, "speed": 1.0, "damage": 0, "size": 1.0, "tint": Color.WHITE},
	"minion": {"health": 3, "speed": 2.3, "damage": 1, "size": 1.0, "tint": Color.WHITE},
	"ember": {"health": 4, "speed": 2.6, "damage": 1, "size": 1.0, "tint": Color(1.25, 0.5, 0.3), "immune": ["burning"], "hurt_by_water": true,
		"word": "Ember skeletons do not burn. Water hurts them."},
	"frost": {"health": 5, "speed": 2.0, "damage": 1, "size": 1.05, "tint": Color(0.55, 0.85, 1.35), "immune": ["chilled", "frozen"], "burn_damage": 2,
		"word": "Frost skeletons cannot be frozen. Fire burns them twice as hard."},
	"brute": {"health": 9, "speed": 1.5, "damage": 2, "size": 1.35, "tint": Color(0.75, 0.75, 0.85), "armour": 1, "model": "Warrior",
		"word": "Brutes are armoured: weak hits bounce off. Stun or freeze one and its armour does not count."},
	"hexer": {"health": 3, "speed": 2.2, "damage": 1, "size": 1.0, "tint": Color.WHITE, "model": "Mage", "ranged": true, "windup": 0.7,
		"word": "Hexers throw bolts from far off. Step aside, or stand behind something solid."},
	"stalker": {"health": 2, "speed": 4.3, "damage": 1, "size": 0.95, "tint": Color.WHITE, "model": "Rogue", "weave": true, "windup": 0.35,
		"word": "Stalkers are fast and strike quickly. Slow them: ice, mud, a freeze."},
	"burster": {"health": 2, "speed": 3.3, "damage": 2, "size": 0.9, "tint": Color(0.65, 1.45, 0.4), "bursts": true, "windup": 0.8,
		"word": "Bursters blow up when they reach you, and when they fall. Drop them among the others."},
	"caller": {"health": 8, "speed": 1.8, "damage": 0, "size": 1.15, "tint": Color(1.0, 0.6, 1.5), "model": "Mage", "calls": 2, "windup": 1.2,
		"word": "A caller raises more skeletons for as long as it stands. Bring it down first."},
	"shield": {"health": 5, "speed": 1.9, "damage": 1, "size": 1.1, "tint": Color(1.05, 0.95, 0.8), "guard": true,
		"word": "Shield skeletons block spells from the front. Hit them from the side, from behind or from above, or shove them first."},
	"wraith": {"health": 3, "speed": 2.0, "damage": 1, "size": 1.0, "tint": Color(0.75, 0.9, 1.35), "model": "Mage", "ranged": true, "hover": true, "windup": 0.8,
		"word": "Wraiths float out of reach of spells on the ground. Hit them with a bolt."},
	"splitter": {"health": 5, "speed": 2.0, "damage": 1, "size": 1.2, "tint": Color(1.25, 1.15, 0.75), "splits": 2,
		"word": "Splitters break into two small skeletons when they fall. Catch all three in one burst."},
	"splitling": {"health": 1, "speed": 2.9, "damage": 1, "size": 0.72, "tint": Color(1.25, 1.15, 0.75)},
	"burrower": {"health": 4, "speed": 2.2, "damage": 1, "size": 1.0, "tint": Color(1.0, 0.78, 0.55), "burrows": true,
		"word": "Burrowers go under the ground and come up beside you. Watch for the ring, and step away."},
	"colossus": {"health": 40, "speed": 1.6, "damage": 3, "size": 2.9, "tint": Color(0.72, 0.76, 0.88), "model": "Warrior", "armour": 1, "slam": 5.0, "sweep": 3.4, "heavy": true, "windup": 1.2,
		"boss_name": "The Bone Colossus",
		"word": "The Bone Colossus. A gold ring: jump as it lands. A red ring: its axe sweeps round; get out, jumping will not help."},
	"king": {"health": 30, "speed": 1.8, "damage": 3, "size": 2.2, "tint": Color(1.3, 1.0, 0.5), "model": "Warrior", "armour": 1, "slam": 4.5, "heavy": true, "windup": 1.1, "boss_name": "The Bone King",
		"word": "The Bone King. When the ring appears, jump as it lands or get out of it."},
}
