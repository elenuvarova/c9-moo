class_name BoothFlow
extends RefCounted
## Screen order and timing, kept independent from the scene tree.

enum Screen { ATTRACT, PLAY, RESULT, NAME, BOARD }
## What the attract screen shows: the title over the bot's run, the bot's run
## on its own (so a queue sees a cow beamed up), or the leaderboard.
enum AttractPhase { TITLE, DEMO, BOARD }

signal screen_changed(screen: Screen)
signal name_confirmed(name: String, score: int)

const _EPS := 0.0001

var screen: Screen = Screen.ATTRACT
var screen_time := 0.0
var last_score := 0
var last_cause := &""
var last_rank := 0
## The place among today's scores that the name screen is for.
var place := 0
var picker: NamePicker
## The attract screen shows the leaderboard by itself; false while the board
## has its own window on a second monitor.
var inline_board := true
## Who flies the saucer (Pilots): left and right on the attract screen pick
## it, and it stays for the next player until someone picks another.
var pilot: StringName = Pilots.DEFAULT

var _tuning: Tuning
var _table: ScoreTable
var _today_start := 0
var _idle_time := 0.0
## The direction last seen on the name screen, rounded so a worn stick that
## trembles does not look like a player.
var _name_dir := Vector2i.ZERO
## Somebody has moved or pressed on this name screen.
var _name_touched := false
var _was_pressed := true
## Left/right as last seen on the attract screen. A push counts only after
## the stick was centred: PILOT_WAIT on arrival, so a stick still pushed from
## the night does not pick a pilot on the way back.
const PILOT_WAIT := 2
## A push counts from half of what the controls report (about two thirds of a
## real stick's travel, past its dead zone), and the stick counts as let go
## only below this: one that trembles around that point is one push, not a
## new pilot and a blip thirty times a second.
const PILOT_REST := 0.25
var _pilot_dir := 0
## The stick as of the last tick: what is held when a screen opens.
var _move := Vector2.ZERO
## Seconds the button has been let go on this screen, and whether the screen
## takes it yet (press_rest, plus result_lock on the result).
var _rest := 0.0
var _armed := true


func _init(tuning: Tuning, table: ScoreTable) -> void:
	_tuning = tuning
	_table = table
	picker = NamePicker.new()


func tick(dt: float, input: Dictionary) -> void:
	var delta := maxf(dt, 0.0)
	screen_time += delta
	var move: Vector2 = input.get("move", Vector2.ZERO)
	_move = move
	var pressed := bool(input.get("beam", false))
	var just_pressed := pressed and not _was_pressed
	_was_pressed = pressed
	if pressed:
		if not _armed:
			_rest = 0.0
	else:
		_rest += delta
		if not _armed and _rest + _EPS >= _tuning.press_rest:
			_armed = screen != Screen.RESULT or screen_time + _EPS >= _tuning.result_lock
	var press := just_pressed and _armed
	match screen:
		Screen.ATTRACT:
			# One pilot per push, so holding a direction does not spin the list.
			var dir := _pilot_dir
			if absf(move.x) >= 0.5:
				dir = signi(roundi(move.x))
			elif absf(move.x) < PILOT_REST:
				dir = 0
			if dir != 0 and _pilot_dir == 0:
				pilot = Pilots.step(pilot, dir)
				screen_time = 0.0 # back to the title, where the pilot is shown
			_pilot_dir = dir
			if press:
				_show(Screen.PLAY)
		Screen.RESULT:
			if screen_time + _EPS >= _tuning.result_time or press:
				_finish_result(press)
		Screen.NAME:
			# A change of direction or a press is a player. A stick stuck in one
			# direction (or a child leaning on it) is not, so it cannot hold the
			# booth here; name_time_max ends even one that flickers.
			var name_dir := Vector2i(roundi(move.x), roundi(move.y))
			if name_dir != _name_dir or press:
				_idle_time = 0.0
				_name_touched = true
			else:
				_idle_time += delta
			_name_dir = name_dir
			if picker.tick(delta, move, press):
				_finish_name()
			elif name_seconds_left() <= 0:
				if last_cause == &"idle" and not _name_touched:
					# One press by somebody passing an abandoned report: nobody's "AAA".
					_show(Screen.BOARD)
				else:
					_finish_name()
		Screen.BOARD:
			if press or screen_time + _EPS >= _tuning.board_time:
				to_attract()


