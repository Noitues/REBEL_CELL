class_name CityViewLookData
extends Resource
## The numbers of the city view (`scripts/ui/city_view/`), art-owned: tune `content/config/city_view_look.tres`, never the
## views. px are of a 1280x720 screen, lengths metres of city, times seconds. Boards: docs/storyboards/transitions/.

const CONFIG_PATH := "res://content/config/city_view_look.tres"

## The city view is the map of the campaign in the game; off: the old HQ page is.
@export var on: bool = false

@export_group("Camera")
@export var yaw_deg: float = 135.0
@export_range(20.0, 90.0) var pitch_deg: float = 40.0
## World units of one metre, and how far off the camera stands.
@export var metre: float = 0.1
@export var distance: float = 2600.0
## REST: every place that counts stands in this part of the screen (px), and the screen is never less than so many metres wide.
@export var room: Rect2 = Rect2(130, 100, 960, 570)
@export var least_wide: float = 7600.0
## Room their HQ's tower needs above its foot (px).
@export var tower_room: float = 126.0
## The same once it can be taken: a little higher up, so that all of it is clear.
@export var finale_room: float = 152.0
## With a raid at hand: room under the place they start from and under the wanted one, for their signs (px).
@export var raid_room: Vector2 = Vector2(24, 60)
## Half as wide as the names of the places they want (px).
@export var raid_names: float = 56.0
## PICKED: closer by this share, the place this share of the way to that px.
## No place lies under the photos of the crew, the row over them or the raid's verb: so far off them (px: beside, above), the row's right end, and that while a raid
## is at hand, the verb; the picture is moved in such steps, so many each way, and made wider by so much, at most so often.
@export var clear_of: Vector2 = Vector2(26, 34)
@export var clear_row: Vector2 = Vector2(330, 500)
@export var clear_verb: Rect2 = Rect2(970, 590, 310, 130)
@export var clear_step: float = 20.0
@export var clear_steps: int = 12
@export_range(1.0, 1.2) var clear_wider: float = 1.05
@export var clear_widths: int = 14
@export_range(0.2, 1.0) var lean: float = 0.66
@export_range(0.0, 1.0) var pull: float = 0.45
@export var pull_to: Vector2 = Vector2(640, 340)
@export var sky: Color = Color("#05060d")
@export var bloom: float = 0.55
@export var deck_height: float = 19.0

