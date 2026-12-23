--!strict

type Part = {
	Name: string,
	Shape: "Block" | "Cylinder" | "Ball" | "Wedge",
	Size: Vector3,
	CFrame: CFrame,
	Color: Color3,
	Material: Enum.Material,
	Transparency: number?,
}
type Theme = {Name: string, Left: {Part}, Right: {Part}, Side: {Part}}

local V, F, A, rad = Vector3.new, CFrame.new, CFrame.Angles, math.rad
local M = Enum.Material
local plastic, metal, wood = M.SmoothPlastic, M.Metal, M.Wood
local neon, glass, fabric = M.Neon, M.Glass, M.Fabric
local white, cream, black = 0xF0F3F1, 0xF7E3BA, 0x171923
local grey, steel, dark = 0x8995A3, 0xC3CED5, 0x354052
local red, orange, yellow = 0xDF403C, 0xFF822B, 0xFFD438
local green, lime, cyan = 0x36AE73, 0x91FF38, 0x45EEFF
local blue, purple, pink = 0x397BD8, 0x8449E8, 0xFF42C8
local brown, oak, gold = 0x774934, 0xC58A52, 0xE9AE46

local themes: {Theme} = {}
local parts: {Part} = {}

local function group(): {Part}
	parts = {}
	return parts
end

local function theme(name: string): Theme
	local t: Theme = {Name = name, Left = group(), Right = {}, Side = {}}
	table.insert(themes, t)
	return t
end

local function put(n: string, s: "Block" | "Cylinder" | "Ball" | "Wedge",
	size: Vector3, cf: CFrame, c: number, m: Enum.Material?, a: number?)
	table.insert(parts, {
		Name = n, Shape = s, Size = size, CFrame = cf,
		Color = Color3.fromRGB(math.floor(c / 65536) % 256, math.floor(c / 256) % 256, c % 256),
		Material = m or plastic, Transparency = a,
	})
end

local function b(n: string, x: number, y: number, z: number,
	w: number, h: number, d: number, c: number, m: Enum.Material?,
	r: number?, yaw: number?, a: number?)
	put(n, "Block", V(w,h,d), F(x,y,z) * A(0,rad(yaw or 0),rad(r or 0)), c,m,a)
end

local function c(n: string, x: number, y: number, z: number,
	h: number, d: number, col: number, m: Enum.Material?, a: number?)
	put(n,"Cylinder",V(h,d,d),F(x,y,z)*A(0,0,rad(90)),col,m,a)
end

local function disc(n: string, x: number, y: number, z: number,
	h: number, d: number, col: number, m: Enum.Material?)
	put(n,"Cylinder",V(h,d,d),F(x,y,z)*A(0,rad(90),0),col,m)
end

local function ball(n: string, x: number, y: number, z: number,
	d: number, col: number, m: Enum.Material?, a: number?)
	put(n,"Ball",V(d,d,d),F(x,y,z),col,m,a)
end

local function rod(n: string, p: Vector3, q: Vector3, d: number, col: number, m: Enum.Material?)
	put(n,"Cylinder",V((q-p).Magnitude,d,d),CFrame.lookAt((p+q)/2,q)*A(0,rad(90),0),col,m)
end

local function wedge(n: string, x: number, y: number, z: number,
	w: number, h: number, d: number, col: number, m: Enum.Material?, yaw: number?)
	put(n,"Wedge",V(w,h,d),F(x,y,z)*A(0,rad(yaw or 0),0),col,m)
end

local function counter(col: number, top: number)
	b("Cabinet",0,1.35,0.15,7.6,2.7,3.4,col)
	b("Worktop",0,2.83,0,8,0.3,3.8,top,metal)
end

local function plate(x: number, y: number, z: number, col: number)
	c("Plate",x,y,z,0.14,1.48,col)
	c("Plate well",x,y+0.083,z,0.06,1.12,white)
end

local function barrel(x: number, z: number, col: number)
	c("Drum",x,1.36,z,2.72,2.05,col,metal)
	for _,y in {0.19,1.34,2.56} do
		c("Reinforced hoop",x,y,z,0.15,2.16,dark,metal)
	end
end

