class_name StoryText
## Every line of story text in one place. Edit freely: each line is
## [who speaks, what they say]. The cutscene scripts read from here.

const KNIGHT := "Knight"
const WANDERER := "Old Wanderer"
const ELDER := "Elder Tobin"
const MARA := "Mara"
const BRAM := "Bram"
const GARRICK := "Old Garrick"
const CORIN := "Corin"
const ELSBETH := "Elsbeth"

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


## --- Hollowmere, the village past the Bell Warden's yard ---
## (The village can also be reached through the catacombs and the well, so nobody here
## says that a boss is dead.)

## The village elder: what happened to the King.
const ELDER_FIRST := [
	[ELDER, "A knight... come in from the cemetery? Nobody has, since the Bell Warden took the road."],
	[ELDER, "His bell has kept us shut in Hollowmere for longer than I can count."],
	[KNIGHT, "I'm looking for the King."],
	[ELDER, "The King? He passed through here once. Before the light began to fail."],
	[ELDER, "He stayed a night in the old Weaver house, at the end of the street."],
	[ELDER, "Nobody has opened its door since. Nobody can."],
]
const ELDER_REPEAT := [ELDER, "The Weaver house. The King slept there, once."]

## Mara: thanks, and a hint about the secret walls.
const MARA_FIRST := [
	[MARA, "You came through the graves? Past the Warden and all the dead? Thank you for coming. Truly."],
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

## Old Garrick keeps the gate at the end of the street: the way out of this land.
const GARRICK_FIRST := [
	[KNIGHT, "That light. What is it?"],
	[GARRICK, "The Pilgrim Gate. It was dark all my life, until the bell fell silent."],
	[GARRICK, "The King walked through it, they say, and the road beyond took him."],
	[KNIGHT, "Then that is my road too."],
	[GARRICK, "Maybe so. But it opens one way. Finish what you have to do here first."],
]
const GARRICK_REPEAT := [GARRICK, "The gate opens one way. Go through when you are ready."]

## --- The Stolen Wife ---

## At the rockfall under the summit, before anybody asked for help. (He may not know Hollowmere yet.)
const ROCKFALL_HINT := [
	[KNIGHT, "Rocks. The path to the top ends here."],
	[KNIGHT, "These didn't fall by themselves. Somebody in the nearest town may know more."],
]

## Corin, Hollowmere's goatherd. His quest offer follows straight on from this.
const CORIN_FIRST := [
	[CORIN, "You carry a weapon. Then listen, please. Nobody else here will."],
	[CORIN, "My wife Elsbeth took the goats up the mountain. She never came down."],
]
const CORIN_REPEAT := [CORIN, "The top of the mountain, west of the cemetery. Please. Bring Elsbeth home."]
## (What he says when you bring the news is in QUEST_THANKS.)
const CORIN_DONE := [CORIN, "She wants to go back up for the last goat. This time I'm going with her."]

## Elsbeth on the summit, once the giant is beaten.
const ELSBETH_FREED := [
	[ELSBETH, "So somebody did come. I was one good rope away from doing it myself."],
	[KNIGHT, "Are you hurt?"],
	[ELSBETH, "Only my temper. I threw stones at him every morning. He never learned to duck."],
	[ELSBETH, "Thank you, knight. I mean it."],
	[ELSBETH, "Go and tell Corin I'm on my way. I have goats to find first, and he worries."],
]
const ELSBETH_REPEAT := [ELSBETH, "Still here? Tell Corin I'm on my way. I know this mountain better than you do."]
## ...and at home.
const ELSBETH_HOME := [ELSBETH, "He gave you our roof money? Good. The roof never fought a giant."]

## What the gate asks, and what the screen says after it (the end of the demo).
const PORTAL_QUESTION := "Step through the Pilgrim Gate?\nThis ends stage 1."
## Added when quests are still open; their names follow, one per line.
const PORTAL_UNFINISHED := "Still unfinished here:"
const PORTAL_YES := "Step through"
const PORTAL_NO := "Not yet"
const STAGE_END := ["Stage 1 complete", "The next stage is coming soon.", "Thank you for playing the demo."]

## The hidden door: a loose shutter on the Weaver house roof. The end of the game for now.
const HIDDEN_DOOR := [
	[KNIGHT, "This shutter... it's loose."],
	[KNIGHT, "There's a crest scratched into the frame. A crown."],
	[KNIGHT, "He was here."],
]


## --- Quests ---
## By quest id. What the giver says when he asks you: at the end of the first talk, or as a
## talk of its own if you had already met. So the first line must work both ways.
const QUEST_OFFER := {
	"silence_the_bell": [
		[WANDERER, "Hear that bell? The Bell Warden rings it, in the yard past the chapel."],
		[WANDERER, "While it tolls, the dead walk and the road stays shut. Silence it."],
		[KNIGHT, "Then that is where I begin."],
	],
	"beast_below": [
		[ELDER, "Knight. There is something else. Something burns under our feet."],
		[ELDER, "A beast, in the deep hall below the catacombs. At night we hear it through the floor."],
		[KNIGHT, "I'll go down and put an end to it."],
	],
	"stolen_wife": [
		[CORIN, "A giant with the horns of a ram has her, on the hilltop. He pulled the rocks down behind him."],
		[CORIN, "I dug at them every night. One stone holds up all the rest. My brothers will knock it out today."],
		[CORIN, "By the time you are up the mountain, the path is open. But none of us can fight him."],
		[KNIGHT, "I can. I'll bring her back."],
	],
	"find_the_king": [
		[GARRICK, "Hold, knight. One thing, before you step into that light."],
		[GARRICK, "The King went that way and never came back. While he is lost, the dark keeps growing."],
		[GARRICK, "I'm too old for that road. When you are done here, take it, and find the Lost King."],
		[KNIGHT, "I'll find him, wherever it leads."],
	],
}

## What he says instead if you had already done it.
const QUEST_THANKS := {
	"silence_the_bell": [
		[WANDERER, "Listen. No bell. I would have asked you to silence it. Thank you, knight."],
	],
	"beast_below": [
		[ELDER, "The beast below us is quiet at last. That was you? Then Hollowmere owes you its sleep. Thank you."],
	],
	"stolen_wife": [
		[KNIGHT, "The giant is dead. Elsbeth is free."],
		[CORIN, "Free... Is she hurt?"],
		[KNIGHT, "No. She is on her way down."],
		[CORIN, "I didn't dare to hope. Take this, knight. It's all we have saved, and it isn't enough."],
	],
}


## Says a list of lines in order.
static func say_all(d: CutsceneDirector, lines: Array) -> void:
	for line in lines:
		await d.say(line[0], line[1])
