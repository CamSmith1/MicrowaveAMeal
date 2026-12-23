You are the 3D prop artist for the Roblox game "Microwave a Meal". A player's kitchen transforms through ten themes. Do not use tools or write files. Reply with ONLY one luau code block containing one complete `--!strict` Luau module, pure data, small local helpers allowed (keep it compact).
Part record: { Name: string, Shape: "Block"|"Cylinder"|"Ball"|"Wedge", Size: Vector3, CFrame: CFrame, Color: Color3, Material: Enum.Material, Transparency: number? }
Origin = bottom centre. Front faces -Z (seen from the front, -X is on the right). Studs; a character is 5 tall. A Cylinder's axis is local X, so upright ones need CFrame.Angles(0,0,math.rad(90)) and Size=(height,diameter,diameter). Balls need equal sizes. A Wedge slopes up towards local +Z. No coplanar overlapping faces: offset by at least 0.03. No lettering.

Return an array of 10 { Name: string, Left: {Part}, Right: {Part}, Side: {Part} }.
Left and Right stand against the back wall either side of the microwave counter (which is 2.9 high): each at most 9 wide (X) x 7.8 high x 4.6 deep, 10-22 parts. Side stands against a side wall: at most 9 wide x 7 high x 3.6 deep, 8-18 parts. Chunky, cartoonish, instantly recognisable themes:
 1 Student Flat: Left = tiny messy fridge with pizza boxes on top; Right = sink piled with dirty dishes; Side = sagging sofa
 2 Family Kitchen: Left = big white fridge with drawings; Right = oven with pot and extractor hood; Side = small dining table with high chair
 3 Office Break Room: Left = water cooler and coffee machine on counter; Right = grey cabinets with mugs; Side = photocopier and filing cabinet
 4 Petrol Station: Left = slushie machine and hot dog roller; Right = drinks fridge; Side = petrol pump with hose and tyre stack
 5 Restaurant: Left = steel range with flames and pans; Right = plating pass with heat lamps and plates; Side = wine rack
 6 Industrial: Left = big boiler with pipes and gauge; Right = conveyor belt with trays; Side = stacked crates and barrels, hazard stripes
 7 Laboratory: Left = bench with flasks and glowing liquids; Right = computer console with screens; Side = specimen tube holding a floating nugget
 8 Nuclear: Left = reactor core glowing green; Right = control desk with levers; Side = leaking yellow barrels
 9 Plasma: Left = plasma coil tower, pink neon; Right = crystal cluster; Side = hovering purple energy orb on pedestal
 10 Black Hole: Left = black monolith with orange cracks; Right = floating asteroid chunks with a mini fridge drifting; Side = black hole with orange ring on a stand