-- 01 • Student Flat
do
	local t = theme("Student Flat")
	b("Mini fridge",0,1.98,0.12,3.65,3.96,3.35,0xB6CCBB,metal)
	b("Rubber seal",0,2,-1.59,3.52,3.78,0.16,dark)
	b("Door",0,1.99,-1.76,3.46,3.7,0.29,cream)
	b("Handle",-1.33,2.55,-2.02,0.2,1.24,0.22,steel,metal)
	b("Crooked note",0.52,2.77,-1.94,1.02,0.9,0.06,white,plastic,12)
	disc("Magnet",0.5,3.1,-2.015,0.1,0.23,red)
	b("Takeaway flyer",-0.25,1.46,-1.95,1.25,0.69,0.07,yellow,plastic,-17)
	disc("Magnet",-0.27,1.68,-2.03,0.09,0.2,blue)
	for i = 0,2 do
		local x = (i-1)*0.24
		local y = 4.12+i*0.35
		local angle = ({-9,7,-4})[i+1]
		b("Pizza carton",x,y,0,3.12,0.31,2.92,0xD6A468,plastic,0,angle)
		b("Pizza lid",x,y+0.14,0,3.2,0.1,3,cream,plastic,0,angle)
		b("Red carton stripe",x,y+0.208,0,0.48,0.045,2.86,red,plastic,0,angle)
	end

	t.Right = group()
	counter(0x7D9B91,steel)
	b("Sink rim",0,3.04,-0.14,4.5,0.2,2.62,grey,metal)
	b("Sink basin",0,3.14,-0.14,4.09,0.12,2.2,dark,metal)
	rod("Tap riser",V(0,3,1.29),V(0,4.72,1.29),0.22,steel,metal)
	rod("Tap neck",V(0,4.7,1.29),V(0,4.7,0.33),0.22,steel,metal)
	rod("Spout",V(0,4.78,0.33),V(0,4.34,0.33),0.23,steel,metal)
	for i = 0,3 do
		c("Dirty plate",-0.84+i*0.07,3.3+i*0.19,-0.48,0.18,1.64,if i%2==0 then cream else 0xD4E3E8)
	end
	c("Sauce stain",-0.65,3.978,-0.49,0.05,0.69,brown)
	disc("Leaning plate",0.89,3.92,0.14,0.2,1.85,cream)
	disc("Food scraps",0.85,3.85,-0.006,0.09,0.8,0xB98240)
	c("Mug",1.15,3.63,-0.87,0.88,0.72,red)
	c("Cold coffee",1.15,4.085,-0.87,0.04,0.56,brown)
	b("Mug handle",1.57,3.66,-0.87,0.31,0.42,0.19,red)
	b("Sponge",2.96,3.13,-0.44,1.03,0.28,0.67,yellow)
	b("Scrubber",2.96,3.29,-0.44,1.01,0.08,0.65,green)

	t.Side = group()
	for _,x in {-3.12,3.12} do
		b("Stubby foot",x,0.23,0,0.58,0.46,2.45,brown,wood)
	end
	b("Sofa base",0,0.87,0,7.86,0.94,3.12,0x567B71,fabric)
	b("Slumped back",0,2.05,1.07,7.7,2.54,0.93,0x668D7A,fabric)
	for _,s in {-1,1} do
		b("Armrest",s*3.48,1.61,-0.1,1.06,1.67,3.18,0x719881,fabric)
		b("Sunken cushion",s*1.44,1.49,-0.46,2.81,0.65,2.04,0x83A58B,fabric,s*5)
		b("Back cushion",s*1.48,2.47,0.48,2.86,1.65,0.76,0x769D87,fabric,-s*5)
	end
	b("Lost pillow",-2.14,2.28,-0.45,1.27,1.14,0.62,0xE4AB5F,fabric,-22)
	b("Remote",1.75,1.98,-0.8,0.39,0.17,0.9,black,plastic,5,19)
end

-- 02 • Family Kitchen
do
	local t = theme("Family Kitchen")
	b("Fridge body",0,3.32,0.17,4.65,6.64,3.54,0xDDE5E7,metal)
	b("Door gasket",0,3.34,-1.64,4.47,6.38,0.17,dark)
	b("Freezer",0,5.44,-1.83,4.42,2.13,0.32,white)
	b("Fridge door",0,2.18,-1.83,4.42,4.15,0.32,white)
	b("Freezer handle",-1.58,4.75,-2.1,0.86,0.18,0.23,steel,metal)
	b("Door handle",-1.82,3.08,-2.1,0.19,1.59,0.23,steel,metal)
	b("Drawing paper",0.68,3.18,-2.03,1.68,1.69,0.06,cream,plastic,-7)
	b("House",0.66,2.97,-2.08,0.89,0.7,0.05,blue)
	b("Roof left",0.41,3.46,-2.12,0.74,0.17,0.05,red,plastic,36)
	b("Roof right",0.93,3.46,-2.13,0.74,0.17,0.05,red,plastic,-36)
	disc("Sun",1.19,3.72,-2.12,0.07,0.36,yellow)
	disc("Magnet",0.22,3.92,-2.16,0.11,0.23,green)
	b("Second drawing",-0.43,5.63,-2.03,1.55,1.11,0.06,0xC8EDFF,plastic,9)
	disc("Flower",-0.44,5.63,-2.1,0.08,0.68,pink)
	disc("Flower centre",-0.44,5.63,-2.17,0.07,0.29,yellow)
	disc("Magnet",-0.94,6.03,-2.15,0.11,0.24,red)

	t.Right = group()
	b("Oven",0,1.49,0.1,5,2.98,3.52,white,metal)
	b("Cooktop",0,3.04,0,5.2,0.22,3.68,black,metal)
	b("Oven door",0,1.31,-1.74,4.52,2.08,0.21,dark,metal)
	b("Oven window",0,1.21,-1.87,3.83,1.38,0.1,0x17283B,glass)
	b("Oven handle",0,2.2,-2.02,3.83,0.2,0.29,steel,metal)
	for _,x in {-1.65,-0.55,0.55,1.65} do
		disc("Dial",x,2.68,-1.81,0.27,0.46,grey,metal)
	end
	c("Burner",-1.18,3.2,0,0.12,1.96,grey,metal)
	c("Burner",1.25,3.2,0,0.12,1.63,grey,metal)
	c("Stockpot",-1.18,3.83,0,1.18,1.85,red,metal)
	c("Pot lid",-1.18,4.46,0,0.16,1.98,steel,metal)
	ball("Lid knob",-1.18,4.65,0,0.36,black)
	b("Pot handles",-1.18,4.08,0,2.55,0.21,0.39,black)
	b("Hood chimney",0,6.78,1.03,2.26,1.86,1.52,steel,metal)
	wedge("Extractor canopy",0,5.91,0.05,5.47,1.21,3.59,grey,metal)
	b("Hood lip",0,5.34,0.05,5.56,0.24,3.65,steel,metal)
	b("Hood light",0,5.18,-0.55,3.36,0.09,0.62,cream,neon)

	t.Side = group()
	b("Dining top",1.1,2.63,0.24,5.36,0.34,2.87,oak,wood)
	for _,x in {-1.12,3.32} do
		for _,z in {-0.83,1.29} do
			b("Table leg",x,1.24,z,0.35,2.48,0.35,brown,wood)
		end
	end
	plate(1.33,2.89,-0.04,blue)
	c("Juice cup",2.7,3.19,0.44,0.78,0.59,orange)
	for _,x in {-3.68,-2.28} do
		for _,z in {-0.7,0.89} do
			b("Chair leg",x,1.13,z,0.22,2.26,0.22,white)
		end
	end
	b("High chair seat",-2.98,2.27,0.1,1.85,0.31,1.96,yellow)
	b("High chair back",-2.98,3.13,0.97,1.86,1.91,0.34,0xFFB646)
	for _,x in {-3.78,-2.18} do
		b("Chair arm",x,2.71,0.08,0.23,0.88,1.63,white)
	end
	b("Feeding tray",-2.98,3.1,-0.79,2.16,0.2,1.06,white)
	b("Footrest",-2.98,1.27,-0.87,1.72,0.19,0.64,yellow)