@export_group("Light")
## How much of a night's life the ground has that is not ours: cold windows and a few small signs. 0: nearly dark.
@export_range(0.0, 1.0) var their_life: float = 1.0
## The light round their tower while all its powers burn: reach (metres) and strength; it sinks to this share of it with the last power.
@export var core_quarter: Vector2 = Vector2(2300, 1.35)
@export_range(0.0, 1.0) var core_least: float = 0.3
## The same while their HQ waits for us, however few of its powers burn.
@export_range(0.0, 1.0) var core_open: float = 0.55
## The neon of a few of their quarters, the traffic on their main streets, their lights in the water: how strong.
@export_range(0.0, 3.0) var neon_life: float = 1.5
## On the map the neon of nobody's ground keeps to a few small groups (`CityNeon`): how far each reaches, how far apart they are, how far off every place (metres); the letters of its signs on the roofs (metres), their colours.
@export var neon_reach: float = 350.0
@export var neon_apart: float = 1000.0
@export var neon_off: float = 560.0
@export var neon_word: float = 66.0
## How high their middle is (metres): just over the roofs there.
@export var neon_high: float = 125.0
## A sign is so far off every place, so that nobody reads it with a place's name (metres).
@export var neon_word_off: float = 690.0
## No violet so near our home, whose pink it would be taken for (metres).
@export var neon_violet_off: float = 1900.0
@export var neon_words: PackedColorArray = PackedColorArray([Color("#84b0f0"), Color("#ac90ea")])
@export_range(0.0, 2.0) var traffic_life: float = 1.0
@export_range(0.0, 2.0) var bank_life: float = 0.6
## Their windows keep together, blocks lit and blocks dark (0: an even grain); the five main roads that lead the eye; how much light the water holds.
@export_range(0.0, 1.0) var their_blocks: float = 1.0
@export_range(0.0, 3.0) var guide_life: float = 1.1
@export_range(0.0, 3.0) var water_life: float = 1.1
## Our own ground against all that: the brightest.
@export_range(1.0, 2.0) var our_gain: float = 1.5
## On the map each of our quarters keeps to one of these hues, never the same as beside it: the first is our HQ's and nobody else's, the others are one window-gold in four brightnesses; the shader gives each brightness its own grain of windows; so wide (metres) is half the ink between two of them.
@export var our_hues: PackedColorArray = PackedColorArray([Color("#ff3f97"), Color("#ffb443"), Color("#de9d3a"), Color("#b07c2e"), Color("#805a22")])
@export var quarter_ink: float = 16.0
## Our HQ's own quarter is so much brighter than the rest of ours, once there is more of it.
@export_range(1.0, 2.5) var home_gain: float = 1.6
## The line of light round all that is ours: its width (px) and that of its glow, how strong the glow.
@export var our_line: Vector2 = Vector2(2.0, 7.0)
@export_range(0.0, 1.0) var our_line_glow: float = 0.22
## Their HQ can be taken: its disc (px) and where that hangs from the tower's foot; the light it throws on that foot (two discs, px, and how strong); its name.
## How much darker only the ground is that is not ours, while their HQ waits and while a raid is at hand.
@export_range(0.0, 1.0) var finale_outside: float = 0.2
@export_range(0.0, 1.0) var raid_outside: float = 0.28
## The place won last keeps a warmer edge until the next one: so wide (metres), so strong.
@export var fresh_edge: Vector2 = Vector2(150, 1.6)
## And its border a light of its own: how wide (px), how strong.
@export var fresh_line: Vector2 = Vector2(4.5, 0.9)
@export var finale_coin: float = 33.0
@export var finale_at: Vector2 = Vector2(-62, -4)
@export var finale_light: Vector3 = Vector3(38, 60, 0.12)
@export var finale_text: int = 30
## How far its light lies on the ground against a lamp's.
@export var finale_reach: float = 1.9
## The warmth round our HQ on the first evening: reach (metres) and strength; it is gone when so many places are ours.
@export var our_glow: Vector2 = Vector2(1400, 2.0)
@export var our_glow_until: int = 7
## A lamp's reach on the ground (metres); how bright the lamps of places not picked stay; how much brighter one shines that is pointed at.
@export var lamp_reach: float = 330.0
## Round every place the city is quiet for so many metres, so that its pin reads.
@export var calm_reach: float = 230.0
@export_range(0.0, 1.0) var lamp_other: float = 0.4
@export var lamp_hot: float = 1.2
@export var lamp_rest: float = 0.95
## When the city is the player's again every open place flares once, one after the other: seconds, seconds between two, how much larger its sign, how much brighter its lamp.
@export var call_seconds: float = 0.7
@export var call_step: float = 0.07
@export var call_grows: float = 0.45
@export var call_light: float = 0.6
## A raid is announced: once their way has reached the place they want, red light flares on it once. Reach (metres), seconds, strength; its sign grows by `call_grows`.
@export var alarm_reach: float = 520.0
@export var alarm_seconds: float = 1.1
@export var alarm_light: float = 1.7
## The places that can be taken come up one after the other (`CityView.raise_lamps`): seconds each, seconds apart.
@export var lamp_comes: Vector2 = Vector2(0.35, 0.12)
## How much darker the city is while a raid would be drawn, and while the market is open.
@export_range(0.0, 1.0) var raid_dark: float = 0.34
@export_range(0.0, 1.0) var market_dark: float = 0.1
## Where it burns after a raid: reach (metres) and strength.
@export var fire: Vector2 = Vector2(420, 1.1)
## Chimneys that smoke on our ground, one puff is so big (metres).
@export var smokes: int = 12
@export var smoke_size: Vector2 = Vector2(300, 640)

