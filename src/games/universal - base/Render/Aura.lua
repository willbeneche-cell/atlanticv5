local Aura
local Type
local Color
local emitter
local textures = {
	Flames = 'rbxasset://textures/particles/fire_main.dds',
	Stars = 'rbxasset://textures/particles/sparkles_main.dds',
	Energy = 'rbxasset://textures/particles/sparkles_main.dds',
	Smoke = 'rbxasset://textures/particles/smoke_main.dds'
}
local kinds = {
	Flames = {Rate = 40, Lifetime = 0.8, Speed = 2, Spread = 20, Lift = 6, Size = {1.4, 0}, Light = 1},
	Stars = {Rate = 25, Lifetime = 1.2, Speed = 3, Spread = 180, Lift = 0, Size = {0.45, 0}, Light = 1},
	Energy = {Rate = 60, Lifetime = 0.4, Speed = 9, Spread = 180, Lift = 0, Size = {0.5, 0.1}, Light = 1, Squash = 2},
	Smoke = {Rate = 18, Lifetime = 1.5, Speed = 1, Spread = 40, Lift = 2, Size = {1.5, 3}, Light = 0.2}
}

local function update()
	if not emitter then return end
	local kind = kinds[Type.Value]

	emitter.Texture = textures[Type.Value]
	emitter.Color = ColorSequence.new(Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
	emitter.Transparency = NumberSequence.new(1 - Color.Opacity, 1)
	emitter.Rate = kind.Rate
	emitter.Lifetime = NumberRange.new(kind.Lifetime)
	emitter.Speed = NumberRange.new(kind.Speed)
	emitter.SpreadAngle = Vector2.new(kind.Spread, kind.Spread)
	emitter.Acceleration = Vector3.new(0, kind.Lift, 0)
	emitter.Size = NumberSequence.new(kind.Size[1], kind.Size[2])
	emitter.LightEmission = kind.Light
	emitter.Squash = NumberSequence.new(kind.Squash or 0)
	emitter.Orientation = kind.Squash and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera
end

local function attach(entity)
	if emitter then
		emitter:Destroy()
	end

	emitter = Instance.new('ParticleEmitter')
	update()
	emitter.Parent = entity.RootPart
end

Aura = vape.Categories.Render:CreateModule({
	Name = 'Aura',
	Function = function(callback)
		if callback then
			Aura:Clean(entitylib.Events.LocalAdded:Connect(attach))
			Aura:Clean(function()
				if emitter then
					emitter:Destroy()
					emitter = nil
				end
			end)
			if entitylib.isAlive then
				attach(entitylib.character)
			end
		end
	end,
	Tooltip = 'Particles around your character, seen in third person'
})
Type = Aura:CreateDropdown({
	Name = 'Type',
	List = {'Flames', 'Stars', 'Energy', 'Smoke'},
	Function = update
})
Color = Aura:CreateColorSlider({
	Name = 'Color',
	Function = update
})
