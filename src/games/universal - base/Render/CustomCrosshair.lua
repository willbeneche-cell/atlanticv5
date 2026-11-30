local Crosshair
local Shape
local Color
local Size
local Thickness
local Gap
local Spin
local holder

local function addPiece(position, size)
	local piece = Instance.new('Frame')
	piece.AnchorPoint = Vector2.new(0.5, 0.5)
	piece.BackgroundColor3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
	piece.BackgroundTransparency = 1 - Color.Opacity
	piece.BorderSizePixel = 0
	piece.Position = position
	piece.Size = size
	piece.Parent = holder

	return piece
end

local function round(obj)
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = obj
end

local function outline(obj, color3, thickness)
	local stroke = Instance.new('UIStroke')
	stroke.Color = color3
	stroke.Thickness = thickness
	stroke.Transparency = 1 - Color.Opacity
	stroke.Parent = obj
end

local function build()
	if not holder then return end
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	holder:ClearAllChildren()
	local size, thickness, gap = Size.Value, Thickness.Value, Gap.Value
	local center = UDim2.fromScale(0.5, 0.5)

	if Shape.Value == 'Cross' or Shape.Value == 'Cross and dot' then
		for _, direction in {Vector2.xAxis, -Vector2.xAxis, Vector2.yAxis, -Vector2.yAxis} do
			local offset = direction * (gap + size / 2)
			local bar = addPiece(UDim2.new(0.5, offset.X, 0.5, offset.Y), direction.X ~= 0 and UDim2.fromOffset(size, thickness) or UDim2.fromOffset(thickness, size))
			outline(bar, Color3.new(), 1)
		end
	end

	if Shape.Value == 'Dot' or Shape.Value == 'Cross and dot' then
		local dot = addPiece(center, UDim2.fromOffset(thickness + 2, thickness + 2))
		round(dot)
		outline(dot, Color3.new(), 1)
	end

	if Shape.Value == 'Circle' then
		local ring = addPiece(center, UDim2.fromOffset((gap + size) * 2, (gap + size) * 2))
		ring.BackgroundTransparency = 1
		round(ring)
		outline(ring, Color3.fromHSV(Color.Hue, Color.Sat, Color.Value), thickness)
	end
end

Crosshair = vape.Categories.Render:CreateModule({
	Name = 'CustomCrosshair',
	Function = function(callback)
		if callback then
			if vape.ThreadFix then
				setthreadidentity(8)
			end

			holder = Instance.new('Frame')
			holder.AnchorPoint = Vector2.new(0.5, 0.5)
			holder.BackgroundTransparency = 1
			holder.Position = UDim2.fromScale(0.5, 0.5)
			holder.Size = UDim2.fromOffset(120, 120)
			holder.Parent = vape.gui
			Crosshair:Clean(holder)
			build()

			Crosshair:Clean(runService.RenderStepped:Connect(function(delta)
				if Spin.Value > 0 and holder then
					holder.Rotation = (holder.Rotation + Spin.Value * delta) % 360
				elseif holder then
					holder.Rotation = 0
				end
			end))
		else
			holder = nil
		end
	end,
	Tooltip = 'Your own crosshair in the middle of the screen'
})
Shape = Crosshair:CreateDropdown({
	Name = 'Shape',
	List = {'Cross', 'Cross and dot', 'Dot', 'Circle'},
	Function = build
})
Color = Crosshair:CreateColorSlider({
	Name = 'Color',
	Function = build
})
Size = Crosshair:CreateSlider({
	Name = 'Size',
	Min = 3,
	Max = 30,
	Default = 9,
	Function = build
})
Thickness = Crosshair:CreateSlider({
	Name = 'Thickness',
	Min = 1,
	Max = 6,
	Default = 2,
	Function = build
})
Gap = Crosshair:CreateSlider({
	Name = 'Gap',
	Min = 0,
	Max = 20,
	Default = 4,
	Function = build
})
Spin = Crosshair:CreateSlider({
	Name = 'Spin',
	Min = 0,
	Max = 360,
	Default = 0
})