## A front over new ground: one step of its edge (metres); its streets are white-hot for one step and warm for one more, so bright; its houses
## come up to so many steps later, in clusters so wide (metres); how long it all runs (seconds).
@export var front_edge: float = 150.0
@export var front_hot: float = 2.4
@export var front_late: float = 2.0
@export var front_cluster: float = 140.0
@export var front_seconds: float = 0.6

@export_group("Marks (px)")
@export var coin: float = 20.0
## The white edge of a place that can be taken: so much broader than of all other discs.
@export var free_edge: float = 3.0
@export var coin_ours: float = 12.0
## A place of ours where a deeper site can be taken: a thin ring so far outside our sign, and its width.
@export var next_ring: Vector2 = Vector2(6.0, 2.5)
## An open place nobody reaches: its thin ring, its line, how strong, and how much so while it is pointed at; the line to it from the place of ours (share of the pencil's width).
@export var far_ring: Vector4 = Vector4(16.0, 2.0, 0.85, 1.0)
@export var far_line: float = 0.6
@export var coin_home: float = 17.0
## Our HQ's health: one of its ten blocks, and the gap to the next; from so many tenths down it flickers: seconds red, seconds pink.
@export var home_bar: Vector2 = Vector2(8, 12)
@export var home_gap: float = 3.0
@export var home_low: int = 3
## Then it burns: how far round it all has gone out (metres), how large its smoke is, and how far its sign stands off it (px), so that the fire is seen.
@export var home_burnt: float = 260.0
@export var home_smoke: float = 2.7
@export var home_lift: Vector2 = Vector2(-33, 74)
## And its disc is larger than that of any place to take (px).
@export var home_coin: float = 26.0
## The word HQ while it burns: scorched, and in the light of the fire, by turns.
@export_range(0.0, 1.0) var door_soot: float = 0.3
@export var door_burnt: Color = Color("#e0c8b8")
@export var door_lit: Color = Color("#ffa050")
@export var home_flicker: Vector2 = Vector2(0.42, 0.26)
## How near the pointer must come to a place, and how near a photo must be let go to it.
@export var point_reach: float = 34.0
@export var drop_reach: float = 95.0
## Where the name, the signs of what a place gives and the photo stand from the coin; the signs make room for a photo.
@export var name_at: Vector2 = Vector2(-30, -74)
@export var gives_at: Vector2 = Vector2(0, 58)
@export var gives_gap: float = 74.0
@export var gives_aside: Vector2 = Vector2(-44, 0)
@export var sent_at: Vector2 = Vector2(100, 10)
## The name of the place they want, from its sign (px): its middle, under the ring.
@export var wanted_at: Vector2 = Vector2(0, 53)
## So much lower at our HQ, whose health is between.
@export var wanted_home: float = 13.0
## The same over the ring, where their way comes from below.
@export var wanted_over: Vector2 = Vector2(0, -38)
## The ring round a place they want, and how much larger the last one's is when they want several; those ways keep so far off each other, our HQ and the other places (metres).
@export var wanted_ring: Vector2 = Vector2(34, 27)
@export var wanted_last: float = 1.35
@export var ways_clear: float = 420.0
## How far from the sign of the place they want their way ends (px): outside the ring round it.
@export var way_short: float = 58.0
## A raid drawn on the map: dash and gap.
@export var dash: Vector2 = Vector2(15, 18)
## From their HQ to where they start, when that is so far off it (metres): a thinner line, so wide (px), so strong.
@export var lead_from: float = 700.0
@export var lead_line: Vector2 = Vector2(4.0, 0.95)
## It keeps so far off the way they take from there (metres).
@export var lead_clear: float = 350.0

