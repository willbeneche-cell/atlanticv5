local JumpCircles
local Color
local Size
local connection

local function spawnCircle(position)
	local color3 = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
	local part = Instance.new('Part')
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Transparency = 1
	part.Size = Vector3.new(1, 0.05, 1)
	part.CFrame = CFrame.new(position)
	part:SetAttribute('AtlanticEffect', true)
	local surface = Instance.new('SurfaceGui')
	surface.Face = Enum.NormalId.Top
	surface.LightInfluence = 0
	surface.PixelsPerStud = 50
	surface.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	surface.Parent = part
	local ring = Instance.new('Frame')
	ring.AnchorPoint = Vector2.new(0.5, 0.5)
	ring.BackgroundTransparency = 1
	ring.Position = UDim2.fromScale(0.5, 0.5)
	ring.Size = UDim2.new(1, -16, 1, -16)
	ring.Parent = surface
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = ring
	local stroke = Instance.new('UIStroke')
	stroke.Color = color3
	stroke.Thickness = 7
	stroke.Parent = ring
	part.Parent = gameCamera

	local info = TweenInfo.new(0.6, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	tweenService:Create(part, info, {Size = Vector3.new(Size.Value, 0.05, Size.Value)}):Play()
	tweenService:Create(stroke, info, {Transparency = 1}):Play()
	task.delay(0.65, part.Destroy, part)
end

local function attach(entity)
	if connection then
		connection:Disconnect()
	end

	local humanoid, root = entity.Humanoid, entity.RootPart
	connection = humanoid.StateChanged:Connect(function(_, state)
		if state == Enum.HumanoidStateType.Jumping or state == Enum.HumanoidStateType.Landed then
			spawnCircle(root.Position - Vector3.new(0, humanoid.HipHeight + root.Size.Y / 2, 0))
		end
	end)
end

JumpCircles = vape.Categories.Render:CreateModule({
	Name = 'JumpCircles',
	Function = function(callback)
		if callback then
			JumpCircles:Clean(entitylib.Events.LocalAdded:Connect(attach))
			JumpCircles:Clean(function()
				if connection then
					connection:Disconnect()
					connection = nil
				end
			end)
			if entitylib.isAlive then
				attach(entitylib.character)
			end
		end
	end,
	Tooltip = 'Rings under your feet when you jump and land'
})
Color = JumpCircles:CreateColorSlider({
	Name = 'Color'
})
Size = JumpCircles:CreateSlider({
	Name = 'Size',
	Min = 4,
	Max = 20,
	Default = 9
})