## Attract cycles title (attract_title_time), demo (attract_demo_time), then
## the leaderboard (attract_board_time). A board with nothing today is never
## shown (scores.json keeps earlier days), nor one that has its own window:
## then the cycle is title and demo only.
func attract_phase(today_start := 0) -> AttractPhase:
	var title := _tuning.attract_title_time
	var demo := _tuning.attract_demo_time
	var with_board := inline_board and _table.any_since(today_start)
	var cycle := title + demo + (_tuning.attract_board_time if with_board else 0.0)
	var t := fmod(screen_time + _EPS, maxf(cycle, _EPS))
	if t < title:
		return AttractPhase.TITLE
	if t < title + demo:
		return AttractPhase.DEMO
	return AttractPhase.BOARD


## True while the attract screen shows the leaderboard instead of the title.
func attract_board_visible(today_start := 0) -> bool:
	return screen == Screen.ATTRACT and attract_phase(today_start) == AttractPhase.BOARD


## True once the result screen takes the button: result_lock seconds have
## passed and the button has rested (press_rest), so a press meant for the game
## does not skip the score.
func result_takes_press() -> bool:
	return screen == Screen.RESULT and _armed


## The same for the board after a night: a press leaves it once the button has
## rested.
func board_takes_press() -> bool:
	return screen == Screen.BOARD and _armed


## Whole seconds before the name screen saves the letters shown by itself (a
## quiet screen, or one open for name_time_max); 0 elsewhere.
func name_seconds_left() -> int:
	if screen != Screen.NAME:
		return 0
	var left := minf(_tuning.screen_idle_limit - _idle_time, _tuning.name_time_max - screen_time)
	return maxi(ceili(left - _EPS), 0)


func run_finished(score: int, cause: StringName, today_start: int) -> void:
	last_score = score
	last_cause = cause
	last_rank = 0
	_today_start = today_start
	# A night left with points shows them; one with nothing goes unseen.
	if cause == &"idle" and score <= 0:
		to_attract()
	else:
		_show(Screen.RESULT)


## The start of today: midnight may pass while a report is up, and the name is
## then saved in the new day.
func set_today(today_start: int) -> void:
	_today_start = today_start


## Treat the button as held until it is let go, so a press used up elsewhere
## (closing the operator menu) does not also start a run or skip a screen.
func swallow_press() -> void:
	_was_pressed = true


## Starts a run straight away (video takes; the booth starts runs with the button).
func start_play() -> void:
	_show(Screen.PLAY)


func to_attract() -> void:
	_show(Screen.ATTRACT)


func _finish_result(pressed: bool) -> void:
	if last_cause == &"idle" and not pressed:
		# Nobody is here to type a name: no "AAA" on the board.
		to_attract()
	elif _table.qualifies(last_score, 10, _today_start):
		place = _table.place_for(last_score, _today_start)
		_show(Screen.NAME)
	else:
		_show(Screen.BOARD)


func _finish_name() -> void:
	name_confirmed.emit(NamePicker.clean(picker.name()), last_score)
	_show(Screen.BOARD)


func _show(next: Screen) -> void:
	screen = next
	screen_time = 0.0
	_idle_time = 0.0
	_name_dir = Vector2i(roundi(_move.x), roundi(_move.y))
	_name_touched = false
	_pilot_dir = PILOT_WAIT
	_rest = 0.0
	_armed = false
	if next == Screen.NAME:
		picker = NamePicker.new(_move)
	screen_changed.emit(screen)