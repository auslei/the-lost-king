class_name StoryText
## Every line of story text in one place. Edit freely: each line is
## [who speaks, what they say]. The cutscene scripts read from here.

const KNIGHT := "Knight"
const WANDERER := "Old Wanderer"

## The knight wakes at the shrine (first time the game starts).
const INTRO := [
	[KNIGHT, "...Where... am I?"],
	[KNIGHT, "A shrine. Did I fall asleep here?"],
	[KNIGHT, "I can't remember anything. Not even why I'm here."],
]

## First talk with the Old Wanderer.
const WANDERER_FIRST := [
	[KNIGHT, "You there. Where is this place?"],
	[WANDERER, "Another one wakes. They always wake at the shrine."],
	[WANDERER, "This is the End World. The last ember of everything that was."],
	[KNIGHT, "The End World? I don't remember how I got here."],
	[WANDERER, "None of us do. Memory is the first thing the dark takes."],
	[WANDERER, "The King is lost. Since he left his throne, the light has faded."],
	[WANDERER, "Find the King, and the light may return to the world."],
	[KNIGHT, "Where do I begin?"],
	[WANDERER, "Beyond the fog. Always beyond the fog."],
]

## Talking to the Old Wanderer again.
const WANDERER_REPEAT := [WANDERER, "Find the King. Bring back the light."]

## Walking near the fog gate the first time.
const FOG_WARNING := [
	[KNIGHT, "That fog... something waits behind it."],
]


## The far end of the Cemetery, after Ashmaw falls (stand-in for the next area).
const ROAD_ONWARD := [
	[KNIGHT, "The road climbs on, past the cemetery wall..."],
	[KNIGHT, "Wherever the King went, it was this way."],
	["", "(The next area is still being built. Thanks for playing!)"],
]


## Says a list of lines in order.
static func say_all(d: CutsceneDirector, lines: Array) -> void:
	for line in lines:
		await d.say(line[0], line[1])