end

-- 03 • Office Break Room
do
	local t = theme("Office Break Room")
	counter(0xA1AEBB,0xD4DEE3)
	b("Water dispenser",2.15,3.94,0,2.13,1.97,2.16,white)
	b("Recess",2.15,3.88,-1.12,1.57,1.21,0.13,dark)
	b("Drip tray",2.15,3.27,-1.29,1.71,0.13,0.68,grey,metal)
	for _,s in {-1,1} do
		b("Tap",2.15+s*0.37,4.23,-1.31,0.31,0.37,0.36,if s==1 then blue else red)
	end
	c("Bottle neck",2.15,5.12,0,0.47,0.93,blue,glass,0.18)
	c("Water jug",2.15,6.02,0,1.62,1.95,0x549EE4,glass,0.23)
	c("Jug rim",2.15,6.73,0,0.16,2.02,0x90D9FF)
	b("Coffee machine",-1.78,4.29,0.24,2.78,2.63,2.25,black,metal)
	b("Brewing recess",-1.78,3.94,-0.93,2.18,1.54,0.14,grey,metal)
	b("Brewer head",-1.78,4.73,-1.19,1.82,0.48,0.66,dark)
	c("Nozzle",-1.78,4.35,-1.26,0.35,0.23,steel,metal)
	b("Display",-1.78,5.19,-0.94,1.23,0.35,0.1,cyan,neon)
	disc("Start button",-2.71,5.18,-0.98,0.14,0.25,green,neon)
	b("Coffee tray",-1.78,3.14,-1.16,2.29,0.21,1.12,steel,metal)
	c("Office mug",-1.78,3.63,-1.25,0.79,0.79,cream)
	b("Mug handle",-1.31,3.64,-1.25,0.3,0.39,0.17,cream)
	c("Bean hopper",-1.78,5.92,0.29,0.66,1.56,brown,glass,0.18)
	c("Hopper lid",-1.78,6.29,0.29,0.14,1.66,black)

	t.Right = group()
	counter(0x77828F,steel)
	for _,x in {-2.5,0,2.5} do
		b("Lower door",x,1.4,-1.61,2.38,2.39,0.18,0x98A4AF,metal)
		b("Lower pull",x,2.22,-1.78,0.88,0.12,0.17,dark,metal)
	end
	b("Wall cabinet",0,5.79,0.71,7.58,2.67,2.22,grey,metal)
	for _,x in {-2.5,0,2.5} do
		b("Upper door",x,5.81,-0.51,2.38,2.51,0.21,0xB5BEC7,metal)
		b("Upper pull",x,4.89,-0.69,0.85,0.14,0.18,dark,metal)
	end
	for i,x in {-2.12,-0.38,1.57} do
		local col = ({blue,white,red})[i]
		c("Mug",x,3.45,-0.5,0.94,0.89,col)
		c("Coffee",x,3.93,-0.5,0.04,0.69,brown)
		b("Handle",x+0.5,3.46,-0.5,0.38,0.51,0.21,col)
	end

	t.Side = group()
	b("Copier base",-1.72,1.72,0.05,4.15,3.44,3.03,0xD7DDE2)
	for _,y in {0.76,1.85} do
		b("Paper drawer",-1.72,y,-1.53,3.77,0.91,0.19,grey)
		b("Drawer grip",-1.72,y+0.18,-1.66,1.42,0.17,0.13,dark)
	end
	b("Output slot",-1.72,2.86,-1.49,3.47,0.58,0.21,black)
	b("Paper",-1.62,2.73,-1.63,2.55,0.1,0.3,white)
	b("Scanner bed",-1.72,3.56,0.02,4.34,0.31,3.19,dark)
	b("Scanner lid",-1.72,3.86,0.1,4.07,0.33,2.91,white)
	b("Control panel",-2.68,4.13,-1.16,1.65,0.27,0.73,grey)
	b("LCD",-2.68,4.29,-1.16,1.09,0.07,0.47,cyan,neon)
	b("Filing cabinet",2.45,2.54,0.16,3.05,5.08,2.83,0x626F7E,metal)
	for _,y in {0.88,2.53,4.18} do
		b("File drawer",2.45,y,-1.34,2.79,1.49,0.2,grey,metal)
		b("File pull",2.45,y+0.15,-1.52,1.12,0.2,0.19,steel,metal)
	end
