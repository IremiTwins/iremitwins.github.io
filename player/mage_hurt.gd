class_name MageHurt
extends RefCounted
## The hero is hurt (split out of player/player.gd in run 175): only in a wave run; the
## Knight's shield may take it; Aura's earth guards; a flinch, a red flash, a camera kick and
## a sound; at no health it falls and the run ends (player.died).


static func hurt(m: CharacterBody3D, amount: int, from: Node = null) -> void:
	if not m.spellbook.in_run() or m.dead or m._grace > 0.0 or amount <= 0:
		return
	if m.knight != null and KnightShield.blocks(m.knight, from):   # the Knight's shield takes it
		KnightShield.on_block(m.knight, from)
		return
	amount = m.aura.guarded(amount)
	m.health = maxi(m.health - amount, 0)
	var kind = from.get("kind") if from != null else null
	m.felled_by = kind if kind is String else ""   # who it was, for the end screen (run 248)
	m._grace = m.HURT_GRACE
	if not m._casting and m.health > 0:
		m._anim.play_once("Hit_A", 0.3, 1.4)   # a flinch
	m.hurt_flash = 0.45
	m.shaker.kick("hurt")
	Sound.at(m.get_parent(), "hit", m.global_position + Vector3.UP, 2.0, 0.6, 0.05)
	if m.health > 0:
		return
	m.dead = true
	m._casting = false
	m._anim.play_death()
	Sound.at(m.get_parent(), "bones", m.global_position, 0.0, 0.7)
	m.get_tree().call_group("inscription", "drop")   # a board open in slow motion shuts first (sigil/board_pause.gd)
	m.died.emit()
