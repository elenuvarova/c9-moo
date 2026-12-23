class_name Booth
extends Node
## Where the leaderboard lives (T11). With two or more monitors it gets its own
## borderless window covering the screen after the game's: today's top ten, the
## all-time best and the score of the run in progress. With one monitor, on
## the web, or when a monitor is unplugged mid-day, the window closes and the
## board goes back inside the attract screen. Checks the screens once a second.

## A monitor came or went and the count has settled: the game's own window may
## have to go back to its monitor.
signal screens_changed

enum BoardMode { WINDOW, INLINE }

## Seconds between checks of the number of screens.
const POLL := 1.0
## The first check waits for the game window to go full screen and settle.
const START_DELAY := 2.0
## Tries to place the window before giving the board back to attract.
const MAX_TRIES := 3
## Logical size of the board, the same as the game's.
const CANVAS := Vector2i(320, 180)

var flow: BoothFlow
var scores: Scores
## False in the editor, tests and the soak, so no window pops up while working;
## Main sets it for exported desktop builds and for --board-window.
var window_allowed := false
## --board-window: open the window even with one screen, as a small window,
## to check it on a laptop.
var force_window := false
var screen_count_source: Callable = DisplayServer.get_screen_count
var game_screen_source: Callable = DisplayServer.window_get_current_screen
## The screen the board window is really on, -1 if it has none. Tests stub it.
var window_screen_source: Callable = _window_screen
## Where a screen is and how big; a TV may change resolution as it wakes.
var screen_rect_source: Callable = func(screen: int) -> Rect2i:
	return Rect2i(DisplayServer.screen_get_position(screen), DisplayServer.screen_get_size(screen))
## Score of the run being played, or -1. Main sets it every frame.
var live_score := -1
## Place of the name just entered, highlighted on the board.
var last_rank := 0

var mode := BoardMode.INLINE
var window: Window
var _board: Leaderboard
var _board_screen := -1
var _poll := START_DELAY
var _misses := 0
var _last_count := -1
var _settling := false
var _board_rect := Rect2i()
## A new target seen once; the board moves when the next check agrees.
var _pending_target := -1
## Whether the blinking prompt was showing at the last redraw.
var _prompt_on := true
## Redraws asked of the window board; tests read it.
var redraws := 0


static func board_mode(screen_count: int, is_web: bool) -> BoardMode:
	return BoardMode.WINDOW if screen_count >= 2 and not is_web else BoardMode.INLINE


## The monitor after the game's, wrapping round.
static func board_screen(game_screen: int, screen_count: int) -> int:
	return (game_screen + 1) % maxi(screen_count, 1)


func _process(delta: float) -> void:
	_poll -= delta
	if _poll <= 0.0:
		_poll = POLL
		refresh()
	if _board == null:
		return
	var today := scores.today_start() if scores != null else 0
	# The window only redraws on change, so the prompt's blink counts as one.
	var prompt_on := ScreenKit.prompt_visible()
	if _board.live_score != live_score or _board.last_rank != last_rank or _board.today_start != today or prompt_on != _prompt_on:
		_board.live_score = live_score
		_board.last_rank = last_rank
		_board.today_start = today
		_prompt_on = prompt_on
		redraw()


## Draws the window board again, e.g. after the scores were reset.
func redraw() -> void:
	if _board != null:
		_board.queue_redraw()
		redraws += 1


func board_view() -> Leaderboard:
	return _board


## Re-reads the screens and opens, moves or closes the window to match.
func refresh() -> void:
	var count: int = screen_count_source.call()
	var game: int = game_screen_source.call()
	if game < 0 or game >= maxi(count, 1):
		return # displays are being rearranged; look again next time
	if count != _last_count:
		_misses = 0 # a plugged or unplugged monitor is worth another try
		_settling = _last_count >= 0
		_last_count = count
	elif _settling:
		_settling = false
		screens_changed.emit()
	var want := BoardMode.INLINE
	if window_allowed and _misses < MAX_TRIES:
		want = BoardMode.WINDOW if force_window else board_mode(count, OS.has_feature("web"))
	if want == BoardMode.INLINE:
		_close()
	else:
		var target := board_screen(game, count)
		if window == null:
			_open(target, count)
		elif target != _board_screen:
			if target == _pending_target:
				_close()
				_open(target, count)
			else:
				_pending_target = target
		elif window_screen_source.call() != target:
			# The window failed to open or the system moved it (onto the game?).
			_misses += 1
			_close()
			if _misses < MAX_TRIES:
				_open(target, count)
			else:
				want = BoardMode.INLINE
		elif screen_rect_source.call(target) != _board_rect:
			_close()
			_open(target, count)
		else:
			_misses = 0
	mode = want
	if flow != null:
		flow.inline_board = mode == BoardMode.INLINE


func _open(screen: int, count: int) -> void:
	_pending_target = -1
	window = Window.new()
	window.title = "Moo leaderboard"
	window.unfocusable = true # keyboard and gamepad stay with the game
	window.transient = false
	window.content_scale_size = CANVAS
	window.content_scale_mode = Window.CONTENT_SCALE_MODE_CANVAS_ITEMS
	window.content_scale_aspect = Window.CONTENT_SCALE_ASPECT_KEEP
	window.content_scale_stretch = Window.CONTENT_SCALE_STRETCH_INTEGER
	window.close_requested.connect(func() -> void: pass) # only the game closes it
	var real := DisplayServer.get_name() != "headless"
	if count >= 2:
		# A borderless window covering the screen, not native full screen:
		# on macOS full screen makes a new Space, which can take focus from the
		# game or hide it when displays share Spaces.
		window.borderless = true
		window.initial_position = Window.WINDOW_INITIAL_POSITION_ABSOLUTE
		window.position = DisplayServer.screen_get_position(screen) if real else Vector2i.ZERO
		window.size = DisplayServer.screen_get_size(screen) if real else CANVAS
	else:
		# Forced on one screen: a small framed window, for checking on a laptop.
		window.size = CANVAS * 2
	_board = Leaderboard.new()
	_board.table = scores.table if scores != null else null
	_board.footer = Leaderboard.Footer.LIVE
	_board.live_score = live_score
	_board.last_rank = last_rank
	_board.today_start = scores.today_start() if scores != null else 0
	window.add_child(_board)
	add_child(window)
	_board_screen = screen
	_board_rect = screen_rect_source.call(screen)
	var id := window.get_window_id()
	if real and id != DisplayServer.INVALID_WINDOW_ID:
		# Its own vsync would make the game wait for two buffer swaps a frame.
		DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED, id)


func _close() -> void:
	if is_instance_valid(window):
		window.queue_free()
	window = null
	_board = null
	_board_screen = -1
	_pending_target = -1


func _window_screen() -> int:
	if not is_instance_valid(window):
		return -1
	var id := window.get_window_id()
	if id == DisplayServer.INVALID_WINDOW_ID:
		return -1
	return DisplayServer.window_get_current_screen(id)