@export_group("Text and photos")
## The four sizes of words (px): what is said beside, names, what matters most now, the Heat itself.
@export var text_small: int = 13
@export var text_name: int = 17
@export var text_big: int = 22
## A price on a card of the market, in grease pencil.
@export var text_price: int = 24
@export var text_heat: int = 32
## A card's shadow; a portrait's light, and that of who is lost.
@export var card_shade: Color = Color(0, 0, 0, 0.6)
@export var photo_light: Color = Color(1.25, 1.25, 1.25)
@export var photo_lost: Color = Color(0.3, 0.3, 0.34)

@export_group("Hand (px)")
@export var hand_at: Vector2 = Vector2(40, 584)
@export var hand_step: float = 112.0
@export var card_size: Vector2 = Vector2(100, 124)
@export var tabs_at: Vector2 = Vector2(40, 516)
@export var tabs_px: int = 24
## In the campaign: HQ and MARKET (their left end, px, on their middle line) and the foot of the credits right of them.
@export var doors_at: Vector2 = Vector2(40, 558)
@export var doors_gap: float = 8.0
@export var credits_at: Vector2 = Vector2(228, 568)
## The line that says what to do, the first time: from the upper right corner of the last photo; its letters.
@export var hint_at: Vector2 = Vector2(26, 44)
@export var hint_px: int = 26
## How far a card is lifted that is pointed at; how far the photos lift when it is their turn.
@export var lift: float = 22.0
@export var ask_lift: float = 6.0
## A photo at a place where somebody is locked, as a share of the hand's, and how far from its coin.
@export var posted_scale: float = 0.52
@export var posted_at: Vector2 = Vector2(50, -30)
## The small photo at the place where somebody is posted who can be sent.
@export var pin_scale: float = 0.36
@export var pin_at: Vector2 = Vector2(36, -20)
@export var sent_scale: float = 1.0
## The same when a raid is drawn as well and the camera has not leaned in.
@export var sent_scale_far: float = 0.8
@export var tilt_deg: float = 6.0
## A dragged photo hangs behind the pointer: degrees for 1000 px a second, at most so many.
@export var drag_tilt: Vector2 = Vector2(9, 10)
@export var drag_from: float = 8.0
## Right edge and middle of the verb.
@export var verb_at: Vector2 = Vector2(1236, 648)
## The sticker of the raid at hand, its lower right corner: nobody is sent then, and the place of JACK IN is free.
@export var raid_at: Vector2 = Vector2(1256, 700)
## The sign FOR THIS RAID right of the row over the hand, and how high over the pieces it is said how many there may be.
@export var pieces_gap: float = 16.0
## Where a runner stays who has just won: where the answers hang, the best first (`CityAnswerSpot.find`: px from the middle of the place, and which point of them that is, as shares
## of their size), and the gap from one to the next.
@export var stay_at: Array[Vector4] = [Vector4(0, 64, 0.5, 0), Vector4(-50, 64, 0, 0), Vector4(50, 64, 1, 0), Vector4(0, -72, 0.5, 1), Vector4(-50, -72, 0, 1), Vector4(50, -72, 1, 1),
		Vector4(-66, 0, 1, 0.5), Vector4(92, 0, 0, 0.5)]
@export var stay_gap: float = 8.0
## TO THE CITY on the old HQ page: its upper left corner.
@export var to_city_at: Vector2 = Vector2(560, 74)

@export_group("Heat line (px)")
@export var heat_bar: Rect2 = Rect2(340, 22, 560, 20)
## The tape under it: how far it reaches past the bar at the left, above and below, and at the right; its paper and ribs; a marker stroke's step; a raid's sticker.
@export var heat_tape: Vector3 = Vector3(122, 8, 12)
@export var heat_paper: Color
@export var heat_rib: Color
@export var heat_stroke: float = 11.0
@export var heat_raid: float = 10.0

