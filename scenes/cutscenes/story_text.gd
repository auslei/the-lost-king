class_name StoryText
## Every line of story text in one place. Edit freely: each line is
## [who speaks, what they say]. The cutscene scripts read from here.

const KNIGHT := "Knight"
const WANDERER := "Old Wanderer"
const ELDER := "Elder Tobin"
const MARA := "Mara"
const BRAM := "Bram"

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


## --- Hollowmere, the village past Ashmaw's yard ---

## The village elder: what happened to the King.
const ELDER_FIRST := [
	[ELDER, "A knight... walking in from the cemetery road? Then the Grave Cat is dead."],
	[ELDER, "Ashmaw kept us shut in Hollowmere for longer than I can count."],
	[KNIGHT, "I'm looking for the King."],
	[ELDER, "The King? He passed through here once. Before the light began to fail."],
	[ELDER, "He stayed a night in the old Weaver house, at the end of the street."],
	[ELDER, "Nobody has opened its door since. Nobody can."],
]
const ELDER_REPEAT := [ELDER, "The Weaver house. The King slept there, once."]

## Mara: thanks, and a hint about the secret walls.
const MARA_FIRST := [
	[MARA, "You're the one who slew the beast? Thank you. Truly."],
	[MARA, "My brother used to hide in the cemetery as a boy."],
	[MARA, "He swore some of the old walls there were hollow. Strike one hard enough, and it crumbles."],
	[MARA, "He found shards and sapphires behind them. Or so he said."],
]
const MARA_REPEAT := [MARA, "Hollow walls. Strike them. My brother always did."]

## Bram: the hint to the hidden door.
const BRAM_FIRST := [
	[KNIGHT, "The Weaver house. How do I get in?"],
	[BRAM, "Not through the front. That door hasn't moved in years."],
	[BRAM, "But my grandfather said there's a way in from above."],
	[BRAM, "There's a ladder round the side. Up to the roof. Look at the windows."],
]
const BRAM_REPEAT := [BRAM, "From above. The roof windows."]

## The hidden door: a loose shutter on the Weaver house roof. The end of the game for now.
const HIDDEN_DOOR := [
	[KNIGHT, "This shutter... it's loose."],
	[KNIGHT, "There's a crest scratched into the frame. A crown."],
	[KNIGHT, "He was here."],
]


## Says a list of lines in order.
static func say_all(d: CutsceneDirector, lines: Array) -> void:
	for line in lines:
		await d.say(line[0], line[1])
