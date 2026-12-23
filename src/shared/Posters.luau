--!strict
-- Motivational posters, drawn by Client/Scenery. `picture` is a name from Shared/Images.
export type Poster = { top: string, bottom: string, picture: string, paper: Color3, ray: Color3 }

local rgb = Color3.fromRGB
local RED, TEAL, NAVY, PLUM, GREEN, RUST = rgb(204, 52, 40), rgb(28, 128, 124), rgb(36, 58, 110), rgb(112, 58, 150), rgb(62, 130, 66), rgb(214, 104, 34)
local YELLOW, MINT, SKY, PINK, LIME, CREAM = rgb(255, 200, 60), rgb(96, 200, 180), rgb(96, 140, 220), rgb(200, 130, 230), rgb(150, 206, 90), rgb(255, 206, 130)

-- The first eight hang in the kitchens, one each; the rest are around the food court
-- and the last two in the diner.
return {
	{ top = "HANG IN THERE", bottom = "0:30 left", picture = "buddy_1", paper = TEAL, ray = MINT },
	{ top = "DREAM BIG", bottom = "Start frozen", picture = "food_1", paper = NAVY, ray = SKY },
	{ top = "FOCUS", bottom = "Stare at the door", picture = "buddy_3", paper = RED, ray = YELLOW },
	{ top = "NEVER GIVE UP", bottom = "Give it another minute", picture = "food_2", paper = PLUM, ray = PINK },
	{ top = "STAY WARM", bottom = "Even in the middle", picture = "icon_heat", paper = NAVY, ray = SKY },
	{ top = "FAILURE", bottom = "is just extra crispy", picture = "buddy_2", paper = RUST, ray = CREAM },
	{ top = "PATIENCE", bottom = "It goes round. So do you.", picture = "food_5", paper = GREEN, ray = LIME },
	{ top = "KNOW YOUR WORTH", bottom = "Then add Tips", picture = "icon_tips", paper = PLUM, ray = PINK },
	{ top = "BELIEVE", bottom = "in your leftovers", picture = "food_4", paper = RED, ray = YELLOW },
	{ top = "YOU ARE A MEAL", bottom = "Not a snack", picture = "food_8", paper = NAVY, ray = SKY },
	{ top = "TEAMWORK", bottom = "One cooks. Seven watch.", picture = "buddy_4", paper = GREEN, ray = LIME },
	{ top = "RISE AND SHINE", bottom = "Then rotate", picture = "buddy_5", paper = RUST, ray = CREAM },
	{ top = "BE THE DING", bottom = "you want to hear", picture = "icon_rush", paper = TEAL, ray = MINT },
	{ top = "AIM HIGHER", bottom = "Past the last number", picture = "icon_overload", paper = PLUM, ray = PINK },
	{ top = "ONE DAY", bottom = "or 3 minutes on high", picture = "food_6", paper = RED, ray = YELLOW },
	{ top = "LET IT STAND", bottom = "You've earned a rest", picture = "buddy_6", paper = TEAL, ray = MINT },
	{ top = "SERVE WITH PRIDE", bottom = "They can smell fear", picture = "food_7", paper = NAVY, ray = SKY },
	{ top = "GREEN MEANS GO", bottom = "White means not yet", picture = "icon_flavour", paper = GREEN, ray = LIME },
} :: { Poster }