@export_group("Times (s)")
@export var lean_seconds: float = 0.45
@export var shift_seconds: float = 0.35
## From the press on a place: its name, the hatching from and to, each sign, the photos' lift, their raid from and to.
@export var name_after: float = 0.30
@export var heat_after: Vector2 = Vector2(0.35, 0.50)
## It beats once when it is there: so long (seconds), so much larger. The picked place's sign before it (px).
@export var heat_beat: Vector2 = Vector2(0.3, 0.45)
@export var heat_coin: float = 11.0
@export var gives_after: float = 0.45
@export var gives_step: float = 0.05
@export var ask_after: Vector2 = Vector2(0.60, 0.85)
@export var raid_after: Vector2 = Vector2(0.40, 0.60)
@export var dark_seconds: float = 0.2
## A photo: up out of the hand, flying, settling; when the verb slaps on; home again.
@export var take_seconds: float = 0.10
@export var fly_seconds: float = 0.25
@export var land_seconds: float = 0.10
@export var verb_after: float = 0.45
@export var home_seconds: float = 0.20
## The hand changes: cards go in, the others come from and to, one after the other.
@export var swap_out: float = 0.10
@export var swap_in: Vector2 = Vector2(0.08, 0.25)
@export var swap_step: float = 0.02
## Down into a street: the chosen place keeps its light while the picture gets narrower from the first share of its width to the second; the photo leaves the place
## and is on the runner's card at these shares of the way; seconds it takes to go into it.
@export var goal_out: Vector2 = Vector2(0.5, 0.12)
@export var down_photo: Vector2 = Vector2(0.25, 0.95)
@export var down_lands: float = 0.25
## Bought: the card's flight, and what it changes.
@export var buy_seconds: float = 0.30
@export var gain_seconds: float = 0.20
@export var shake_seconds: float = 0.25


## What hangs over the city for a crew of `people` (px; 0: nothing), with the raid's verb when one is at hand.
func over_city(people: int, raid: bool) -> Array[Rect2]:
	var out: Array[Rect2] = []
	if people > 0:
		var right := hand_at.x + (people - 1) * hand_step + card_size.x + clear_of.x
		out.append(Rect2(-9999.0, hand_at.y - clear_of.y, right + 9999.0, 9999.0))
		out.append(Rect2(-9999.0, doors_at.y - clear_of.y * 1.5, maxf(clear_row.y if raid else clear_row.x, right) + 9999.0, 9999.0))
		if raid:
			out.append(clear_verb)
	return out


## What is wrong with these numbers, by name (empty when all is well).
func validate() -> Array[String]:
	var out: Array[String] = []
	for key in ["metre", "distance", "least_wide", "lamp_reach", "alarm_reach", "alarm_seconds", "quarter_ink", "finale_coin", "front_edge", "front_cluster", "coin", "coin_ours", "coin_home", "hand_step", "lean_seconds", "shift_seconds",
			"take_seconds", "fly_seconds", "land_seconds", "home_seconds", "swap_out", "buy_seconds", "gain_seconds", "shake_seconds", "dark_seconds"]:
		if float(get(key)) <= 0.0:
			out.append("%s: must be more than 0" % key)
	for key in ["heat_after", "ask_after", "raid_after", "swap_in"]:
		var v: Vector2 = get(key)
		if v.y <= v.x:
			out.append("%s: must end after it starts" % key)
	for key in ["raid_at", "to_city_at", "doors_at", "credits_at"]:
		if not Rect2(0, 0, 1280, 720).has_point(get(key)):
			out.append("%s: must lie on the screen" % key)
	if goal_out.y <= 0.0 or goal_out.x <= goal_out.y:
		out.append("goal_out: must fall, and stay above 0")
	if down_photo.y <= down_photo.x:
		out.append("down_photo: must end after it starts")
	if home_flicker.x + home_flicker.y < 1.0 / FlashLimiter.new().max_per_second:
		out.append("home_flicker: more flashes a second than the limit")
	if neon_words.size() != 2:
		out.append("neon_words: one for blue, one for violet")
	if our_hues.is_empty():
		out.append("our_hues: at least one")
	if heat_bar.end.x > 915.0:
		out.append("heat_bar: must end by 915, the panels' stickers hang right of it")
	return out
