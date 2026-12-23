You are the 3D prop artist for a Roblox game, "Microwave a Meal". Write exactly two Luau files in this directory (nothing else): Microwaves.luau and Foods.luau. They are pure data modules: `--!strict`, no Roblox services, no functions beyond small local helpers. You may use Color3, Vector3, CFrame, Enum.

Part record: { Name: string, Shape: "Block"|"Cylinder"|"Ball"|"Wedge", Size: Vector3, CFrame: CFrame, Color: Color3, Material: Enum.Material, Transparency: number? }
CFrame is relative to the model origin = centre of the BOTTOM of the object (y=0 is the surface it sits on). Front faces -Z. Units are studs. Reminder: a Roblox Cylinder's axis runs along local X, so upright cylinders need CFrame.Angles(0,0,math.rad(90)) and Size = (height, diameter, diameter). Balls need equal x/y/z sizes. A Wedge slopes up towards its local +Z.
Avoid coplanar overlapping faces (z-fighting): offset details by at least 0.03.

Microwaves.luau returns an array of 10 { Name: string, Parts: {Part} }. Each microwave: main box roughly 6 wide (X) x 3.6 high x 4 deep, hollow cavity so food can be seen inside: build shell panels (back, top, bottom, left, right/control column), not a solid block. Extras such as fins, antennae, orbiters may extend up to 2 studs beyond. 12-40 parts each. Every microwave MUST have exactly one part of each of these names:
 "Glass" (door window, front, Enum.Material.Glass, Transparency about 0.55),
 "Handle",
 "Screen" (thin block on the front of the control column at right as seen from the front (that is, at -X), its front face toward -Z, at least 1.3 wide x 0.6 high, dark colour, nothing covering it),
 "Turntable" (thin upright cylinder inside the cavity, top surface at about y=0.7, diameter about 2.6),
 "Lamp" (small Neon block inside the cavity ceiling).
Leave the space above the turntable clear for food (2.4 x 1.7 x 2.4). Everything else may have any name.
The ten tiers, each with an unmistakable silhouette and palette:
 1 Dorm Dinger - tiny grimy beige, dented, held with tape, sticky note
 2 Breakroom Beeper - bland office white/grey, too many buttons
 3 Retro Rocket - 1950s teal and cream, fins, chrome trim
 4 Chrome Crisper - mirror metal, big dial
 5 Turbo Toaster - red racing paint, stripes, exhaust pipes, spoiler
 6 Golden Nuker - gold, hazard stripes, cooling tower on top
 7 Plasma Plater - dark with purple/cyan neon coils
 8 Haunted Hummer - crooked dark wood and green glow, bat-ears, teeth on the door edge
 9 Black Hole Box - black slabs, orange accretion ring segments floating around it
 10 The Big Bang - white/gold celestial, star rays, floating planets

Foods.luau returns { Foods = array of 8 { Name, Parts }, Mystery = { Name, Parts } }. Each fits in 2.4 x 1.6 x 2.4 and has 6-28 parts, includes its plate or tray, chunky and cartoonish. Order: Freezer-Burned Peas; Cup Noodles; Cheesy Burrito; Pizza Rolls; Mac & Cheese; Deluxe TV Dinner; Molten Lava Cake; Golden Lasagna. Mystery = Mystery Meal: foil tray with hazard tape and green neon glow leaking.

Check your syntax and the arithmetic of positions carefully; no Roblox runtime is available here. Finish with a brief summary.