end

-- 04 • Petrol Station
do
	local t = theme("Petrol Station")
	counter(red,steel)
	b("Slush base",1.95,3.62,0,3.37,1.29,2.62,0xE5E9EC,metal)
	b("Slush tray",1.95,3.17,-1.37,3.29,0.2,0.83,dark)
	for i,x in {1.16,2.75} do
		local col = if i==1 then 0xFA345D else 0x24B8F7
		c("Frozen drink",x,5.19,0,1.94,1.45,col,glass,0.15)
		c("Tank lid",x,6.21,0,0.19,1.53,white)
		b("Dispenser",x,4.38,-1.08,0.57,0.72,0.68,dark)
		b("Tap lever",x,4.68,-1.49,0.26,0.71,0.21,col)
	end
	b("Roller grill",-1.95,3.29,0,3.38,0.62,2.66,dark,metal)
	for i = 0,3 do
		rod("Chrome roller",V(-3.45,3.68,-0.93+i*0.61),V(-0.45,3.68,-0.93+i*0.61),0.35,steel,metal)
	end
	for _,z in {-0.62,0.59} do
		rod("Hot dog",V(-3.17,3.99,z),V(-0.78,3.99,z),0.42,0xBC4B32)
	end
	b("Sneeze guard",-1.95,4.66,1.17,3.43,2.22,0.15,0xA9E6FF,glass,0.63)
	b("Grill canopy",-1.95,5.74,0,3.49,0.23,2.66,red)
	b("Warm light",-1.95,5.57,0,2.87,0.09,0.47,orange,neon)

	t.Right = group()
	b("Chiller",0,3.56,0.12,5.3,7.12,3.56,red,metal)
	b("Cold interior",0,3.33,-1.7,4.74,5.5,0.18,0x25394D)
	b("Lightbox",0,6.64,-1.73,4.79,0.65,0.23,0xC9F6FF,neon)
	for row = 0,2 do
		local y = 0.81+row*1.76
		b("Shelf",0,y,-1.86,4.59,0.13,0.52,steel,metal)
		for i = 0,3 do
			local x = -1.68+i*1.12
			local col = ({red,green,orange,blue})[(i+row)%4+1]
			c("Drink can",x,y+0.72,-1.83,1.25,0.82,col,metal)
		end
	end
	b("Glass door",0,3.37,-2.17,4.79,5.57,0.1,0xBDEEFF,glass,0.76)
	b("Centre trim",0,3.36,-2.25,0.13,5.61,0.09,steel,metal)
	b("Bottom grille",0,0.34,-1.77,4.65,0.37,0.26,dark,metal)

	t.Side = group()
	b("Pump foot",1.66,0.23,0.06,3.36,0.46,2.52,dark,metal)
	b("Pump body",1.66,2.17,0.06,2.83,3.52,2.22,red,metal)
	b("Pump head",1.66,4.69,0.05,3.37,2.27,2.46,white,metal)
	b("Pump crown",1.66,5.92,0.05,3.47,0.27,2.51,red)
	b("Meter",1.66,4.96,-1.24,2.52,0.95,0.14,black)
	b("Digital display",1.66,5.01,-1.34,2.07,0.49,0.07,0x91FFCB,neon)
	for _,x in {1.03,1.66,2.29} do
		disc("Grade button",x,4.13,-1.27,0.18,0.37,if x==1.66 then green else yellow)
	end
	rod("Hose",V(0.12,4.86,0),V(-0.68,4.21,0),0.2,black)
	rod("Hose",V(-0.68,4.24,0),V(-0.72,1.12,0),0.2,black)
	rod("Hose loop",V(-0.72,1.15,0),V(0.24,0.73,-0.4),0.2,black)
	rod("Hose return",V(0.24,0.73,-0.4),V(0.47,3.12,-1.05),0.2,black)
	b("Fuel nozzle",0.48,3.35,-1.16,0.42,1.03,0.4,green,plastic,-18)
	for i = 0,2 do
		c("Tyre",-2.66,0.46+i*0.92,0,0.91,2.92,0x262932,M.Rubber)
	end
	c("Wheel opening",-2.66,2.77,0,0.06,1.48,black)
end

