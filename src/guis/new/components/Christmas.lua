-- Christmas mode: falling snow, Santa's sleigh, snow on the windows and lights on the dock.
local component = {
	Type = 'Christmas'
}

local white = Color3.new(1, 1, 1)
local snowColor = Color3.fromRGB(232, 242, 255)
local lightColors = {
	Color3.fromRGB(255, 59, 59),
	Color3.fromRGB(255, 210, 59),
	Color3.fromRGB(47, 208, 122),
	Color3.fromRGB(59, 167, 255)
}
local random = Random.new()

local layer
local sleigh
local team = {}
local flakes = {}
local lights = {}
local decorations = {}
local connection
local flightStart = 0

local function circle(parent, size, color3)
	local dot = Instance.new('Frame')
	dot.AnchorPoint = Vector2.new(0.5, 0.5)
	dot.BackgroundColor3 = color3
	dot.BorderSizePixel = 0
	dot.Size = UDim2.fromOffset(size, size)
	dot.Parent = parent
	addCorner(dot, UDim.new(1, 0))

	return dot
end

local function addSprite(name, x, y, size, phase)
	local image = Instance.new('ImageLabel')
	image.BackgroundTransparency = 1
	image.Image = getvapeasset('atlanticv5/assets/new/'..name..'.png')
	image.Position = UDim2.fromOffset(x, y)
	image.Size = size
	image.ZIndex = 11
	image.Parent = sleigh
	table.insert(team, {
		Object = image,
		X = x,
		Y = y,
		Phase = phase
	})
end

local function build()
	layer = Instance.new('Frame')
	layer.BackgroundTransparency = 1
	layer.Name = 'Christmas'
	layer.Size = UDim2.fromScale(1, 1)
	layer.ZIndex = 10
	layer.Parent = clickgui

	for index = 1, 90 do
		local dot = circle(layer, random:NextInteger(3, 7), white)
		dot.BackgroundTransparency = random:NextNumber(0.1, 0.5)
		dot.ZIndex = 10
		local flake = {
			Object = dot,
			X = random:NextNumber(),
			Y = random:NextNumber(),
			Speed = random:NextNumber(0.03, 0.09),
			Phase = random:NextNumber(0, 6)
		}
		dot.Position = UDim2.fromScale(flake.X, flake.Y)
		flakes[index] = flake
	end

	sleigh = Instance.new('Frame')
	sleigh.BackgroundTransparency = 1
	sleigh.Position = UDim2.fromOffset(-520, 62)
	sleigh.Size = UDim2.fromOffset(480, 100)
	sleigh.ZIndex = 11
	sleigh.Parent = layer

	local reins = Instance.new('Frame')
	reins.BackgroundColor3 = Color3.fromRGB(230, 205, 130)
	reins.BorderSizePixel = 0
	reins.Position = UDim2.fromOffset(110, 52)
	reins.Size = UDim2.fromOffset(320, 2)
	reins.ZIndex = 10
	reins.Parent = sleigh

	addSprite('santa', 0, 0, UDim2.fromOffset(130, 98), 0)
	addSprite('reindeer', 180, 14, UDim2.fromOffset(78, 78), 1.4)
	addSprite('reindeer', 275, 12, UDim2.fromOffset(78, 78), 2.8)
	addSprite('reindeer_lead', 370, 10, UDim2.fromOffset(78, 78), 4.2)
end

-- snow resting on the top edge of a window
local function addCap(window)
	local cap = Instance.new('Frame')
	cap.BackgroundColor3 = snowColor
	cap.BorderSizePixel = 0
	cap.Name = 'SnowCap'
	cap.Position = UDim2.new(0, 10, 0, -4)
	cap.Size = UDim2.new(1, -20, 0, 8)
	cap.Parent = window
	addCorner(cap, UDim.new(1, 0))

	for index, size in {12, 9, 15, 10, 13, 8, 11} do
		local bump = circle(cap, size, snowColor)
		bump.Position = UDim2.new((index - 0.5) / 7, 0, 0, index % 2 == 0 and 4 or 2)
	end

	table.insert(decorations, cap)
end

local function addGarland(dock)
	local garland = Instance.new('Frame')
	garland.BackgroundTransparency = 1
	garland.Name = 'Garland'
	garland.Position = UDim2.fromOffset(14, 0)
	garland.Size = UDim2.new(1, -28, 0, 8)
	garland.Parent = dock

	for index = 1, 16 do
		local bulb = circle(garland, 7, lightColors[(index - 1) % 4 + 1])
		bulb.Position = UDim2.new((index - 0.5) / 16, 0, 0, 4)
		lights[index] = bulb
	end

	table.insert(decorations, garland)
end

local function animate(delta)
	if not clickgui.Visible or not motion:IsEnabled() then
		sleigh.Visible = false
		return
	end

	if vape.ThreadFix then
		setthreadidentity(8)
	end

	local now = os.clock()
	for _, flake in flakes do
		flake.Y = (flake.Y + flake.Speed * delta) % 1
		flake.Object.Position = UDim2.new(flake.X, math.sin(now + flake.Phase) * 12, flake.Y, 0)
	end

	for index, bulb in lights do
		bulb.BackgroundTransparency = (math.floor(now * 2) + index) % 3 == 0 and 0.65 or 0
	end

	-- one 14 second flight every 30 seconds
	local elapsed = (now - flightStart) % 30
	sleigh.Visible = elapsed < 14
	if sleigh.Visible then
		local width = layer.AbsoluteSize.X / scale.Scale
		sleigh.Position = UDim2.fromOffset(-500 + (width + 520) * (elapsed / 14), 62 + math.sin(now * 1.5) * 8)

		for _, sprite in team do
			sprite.Object.Position = UDim2.fromOffset(sprite.X, sprite.Y + math.sin(now * 6 + sprite.Phase) * 4)
		end
	end
end

local function disconnect()
	if connection then
		connection:Disconnect()
		connection = nil
	end
end

function component:Set(enabled)
	vape.Xmas = enabled
	disconnect()

	for _, decoration in decorations do
		decoration:Destroy()
	end
	table.clear(decorations)
	table.clear(lights)

	if enabled then
		if not layer then
			build()
		end

		-- building downloads the images, the toggle may have been switched off meanwhile
		if not vape.Xmas then
			layer.Visible = false
			return
		end

		layer.Visible = true
		flightStart = os.clock()

		for _, category in vape.Categories do
			if category.Type == 'Category' or category.Type == 'CategoryList' then
				addCap(category.Object)
			end
		end
		addGarland(vape.Dock.Object)

		connection = runService.RenderStepped:Connect(animate)
	elseif layer then
		layer.Visible = false
	end

	-- headers and enabled modules pick their colours from vape.Xmas
	vape:UpdateGUI()
end

vape:Clean(disconnect)

return component
