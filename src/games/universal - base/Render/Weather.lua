local Weather
local Type
local Amount
local Speed
local emitter
local sparkle = 'rbxasset://textures/particles/sparkles_main.dds'
-- speed and lifetime are chosen so that each kind falls past the player
local kinds = {
	['Snow'] = {Speed = 7, Lifetime = 6, Size = 0.25, Color = Color3.new(1, 1, 1), Spread = 15},
	['Rain'] = {Speed = 55, Lifetime = 0.8, Size = 0.5, Color = Color3.fromRGB(180, 205, 255), Spread = 2, Squash = 2.5},
	['Petals'] = {Speed = 4, Lifetime = 8, Size = 0.35, Color = Color3.fromRGB(255, 170, 200), Spread = 35, Spin = 120},
	['Stars'] = {Speed = 3, Lifetime = 7, Size = 0.5, Color = Color3.fromRGB(255, 225, 140), Spread = 20, Spin = 40}
}

local function update()
	if not emitter then return end
	local kind = kinds[Type.Value]
	local factor = Speed.Value / 100

	emitter.Texture = sparkle
	emitter.Color = ColorSequence.new(kind.Color)
	emitter.Size = NumberSequence.new(kind.Size)
	emitter.Speed = NumberRange.new(kind.Speed * factor)
	emitter.Lifetime = NumberRange.new(kind.Lifetime / factor)
	emitter.SpreadAngle = Vector2.new(kind.Spread, kind.Spread)
	emitter.RotSpeed = NumberRange.new(-(kind.Spin or 0), kind.Spin or 0)
	emitter.Squash = NumberSequence.new(kind.Squash or 0)
	emitter.Orientation = kind.Squash and Enum.ParticleOrientation.VelocityParallel or Enum.ParticleOrientation.FacingCamera
	emitter.Rate = Amount.Value
end

Weather = vape.Categories.Render:CreateModule({
	Name = 'Weather',
	Function = function(callback)
		if callback then
			local sky = Instance.new('Part')
			sky.Anchored = true
			sky.CanCollide = false
			sky.CanQuery = false
			sky.CanTouch = false
			sky.Transparency = 1
			sky.Size = Vector3.new(70, 1, 70)
			sky.CFrame = gameCamera.CFrame + Vector3.new(0, 22, 0)
			sky:SetAttribute('AtlanticEffect', true)
			emitter = Instance.new('ParticleEmitter')
			emitter.EmissionDirection = Enum.NormalId.Bottom
			emitter.LightEmission = 0.6
			emitter.LightInfluence = 0
			emitter.Parent = sky
			update()
			sky.Parent = gameCamera
			Weather:Clean(sky)

			Weather:Clean(runService.RenderStepped:Connect(function()
				sky.CFrame = CFrame.new(gameCamera.CFrame.Position + Vector3.new(0, 22, 0))
			end))
		else
			emitter = nil
		end
	end,
	Tooltip = 'Snow, rain, petals or stars around you'
})
Type = Weather:CreateDropdown({
	Name = 'Type',
	List = {'Snow', 'Rain', 'Petals', 'Stars'},
	Function = update
})
Amount = Weather:CreateSlider({
	Name = 'Amount',
	Min = 10,
	Max = 400,
	Default = 120,
	Function = update
})
Speed = Weather:CreateSlider({
	Name = 'Speed',
	Min = 50,
	Max = 200,
	Default = 100,
	Suffix = '%',
	Function = update
})