-- 05 • Restaurant
do
	local t = theme("Restaurant")
	counter(steel,grey)
	b("Oven face",0,1.39,-1.64,7.15,2.33,0.2,dark,metal)
	b("Range window",0,1.19,-1.78,6.41,1.33,0.13,black,glass)
	b("Range handle",0,2.11,-1.91,6.32,0.19,0.26,steel,metal)
	for _,x in {-2.65,-0.89,0.89,2.65} do
		disc("Gas control",x,2.55,-1.83,0.21,0.38,red)
	end
	for _,x in {-1.83,1.83} do
		c("Cast iron burner",x,3.1,0,0.26,2.52,black,metal)
		c("Blue flame",x,3.35,0,0.35,2.11,cyan,neon)
		for _,s in {-1,1} do
			wedge("Flame",x+s*0.66,3.68,-0.67,0.52,1.14,0.63,orange,neon,s*22)
		end
		c("Frying pan",x,3.82,0.04,0.47,2.43,dark,metal)
		c("Sizzling food",x,4.07,0.04,0.09,1.84,0xD88942)
	end
	rod("Pan handle",V(-2.67,3.92,0),V(-4.23,4.19,-0.51),0.29,black)
	rod("Pan handle",V(2.67,3.92,0),V(4.23,4.19,-0.51),0.29,black)

	t.Right = group()
	counter(0x66737F,steel)
	for _,x in {-3.56,3.56} do
		b("Pass upright",x,4.53,1.17,0.26,3.33,0.31,steel,metal)
	end
	b("Overhead shelf",0,6.11,0,7.94,0.25,2.9,steel,metal)
	for _,x in {-2.36,0,2.36} do
		c("Lamp stem",x,5.69,-0.32,0.7,0.19,dark,metal)
		c("Heat shade",x,5.23,-0.32,0.44,1.46,0xC35E36,metal)
		c("Heat lamp",x,4.98,-0.32,0.12,1.26,0xFFAB47,neon)
		plate(x,3.08,-0.32,white)
		ball("Plated meal",x,3.43,-0.32,0.65,if x==0 then green else 0xB85D39)
	end

	t.Side = group()
	b("Rack back",0,2.98,0.95,6.47,5.96,0.39,brown,wood)
	for _,x in {-3.13,3.13} do
		b("Rack side",x,2.98,0,0.31,5.96,2.58,oak,wood)
	end
	for _,y in {0.19,2.05,3.91,5.77} do
		b("Wine shelf",0,y,0,6.38,0.31,2.65,oak,wood)
	end
	for row = 0,2 do
		for i = 0,2 do
			local x,y = (i-1)*1.87,1.08+row*1.86
			disc("Wine bottle",x,y,-0.07,2.23,1.39,if (row+i)%2==0 then 0x294D3A else 0x652B42,glass)
		end
	end
	b("Diagonal brace",0,2.98,-1.42,0.24,8.13,0.21,oak,wood,46)
	b("Diagonal brace",0,2.98,-1.59,0.24,8.13,0.17,oak,wood,-46)
end

-- 06 • Industrial
do
	local t = theme("Industrial")
	c("Boiler foot",-0.47,0.29,0,0.58,3.91,dark,metal)
	c("Pressure vessel",-0.47,3.19,0,5.46,3.65,grey,metal)
	ball("Domed cap",-0.47,5.46,0,3.62,steel,metal)
	for _,y in {0.79,3.14,5.67} do
		c("Steel band",-0.47,y,0,0.23,3.84,0x526172,metal)
	end
	disc("Gauge casing",-0.47,4.37,-1.86,0.32,1.51,dark,metal)
	disc("Pressure dial",-0.47,4.37,-2.055,0.12,1.23,cream)
	b("Needle",-0.29,4.54,-2.15,0.69,0.1,0.09,red,plastic,43)
	disc("Needle pivot",-0.47,4.37,-2.21,0.09,0.19,black)
	rod("Steam pipe",V(1.1,5.11,0),V(3.14,5.11,0),0.59,orange,metal)
	rod("Steam pipe",V(3.14,5.11,0),V(3.14,0.26,0),0.59,orange,metal)
	ball("Pipe elbow",3.14,5.11,0,0.72,orange,metal)
	c("Flange",3.14,0.18,0,0.36,1.12,dark,metal)
	c("Pipe collar",3.14,3.7,0,0.25,0.91,steel,metal)
	disc("Valve",3.14,2.56,-0.44,0.28,1.26,red,metal)
	disc("Valve hub",3.14,2.56,-0.65,0.19,0.41,steel,metal)
	rod("Drain line",V(-2.1,1.54,0),V(-3.55,1.54,0),0.48,steel,metal)
	rod("Drain line",V(-3.55,1.54,0),V(-3.55,0.04,0),0.48,steel,metal)
	ball("Drain elbow",-3.55,1.54,0,0.55,steel,metal)

	t.Right = group()
	for _,x in {-3.24,3.24} do
		b("Support foot",x,0.17,0,1.2,0.34,3.72,dark,metal)
		b("Conveyor leg",x,1.32,0,0.59,2.48,2.71,grey,metal)
	end
	b("Conveyor chassis",0,2.53,0,8.42,0.78,3.49,steel,metal)
	b("Rubber belt",0,2.98,0,8.16,0.24,3.18,black,M.Rubber)
	for _,x in {-3.65,3.65} do
		disc("Drive roller",x,2.53,-1.8,0.26,0.91,dark,metal)
		disc("Axle",x,2.53,-1.98,0.16,0.38,steel,metal)
	end
	for _,x in {-2.66,0,2.66} do
		b("Tray",x,3.21,0,2.27,0.2,2.53,grey,metal)
		b("Tray inset",x,3.32,0,1.96,0.07,2.17,0x4B5867,metal)
		b("Meal pack",x,3.56,0,1.49,0.46,1.42,0xD29D5E)
	end
	b("Emergency stop",0,2.55,-1.88,0.95,0.55,0.25,yellow)
	disc("Stop button",0,2.55,-2.08,0.24,0.43,red)

	t.Side = group()
	for _,y in {1.38,4.14} do
		b("Shipping crate",1.49,y,0,3.59,2.76,2.96,oak,wood)
		for _,s in {-1,1} do
			b("Crate rail",1.49+s*1.53,y,-1.53,0.28,2.67,0.19,brown,wood)
		end
		b("Diagonal plank",1.49,y,-1.65,3.83,0.34,0.16,brown,wood,34)
	end
	barrel(-2.26,0.12,0x617689)
	b("Warning band",-2.26,1.43,-0.99,2.22,0.76,0.15,yellow,metal)
	for i = -1,1 do
		b("Hazard stripe",-2.26+i*0.67,1.43,-1.1,0.27,0.83,0.08,black,plastic,-27)
	end
	c("Loose drum lid",-2.26,2.79,0.12,0.13,1.98,steel,metal)
