You are the 3D prop artist for the Roblox game "Microwave a Meal". Do not use tools or write files. Reply with ONLY one luau code block containing one complete `--!strict` Luau module, pure data, small local helpers allowed.

Part record: { Name: string, Shape: "Block"|"Cylinder"|"Ball"|"Wedge", Size: Vector3, CFrame: CFrame, Color: Color3, Material: Enum.Material, Transparency: number? }
CFrame is relative to the model origin = centre of the BOTTOM. Front faces -Z (seen from the front, -X is on the right). Studs. A Cylinder's axis is local X, so upright ones need CFrame.Angles(0,0,math.rad(90)) and Size=(height,diameter,diameter). Balls need equal sizes. A Wedge slopes up towards local +Z. No coplanar overlapping faces: offset by at least 0.03.

Return { Buddies = array of 6 { Name, Parts }, Vending = { Name, Parts }, SpiceRack = { Name, Parts }, MysteryBox = { Name, Parts } }.
Buddies are cute blocky living leftovers, 5-14 parts each, about 1.5 wide x 1.6 tall x 1.5 deep, with two eyes and a mouth on the front and stubby feet:
 1 "Frozen Pea" green cube with frost  2 "Nugget" golden brown with crumbs  3 "Meatball" dark brown with red sauce on top  4 "Burrito" tan, standing in foil, green top  5 "Mince and Cheese Pie" wide golden pie with a lid and steam hole  6 "Sentient Lasagne" red/cream layers, crispy yellow top
Vending: "Vending" vending machine 5 wide x 8 tall x 3.6 deep, 12-26 parts: one body part named "Body" (its colour is changed per machine by code), glass window with little food cubes on shelves, keypad, glowing neon slot, pickup flap.
SpiceRack: "Spice Rack" 5 wide x 7 tall x 2.6 deep, 14-28 parts: wooden shelves (main back panel named "Body"), rows of colourful jars.
MysteryBox: "Mystery Box" 3x3x3 purple box with a yellow question mark built from blocks on the front, 8-14 parts.
