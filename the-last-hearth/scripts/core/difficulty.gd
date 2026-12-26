class_name Difficulty
extends Object
## D5: Story / Normal / Hard. Chosen at New Game, changed at any time in the pause menu, kept in the save
## (GameState.difficulty). It only turns three factors: damage Maren takes, how long attacks announce
## themselves, and how much healing gives back. Nothing is locked, no reward and no ending changes.
## Normal is the game as it was balanced until D4: every factor is 1.

enum Level { NORMAL, STORY, HARD }

## In the order the menus show them.
const ORDER: Array[int] = [Level.STORY, Level.NORMAL, Level.HARD]
const NAME_KEYS: Dictionary[int, StringName] = {Level.STORY: &"DIFFICULTY_STORY", Level.NORMAL: &"DIFFICULTY_NORMAL", Level.HARD: &"DIFFICULTY_HARD"}
const TEXT_KEYS: Dictionary[int, StringName] = {Level.STORY: &"DIFFICULTY_STORY_TEXT", Level.NORMAL: &"DIFFICULTY_NORMAL_TEXT", Level.HARD: &"DIFFICULTY_HARD_TEXT"}
## 🧪 damage taken, length of warnings, healing.
const DAMAGE: Dictionary[int, float] = {Level.STORY: 0.5, Level.NORMAL: 1.0, Level.HARD: 1.25}
const WARNING: Dictionary[int, float] = {Level.STORY: 1.3, Level.NORMAL: 1.0, Level.HARD: 0.9}
const HEALING: Dictionary[int, float] = {Level.STORY: 1.5, Level.NORMAL: 1.0, Level.HARD: 0.85}
## Hits and heals are whole points, mostly 1: what a factor leaves over waits here for the next one.
const START: float = 0.5

static var _damage_left: float = START
static var _heal_left: float = START


static func current() -> int:
	return GameState.difficulty


static func warning_factor() -> float:
	return WARNING[current()]


## Damage of one hit on Maren. On Story every second small hit only pushes her.
static func scale_damage(amount: int) -> int:
	if amount <= 0 or current() == Level.NORMAL:
		return amount
	_damage_left += amount * DAMAGE[current()]
	var whole: int = floori(_damage_left)
	_damage_left -= whole
	return whole


static func scale_heal(amount: int) -> int:
	if amount <= 0 or current() == Level.NORMAL:
		return amount
	_heal_left += amount * HEALING[current()]
	var whole: int = floori(_heal_left)
	_heal_left -= whole
	return whole


## Forgets what was left over (another level, another game).
static func reset() -> void:
	_damage_left = START
	_heal_left = START


static func next(level: int) -> int:
	return ORDER[(ORDER.find(level) + 1) % ORDER.size()]
