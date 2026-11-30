local TrailModule
local Color
local Length
local trail
local parts = {}

local function update()
	if not trail then return end
	trail.Color = ColorSequence.new(Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
	trail.Transparency = NumberSequence.new(1 - Color.Opacity, 1)
	trail.Lifetime = Length.Value
end

local function detach()
	for _, obj in parts do
		obj:Destroy()
	end
	table.clear(parts)
	trail = nil
end

local function attach(entity)
	detach()
	local top = Instance.new('Attachment')
	top.Position = Vector3.new(0, 1, 0)
	top.Parent = entity.RootPart
	local bottom = Instance.new('Attachment')
	bottom.Position = Vector3.new(0, -1.5, 0)
	bottom.Parent = entity.RootPart
	trail = Instance.new('Trail')
	trail.Attachment0 = top
	trail.Attachment1 = bottom
	trail.FaceCamera = true
	trail.LightEmission = 1
	update()
	trail.Parent = entity.RootPart
	parts = {top, bottom, trail}
end

TrailModule = vape.Categories.Render:CreateModule({
	Name = 'Trail',
	Function = function(callback)
		if callback then
			TrailModule:Clean(entitylib.Events.LocalAdded:Connect(attach))
			TrailModule:Clean(detach)
			if entitylib.isAlive then
				attach(entitylib.character)
			end
		end
	end,
	Tooltip = 'A coloured streak behind you, seen in third person'
})
Color = TrailModule:CreateColorSlider({
	Name = 'Color',
	DefaultOpacity = 0.8,
	Function = update
})
Length = TrailModule:CreateSlider({
	Name = 'Length',
	Min = 0.1,
	Max = 3,
	Default = 0.8,
	Decimal = 10,
	Function = update
})
