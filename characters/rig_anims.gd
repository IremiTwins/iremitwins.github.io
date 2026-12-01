class_name RigAnims
extends RefCounted
## The newer KayKit characters (Skeletons 1.1, Adventurers 2.0) carry no animations: they all
## share KayKit's Character Animations 1.1 files for their rig (Rig_Medium), kept in
## characters/animations/. give() puts an AnimationPlayer on such a model with the animations
## the game uses, under the names the game already uses for them (a map of game name to the
## shared file's name), so the rest of the code does not change. Each map's library is built
## once and shared by every character that uses it.

const FILES := ["General", "MovementBasic", "MovementAdvanced", "CombatMelee", "CombatRanged"]
const PATH := "res://characters/animations/Rig_Medium_%s.glb"
## Skeletons: the game's names (from the older models) and the shared animation each is now.
## The same moves at the same lengths as before (the skeleton's timings count on them).
const SKELETON := {
	"Idle": "Idle_A", "Walking_A": "Walking_A", "Running_A": "Running_A",
	"Death_A": "Death_A", "Hit_A": "Hit_A", "Hit_B": "Hit_B",
	"Spawn_Ground": "Spawn_Ground", "1H_Melee_Attack_Chop": "Melee_1H_Attack_Chop",
	"2H_Melee_Attack_Chop": "Melee_2H_Attack_Chop", "2H_Melee_Attack_Spin": "Melee_2H_Attack_Spin",
	"Spellcast_Shoot": "Ranged_Magic_Shoot",
	"Spellcast_Summon": "Ranged_Magic_Summon",
}

## The mage (player/mage_anim.gd and player.gd play these).
const MAGE := {
	"Idle": "Idle_A", "Walking_A": "Walking_A", "Running_A": "Running_A",
	"Walking_Backwards": "Walking_Backwards", "Running_Strafe_Left": "Running_Strafe_Left",
	"Running_Strafe_Right": "Running_Strafe_Right", "Jump_Idle": "Jump_Idle", "Jump_Start": "Jump_Start",
	"Jump_Land": "Jump_Land", "Hit_A": "Hit_A", "Death_A": "Death_A",
	"Dodge_Backward": "Dodge_Backward", "Dodge_Forward": "Dodge_Forward",
	"Spellcasting": "Ranged_Magic_Spellcasting", "Spellcast_Shoot": "Ranged_Magic_Shoot",
	"Spellcast_Raise": "Ranged_Magic_Raise", "Spellcast_Long": "Ranged_Magic_Spellcasting_Long",
}

## The Knight: everything the mage plays (the player script is the same), its sword's combo,
## the shield held up and taking a hit, and the shield bash (run 211).
static var KNIGHT := _with(MAGE, {"Sword_1": "Melee_1H_Attack_Chop", "Sword_2": "Melee_1H_Attack_Slice_Diagonal", "Sword_3": "Melee_1H_Attack_Slice_Horizontal",
	"Blocking": "Melee_Blocking", "Block_Hit": "Melee_Block_Hit", "Shield_Bash": "Melee_Block_Attack"})

static var _all := {}        ## every shared animation by its own name, once loaded
static var _built := {}      ## the library built for each map, by the map's first name


## Gives `model` an AnimationPlayer (named AnimationPlayer, beside its rig) with the animations
## in `names`, and returns it.
static func give(model: Node3D, names: Dictionary) -> AnimationPlayer:
	var player := AnimationPlayer.new()
	player.name = "AnimationPlayer"
	model.add_child(player)
	player.add_animation_library("", library(names))
	return player


static func _with(base: Dictionary, more: Dictionary) -> Dictionary:
	var both := base.duplicate()
	both.merge(more)
	return both


## The library for a map: each game name holding the shared animation it maps to.
static func library(names: Dictionary) -> AnimationLibrary:
	var key: String = names.keys()[0] + str(names.size())
	if _built.has(key):
		return _built[key]
	_load_all()
	var lib := AnimationLibrary.new()
	for game_name in names:
		var shared: String = names[game_name]
		if _all.has(shared):
			lib.add_animation(game_name, _all[shared])
	_built[key] = lib
	return lib


static func _load_all() -> void:
	if not _all.is_empty():
		return
	for file in FILES:
		var scene: Node = load(PATH % file).instantiate()
		var source: AnimationPlayer = scene.find_children("*", "AnimationPlayer", true, false)[0]
		for anim_name in source.get_animation_list():
			_all[anim_name] = source.get_animation(anim_name)
		scene.free()
