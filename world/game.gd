class_name Game
extends RefCounted
## Which way the game is being played. It is kept here, outside any level, so
## that it survives the level being reloaded.
##   ""         not chosen yet: the forest shows the menu
##   "waves"    skeletons attack in waves; the mage has health and starts with
##              few words, earning more from scrolls between waves
##   "sandbox"  nothing fights back and everything is unlocked, for trying seals out

static var mode := ""
static var best_wave := 0   ## the furthest wave reached since the game was opened