end

-- 07 • Laboratory
do
	local t = theme("Laboratory")
	counter(0xD7E3EB,0x324D61)
	b("Cabinet split",0,1.38,-1.6,0.1,2.47,0.12,grey,metal)
	for _,x in {-1.78,1.78} do
		b("Drawer grip",x,2.21,-1.67,1.36,0.16,0.2,steel,metal)
	end
	for i,x in {-2.48,-0.24,2.1} do
		local col = ({lime,cyan,pink})[i]
		local y = if i==2 then 4.02 else 3.88
		ball("Flask",x,y,0,1.79,0xB7EAFF,glass,0.58)
		ball("Glowing solution",x,y-0.13,0,1.48,col,neon)
		c("Glass neck",x,y+1.02,0,1.22,0.68,0xCBEFFF,glass,0.43)
		c("Liquid neck",x,y+0.68,0,0.67,0.47,col,neon)
		c("Flask lip",x,y+1.66,0,0.17,0.91,white,glass,0.23)
	end
	ball("Bubble",-2.33,5.98,0,0.27,lime,neon)
	ball("Bubble",1.98,6.17,0,0.34,pink,neon)

	t.Right = group()
	b("Console base",0,1.28,0.19,7.35,2.56,3.39,white,metal)
	b("Console trim",0,2.6,0.1,7.69,0.28,3.68,blue,metal)
	wedge("Key deck",0,3.04,-0.52,7.41,0.82,2.31,dark,metal)
	for _,x in {-1.88,1.88} do
		b("Monitor post",x,3.91,1.01,0.42,2.71,0.48,steel,metal)
		b("Monitor",x,5.17,0.46,3.51,2.6,0.53,black,metal)
		b("Screen",x,5.17,0.159,3.15,2.21,0.1,0x12374B,glass)
		b("Status bar",x,5.95,0.081,2.6,0.13,0.06,cyan,neon)
		for i = 0,2 do
			b("Readout",x-0.86+i*0.83,4.89,0.065,0.43,0.5+i*0.34,0.055,
				if x<0 then cyan else lime,neon)
		end
		b("Keyboard",x,3.17,-1.02,2.45,0.15,0.87,grey,metal)
	end
	disc("Power switch",0,1.54,-1.61,0.21,0.53,green,neon)
	b("Vent",0,0.78,-1.56,4.71,0.43,0.15,dark,metal)

	t.Side = group()
	c("Specimen base",0,0.38,0,0.76,3.39,dark,metal)
	c("Lower collar",0,0.91,0,0.37,3.15,steel,metal)
	c("Containment light",0,1.14,0,0.15,2.87,cyan,neon)
	c("Specimen tube",0,3.61,0,4.95,2.84,0x77DEFF,glass,0.68)
	c("Suspension fluid",0,3.49,0,4.46,2.57,0x37BCD2,glass,0.77)
	c("Upper collar",0,6.14,0,0.42,3.17,steel,metal)
	c("Cap",0,6.53,0,0.41,3.35,dark,metal)
	c("Top light",0,6.79,0,0.15,2.4,cyan,neon)
	b("Floating nugget",0,3.52,0,1.38,0.97,0.89,0xE7A03B,plastic,21,14)
	ball("Crunchy edge",-0.48,3.42,0,0.91,0xD98C2E)
	ball("Crunchy edge",0.47,3.7,0,0.91,0xFFBA51)
	for i = 0,3 do
		ball("Air bubble",if i%2==0 then -0.83 else 0.83,1.83+i*1.07,-0.49,0.19+i*0.035,cyan,neon)
	end
	b("Panel",0,0.53,-1.65,1.68,0.51,0.18,grey,metal)
	b("Panel light",0,0.54,-1.76,1.21,0.19,0.06,lime,neon)
end

