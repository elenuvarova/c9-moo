class_name Style
extends Object
## The look of Moo: a farm at night. Fonts, colours and sprite paths live here
## so screens share one look. Until Elena picks an art direction everything
## is drawn as flat shapes in these colours (grey box).
##
## Pixel grid: game logic is 320×180 units and the window scales by a whole
## number (×6 at 1080p). One sprite pixel (texel) is half a unit.

## Rounded sans for the HUD, hints and the leaderboard: Nunito ExtraBold (OFL).
const BODY: Font = preload("res://assets/fonts/Nunito-ExtraBold.ttf")
## Cartoon capitals for headings, prompts and shouted words: Luckiest Guy (Apache 2.0).
const DISPLAY: Font = preload("res://assets/fonts/LuckiestGuy-Regular.ttf")

## Text sizes in game units (the window scales them by 6 at 1080p).
## BODY for running text, and smaller for fine print.
const SIZE := 10
const SIZE_SMALL := 6
## DISPLAY for headings and prompts, stamps, and the name-entry letters.
const DISPLAY_SIZE := 12
const DISPLAY_BIG := 16
const DISPLAY_HUGE := 20

## Units per sprite pixel at normal size.
const TEXEL := 0.5

# Night
const SKY := Color("#1b1f3b")
const SKY_LOW := Color("#262b52")
const STAR := Color("#c9cff5")
const MOON := Color("#f4efd0")
const GROUND := Color("#22402f")
const GROUND_EDGE := Color("#2f5a41")
const BAR := Color("#121428")
const BAR_EDGE := Color("#2c3160")

# House
const HOUSE := Color("#5a3f46")
const ROOF := Color("#3a2a33")
const WINDOW_DARK := Color("#141729")
const LAMP := Color("#ffd36b")
const SILHOUETTE := Color("#3b2a1f")
const SHUTTER := Color("#4a2226")
const FARMER := Color("#e9c8a5")
const NIGHTCAP := Color("#7fb2ff")

# UFO and beam
const HULL := Color("#a9b3c9")
const DOME := Color("#7ef0e0")
const LIGHTS := Color("#ff6b9a")
const BEAM := Color(0.45, 0.95, 1.0, 0.32)

# Field
const COW := Color("#f2efe8")
const SPOT := Color("#2a2a33")
const RIBBON := Color("#ff4d5e")
const CHICKEN := Color("#fff6e0")
const COMB := Color("#ff4d5e")
const STRAW := Color("#d8b25a")
const CLOTH := Color("#c9d9ff")
const DOG := Color("#9a6a3f")
const KENNEL := Color("#6b4a3a")

# Text
const INK := Color("#0e1020")
const TEXT := Color("#e8ecf8")
const MUTED := Color("#8b93ad")
const GOOD := Color("#5be37d")
const DANGER := Color("#ff4d5e")
const GOLD := Color("#ffd84a")

## Sprite sheets are horizontal strips of square frames. Empty until the
## art direction is chosen.
const SPRITES := {
	"bg": "res://assets/sprites/bg.png",
	"house": "res://assets/sprites/house.png",
	"cow": "res://assets/sprites/cow.png",
	"cow_float": "res://assets/sprites/cow_float.png",
	"farmer": "res://assets/sprites/farmer.png",
	"ufo": "res://assets/sprites/ufo.png",
	"ufo_moon": "res://assets/sprites/ufo_moon.png",
	"chicken": "res://assets/sprites/chicken.png",
	"dog": "res://assets/sprites/dog.png",
	"kennel": "res://assets/sprites/kennel.png",
	"scarecrow": "res://assets/sprites/scarecrow.png",
	"laundry": "res://assets/sprites/laundry.png",
	"cow_walk_strip": "res://assets/sprites/cow_walk_strip.png",
	"cow_float_strip": "res://assets/sprites/cow_float_strip.png",
	"chicken_walk_strip": "res://assets/sprites/chicken_walk_strip.png",
	"dog_bark_strip": "res://assets/sprites/dog_bark_strip.png",
	"ufo_idle_strip": "res://assets/sprites/ufo_idle_strip.png",
	"calf": "res://assets/sprites/calf.png",
	"prize": "res://assets/sprites/prize.png",
	"farmer_angry": "res://assets/sprites/farmer_angry.png",
	"farmer_fist": "res://assets/sprites/farmer_fist.png",
	"dog_sleep": "res://assets/sprites/dog_sleep.png",
	"grandma": "res://assets/sprites/grandma.png",
	# The other pilots' saucers (Pilots), and every pilot's head for the board.
	"ufo_cyclops": "res://assets/sprites/ufo_cyclops.png",
	"ufo_grey": "res://assets/sprites/ufo_grey.png",
	"ufo_jelly": "res://assets/sprites/ufo_jelly.png",
	"ufo_idle_strip_cyclops": "res://assets/sprites/ufo_idle_strip_cyclops.png",
	"ufo_idle_strip_grey": "res://assets/sprites/ufo_idle_strip_grey.png",
	"ufo_idle_strip_jelly": "res://assets/sprites/ufo_idle_strip_jelly.png",
	"head_green": "res://assets/sprites/head_green.png",
	"head_cyclops": "res://assets/sprites/head_cyclops.png",
	"head_grey": "res://assets/sprites/head_grey.png",
	"head_jelly": "res://assets/sprites/head_jelly.png",
}


## Loads every sprite that exists; missing ones are simply absent, so callers
## fall back to drawing shapes.
static func load_sprites(paths: Dictionary = SPRITES) -> Dictionary:
	var out := {}
	for key in paths:
		var path: String = paths[key]
		if ResourceLoader.exists(path):
			out[key] = load(path) as Texture2D
	return out


## Number of square frames in a horizontal strip.
static func frame_count(texture: Texture2D) -> int:
	var s := texture.get_size()
	return maxi(1, int(s.x / s.y))


## Units per texel for a sprite grown by `growth` (1 = normal), rounded so a
## texel covers a whole number of screen pixels at `screen_scale` (×6 at 1080p).
static func texel_for(growth: float, screen_scale: float) -> float:
	var base_px := TEXEL * screen_scale
	var px := maxf(1.0, roundf(base_px * maxf(growth, 0.0)))
	return px / screen_scale


## Snaps a point to the screen-pixel grid so sprites never straddle pixels.
static func snap(at: Vector2, screen_scale: float) -> Vector2:
	return (at * screen_scale).round() / screen_scale
