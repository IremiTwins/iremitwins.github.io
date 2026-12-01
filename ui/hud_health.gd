class_name HudHealth
extends RefCounted
## The health bars on the HUD (run 245, out of ui/hud.gd): the mage's in a wave run, bottom
## left above the slots, with a notch per point and what a hit just took as a pale stretch that
## holds a moment and drains away; and a boss's across the top, on a gold-edged panel.

const HEALTH := Color(0.85, 0.25, 0.25)           ## the mage's health bar
const HEALTH_LOST := Color(1.0, 0.85, 0.75, 0.8)  ## what a hit just took, draining away after it
const HEALTH_DRAIN := 3.0   ## points a second the pale stretch drains at, once it starts
const HEALTH_HOLD := 0.35   ## seconds it holds before it drains
const BOSS_NAME := "The Bone King"   ## when the boss's KINDS row has no boss_name
const BOSS_NAME_SIZE := 17

var shown := 0.0   ## the health the bar's pale stretch reaches to (drains down to the real health)
var hold := 0.0    ## seconds before it starts draining


## The pale stretch on the health bar: it jumps up with a heal, holds a moment after a hit,
## then drains down to the real health.
func drain(health: int, delta: float) -> void:
	var real := float(health)
	if real >= shown:
		shown = real
		hold = HEALTH_HOLD
	elif hold > 0.0:
		hold -= delta
	else:
		shown = maxf(shown - HEALTH_DRAIN * delta, real)


## The mage's health bar on `hud`, for `player`.
func draw_bar(hud: Control, player: Node) -> void:
	var bar := Rect2(20.0, hud.slots_top() - 30.0, 240.0, 14.0)
	var most := float(player.max_health)
	var x := 0.0
	hud.draw_rect(bar, Color(0, 0, 0, 0.45))
	# What was just lost stays a moment as a pale stretch that drains away after the hit.
	hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * clampf(shown / most, 0.0, 1.0), bar.size.y)), HEALTH_LOST)
	hud.draw_rect(Rect2(bar.position, Vector2(bar.size.x * player.health / most, bar.size.y)), HEALTH)
	for point in range(1, player.max_health):   # a notch for every point of health
		x = bar.position.x + bar.size.x * point / most
		hud.draw_line(Vector2(x, bar.position.y + 2.0), Vector2(x, bar.end.y - 2.0), Color(0, 0, 0, 0.5), 1.0)
	var hit: float = clampf(player.hurt_flash / 0.45, 0.0, 1.0)
	hud.draw_rect(bar.grow(hit * 2.0), Color(1, 1, 1, 0.5 + 0.5 * hit), false, 1.0 + hit * 2.0)   # it flashes when hit
	hud._part("health bar", bar)
	hud.backed_text(Vector2(bar.end.x + 10.0, bar.end.y - 1.0), "Health %d / %d" % [player.health, player.max_health], hud.LABEL_SIZE, Look.INK)


## A boss's health across the top, on a panel like the title's: a dark backing with a
## gold edge, its name (`title`) in gold, a notch every tenth.
static func draw_boss_bar(hud: Control, fraction: float, title := BOSS_NAME) -> void:
	var long := Rect2(hud.size.x / 2.0 - 230.0, 122.0, 460.0, 16.0)
	var name_at := Vector2(long.position.x, long.position.y - 8.0)
	var panel := long.merge(hud.text_rect(name_at, title, BOSS_NAME_SIZE)).grow_individual(12.0, 8.0, 12.0, 8.0)
	hud._box(panel)
	hud.draw_rect(panel, Color(Title.GOLD, 0.55), false, 1.5)
	hud.draw_rect(long, Color(0, 0, 0, 0.6))
	hud.draw_rect(Rect2(long.position, Vector2(long.size.x * fraction, long.size.y)), Color(0.95, 0.75, 0.25))
	for tenth in range(1, 10):
		var x := long.position.x + long.size.x * tenth / 10.0
		hud.draw_line(Vector2(x, long.position.y + 3.0), Vector2(x, long.end.y - 3.0), Color(0, 0, 0, 0.45), 1.0)
	hud.draw_rect(long, Color(Title.GOLD, 0.8), false, 1.0)
	hud._text(name_at, title, BOSS_NAME_SIZE, Title.GOLD)
	hud._part("boss bar", panel)