-- 08 • Nuclear
do
	local t = theme("Nuclear")
	c("Reactor foundation",0,0.36,0,0.72,4.36,dark,metal)
	c("Shielding",0,1.02,0,0.7,3.98,grey,metal)
	c("Lower plasma seal",0,1.44,0,0.22,3.67,lime,neon)
	c("Reactor core",0,3.78,0,4.55,2.83,0x65FF26,neon)
	c("Containment shell",0,3.78,0,4.62,3.31,0x91FF92,glass,0.63)
	for _,x in {-1.62,1.62} do
		b("Shield pillar",x,3.8,-0.23,0.47,4.83,0.81,steel,metal)
		b("Warning strip",x,3.8,-0.67,0.19,4.21,0.1,yellow,neon)
	end
	for _,y in {2.05,3.83,5.59} do
		c("Containment band",0,y,0,0.19,3.58,dark,metal)
	end
	c("Upper plasma seal",0,6.15,0,0.23,3.73,lime,neon)
	c("Shield cap",0,6.61,0,0.76,4.03,grey,metal)
	c("Reactor crown",0,7.16,0,0.38,3.23,dark,metal)
	for _,s in {-1,1} do
		rod("Coolant pipe",V(s*1.66,6.58,0.21),V(s*3.31,6.58,0.21),0.62,green,metal)
		rod("Coolant pipe",V(s*3.31,6.58,0.21),V(s*3.31,0.07,0.21),0.62,green,metal)
		ball("Elbow",s*3.31,6.58,0.21,0.77,green,metal)
	end

	t.Right = group()
	b("Control desk",0,1.36,0.17,7.76,2.72,3.45,0x495769,metal)
	b("Yellow trim",0,2.81,0,7.98,0.23,3.75,yellow,metal)
	b("Control surface",0,3,0,7.73,0.22,3.52,dark,metal)
	b("Instrument bank",0,4.24,1.03,7.51,2.61,1.23,grey,metal)
	for _,x in {-2.39,0,2.39} do
		disc("Meter bezel",x,4.49,0.32,0.25,1.64,black,metal)
		disc("Meter face",x,4.49,0.15,0.13,1.35,cream)
		b("Needle",x+0.13,4.66,0.05,0.11,0.77,0.07,red,plastic,-36)
		b("Lever slot",x,3.15,-0.85,0.61,0.1,1.31,black)
		rod("Lever",V(x,3.19,-0.69),V(x+0.28,4.08,-1.29),0.17,steel,metal)
		ball("Lever grip",x+0.28,4.08,-1.29,0.52,if x==0 then red else green)
	end

	t.Side = group()
	c("Radioactive spill",0,0.065,0,0.13,3.49,lime,neon)
	barrel(-1.62,0.02,yellow)
	barrel(1.62,0.02,0xF0B925)
	for _,x in {-1.62,1.62} do
		disc("Warning badge",x,1.76,-1.04,0.09,0.81,black)
		disc("Warning core",x,1.76,-1.115,0.08,0.29,yellow)
	end
	c("Open lid",-1.62,2.77,0.02,0.13,1.99,dark,metal)
	c("Glowing sludge",-1.62,2.85,0.02,0.09,1.74,lime,neon)
	b("Overflow",-1.49,2.05,-1.12,0.53,1.65,0.19,lime,neon)
	ball("Drip",-1.49,1.19,-1.12,0.48,lime,neon)
	c("Leaking pool",-1.49,0.12,-0.77,0.16,1.86,lime,neon)
end

-- 09 • Plasma
do
	local t = theme("Plasma")
	c("Tower base",0,0.34,0,0.68,4.23,0x292044,metal)
	c("Base circuit",0,0.77,0,0.22,3.91,pink,neon)
	c("Insulator",0,1.13,0,0.55,3.26,purple,metal)
	c("Plasma column",0,3.92,0,5.32,1.19,0xFF8EEA,neon)
	for i = 0,5 do
		local y = 1.71+i*0.81
		c("Coil winding",0,y,0,0.39,3.14-i*0.11,0x6B42B9,metal)
		c("Ionised rim",0,y+0.23,0,0.13,3.22-i*0.11,pink,neon)
	end
	c("Terminal",0,6.46,0,0.42,2.23,dark,metal)
	ball("Plasma globe",0,7.03,0,1.36,pink,neon)
	for _,s in {-1,1} do
		rod("Arc fork",V(s*1.57,0.71,0),V(s*2.83,3.93,0),0.32,purple,metal)
		ball("Arc tip",s*2.83,3.93,0,0.67,cyan,neon)
	end

	t.Right = group()
	c("Crystal bed",0,0.29,0,0.58,4.27,0x29223F,metal)
	c("Energy seam",0,0.65,0,0.18,3.93,purple,neon)
	b("Rock shelf",0,0.69,0,7.02,0.81,2.96,0x40345C,M.Slate)
	local function crystal(x: number, y: number, z: number, w: number, h: number, tilt: number, col: number)
		local cf = F(x,y,z)*A(0,0,rad(tilt))
		put("Crystal prism","Block",V(w,h,w),cf,col,glass,0.17)
		put("Crystal heart","Block",V(w*0.48,h*0.93,w*0.48),cf,if col==pink then 0xFF8AE4 else cyan,neon)
		local tip = cf*F(0,h/2+w*0.49,0)
		put("Crystal point","Wedge",V(w,w,w*0.5),tip*F(0,0,-w*0.25),col,neon)
		put("Crystal facet","Wedge",V(w,w,w*0.5),tip*F(0,0,w*0.25)*A(0,math.pi,0),col,glass,0.12)
	end
	crystal(0,3.56,0.46,1.55,5.26,-4,purple)
	crystal(-1.67,2.89,0.05,1.23,4.11,23,pink)
	crystal(1.78,2.68,0.15,1.37,3.76,-26,0x586AFF)
	crystal(-0.53,1.95,-1.02,1.06,2.16,12,0xAB52FF)
	ball("Energy mote",2.76,5.28,0,0.39,pink,neon)
	ball("Energy mote",-2.99,5.51,0,0.27,cyan,neon)

	t.Side = group()
	c("Pedestal foot",0,0.25,0,0.5,3.46,0x27223D,metal)
	c("Foot ring",0,0.59,0,0.21,3.17,purple,neon)
	c("Pedestal",0,1.49,0,1.69,2.06,0x504078,metal)
	c("Floating platform",0,2.41,0,0.32,3.21,dark,metal)
	c("Emitter",0,2.64,0,0.17,2.87,pink,neon)
	c("Light beam",0,3.56,0,1.79,0.72,0xBC75FF,neon,0.43)
	ball("Energy orb",0,4.83,0,2.77,0x9444FF,neon)
	ball("Outer aura",0,4.83,0,3.21,0xCA80FF,glass,0.68)
	for i = 0,7 do
		local a = i*math.pi/4
		local q = (i+1)*math.pi/4
		rod("Orbit",V(2.12*math.cos(a),4.83+0.69*math.cos(a),1.32*math.sin(a)),
			V(2.12*math.cos(q),4.83+0.69*math.cos(q),1.32*math.sin(q)),0.11,pink,neon)
	end
	ball("Satellite",2.12,5.52,0,0.47,cyan,neon)
	ball("Satellite",-2.12,4.14,0,0.38,pink,neon)
end

-- 10 • Black Hole
do
	local t = theme("Black Hole")
	b("Obsidian footing",0,0.33,0,5.3,0.66,3.88,0x292633,M.Slate)
	b("Molten seam",0,0.74,0,4.79,0.18,3.49,orange,neon)
	b("Monolith",0,4.05,0,4.36,6.53,2.98,0x0C0B13,M.Slate)
	b("Crown",0,7.42,0,4.51,0.29,3.12,0x211D2D,M.Slate)
	local function crack(x1: number,y1: number,x2: number,y2: number,w: number)
		local dx,dy = x2-x1,y2-y1
		b("Molten fracture",(x1+x2)/2,(y1+y2)/2,-1.55,
			math.sqrt(dx*dx+dy*dy)+0.08,w,0.1,orange,neon,math.deg(math.atan2(dy,dx)))
	end
	crack(-0.63,7.29,0.14,6.09,0.18)
	crack(0.14,6.09,-0.54,5.27,0.19)
	crack(-0.54,5.27,0.47,4.17,0.2)
	crack(0.47,4.17,-0.15,3.27,0.25)
	crack(-0.15,3.27,0.67,2.39,0.17)
	crack(0.67,2.39,0.12,0.87,0.21)
	crack(-0.54,5.27,-1.46,5.08,0.12)
	crack(-1.46,5.08,-2.13,4.33,0.11)
	crack(0.47,4.17,1.31,4.44,0.14)
	crack(1.31,4.44,2.12,3.92,0.1)
	crack(-0.15,3.27,-1.2,2.95,0.13)
	crack(-1.2,2.95,-1.77,1.97,0.09)
	ball("Ember",-2.95,3.14,-0.38,0.34,orange,neon)
	ball("Ember",2.81,5.75,0.07,0.25,yellow,neon)
	ball("Ember",-2.55,6.53,0.16,0.18,orange,neon)

	t.Right = group()
	local function rock(x: number,y: number,z: number,s: number,r: number)
		local cf = F(x,y,z)*A(rad(12),rad(18),rad(r))
		put("Asteroid","Block",V(s,s*0.82,s*0.88),cf,0x443E50,M.Slate)
		put("Broken facet","Wedge",V(s*0.93,s*0.48,s*0.83),
			cf*F(0,s*0.56,0),0x66596E,M.Slate)
		put("Hot mineral","Block",V(s*0.54,s*0.12,s*0.09),
			cf*F(0,s*0.07,-s*0.46)*A(0,0,rad(-23)),orange,neon)
	end
	rock(-2.56,1.5,0.15,2.18,-19)
	rock(2.49,1.17,0.18,1.79,22)
	rock(-2.9,5.63,0.31,1.45,28)
	rock(2.93,5.97,0.25,1.37,-33)
	rock(0.04,6.79,0,0.83,15)
	local cf = F(0.04,3.83,0)*A(rad(-8),rad(-13),rad(24))
	put("Drifting fridge","Block",V(2.59,3.33,2.32),cf,0xD6DFE7,metal)
	put("Seal","Block",V(2.48,3.19,0.14),cf*F(0,0,-1.19),black,plastic)
	put("Freezer door","Block",V(2.42,0.91,0.22),cf*F(0,1.08,-1.33),white,metal)
	put("Fridge door","Block",V(2.42,2.11,0.22),cf*F(0,-0.52,-1.33),white,metal)
	put("Handle","Block",V(0.16,1.03,0.19),cf*F(-0.91,-0.17,-1.51),grey,metal)
	put("Magnet","Block",V(0.48,0.42,0.09),cf*F(0.51,0.11,-1.49)*A(0,0,rad(-17)),red,plastic)
	ball("Drifting spark",1.92,4.67,-0.72,0.27,orange,neon)

	t.Side = group()
	c("Gravity stand",0,0.26,0,0.52,3.45,0x272433,metal)
	c("Power ring",0,0.61,0,0.22,3.19,orange,neon)
	c("Pillar",0,1.42,0,1.5,1.17,dark,metal)
	c("Emitter dish",0,2.19,0,0.24,2.53,0x554156,metal)
	c("Emitter light",0,2.36,0,0.13,2.16,orange,neon)
	disc("Photon sphere",0,4.53,0,0.57,4.29,0xFF6A16,neon)
	disc("Event horizon",0,4.53,-0.36,0.33,3.88,0x030205,plastic)
	disc("Absolute darkness",0,4.53,-0.56,0.13,3.55,0x000000,plastic)
	for i = 0,7 do
		local a,q = i*math.pi/4,(i+1)*math.pi/4
		local function orbit(v: number): Vector3
			return V(3.65*math.cos(v),4.53+0.79*math.cos(v)+0.43*math.sin(v),1.34*math.sin(v))
		end
		rod("Accretion disc",orbit(a),orbit(q),0.29,if i%3==0 then 0xFFCA56 else orange,neon)
	end
	ball("Infalling matter",-3.65,3.74,0,0.42,yellow,neon)
	ball("Infalling matter",3.65,5.32,0,0.35,orange,neon)
end

return themes
