-- A beam from the muzzle to where each of your shots goes.
local BulletTracers
local Style
local Color
local Width
local TextureLength
local TextureSpeed
local Lifetime
local FadeTime
local Emission
local Glow
local Expand
local ExpandSpeed
local ExpandDamper

local textures = {
	Plain = '',
	Beam = 'rbxassetid://12781852245',
	Lightning = 'rbxassetid://446111271',
	Trail = 'rbxassetid://6419989824',
	Zigzag = 'rbxassetid://1274380363',
	Heartrate = 'rbxassetid://5830549480',
	Chain = 'rbxassetid://9632168658',
	Glitch = 'rbxassetid://8089467613',
	Swirl = 'rbxassetid://5638168605'
}
local styleNames = {'Plain', 'Beam', 'Lightning', 'Trail', 'Zigzag', 'Heartrate', 'Chain', 'Glitch', 'Swirl'}
local idFields = {'ObjectID', 'ObjectId', 'ID', 'Id', '_object_id', '_id'}
local tracers = {}
local reported

local function isOwnItem(id)
	local viewmodel = rivals.Viewmodel
	local item = type(viewmodel) == 'table' and rawget(viewmodel, 'ClientItem')
	if type(item) ~= 'table' then return false end

	for _, field in idFields do
		if rawget(item, field) == id then
			return true
		end
	end

	if not reported then
		reported = true
		print('[Bullet Tracers] a shot of item '..tostring(id)..' is not yours, the fields of your item are:')
		for key, value in item do
			if type(value) ~= 'table' and type(value) ~= 'function' then
				print('   '..tostring(key)..' = '..tostring(value))
			end
		end
	end

	return false
end

local function spawnTracer(start, finish)
	local first = Instance.new('Attachment')
	first.WorldPosition = start
	first.Parent = workspace.Terrain
	local second = Instance.new('Attachment')
	second.WorldPosition = start
	second.Parent = workspace.Terrain

	local beam = Instance.new('Beam')
	beam.Attachment0 = first
	beam.Attachment1 = second
	beam.Color = ColorSequence.new(Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
	beam.Width0 = Width.Value
	beam.Width1 = Width.Value
	beam.FaceCamera = true
	beam.LightEmission = Emission.Value
	beam.LightInfluence = 0
	-- the glow slider goes from 1 to 25, the brightness of a beam from 1 to 10000
	beam.Brightness = 10000 ^ ((Glow.Value - 1) / 24)
	beam.Transparency = NumberSequence.new(0)

	local texture = textures[Style.Value]
	if texture and texture ~= '' then
		beam.Texture = texture
		beam.TextureLength = TextureLength.Value
		beam.TextureSpeed = TextureSpeed.Value
	end
	beam.Parent = workspace.Terrain

	local expanding = Expand.Enabled
	if not expanding then
		second.WorldPosition = finish
	end

	table.insert(tracers, {
		Beam = beam,
		First = first,
		Second = second,
		Start = start,
		Finish = finish,
		Age = 0,
		Expanding = expanding,
		Progress = 0,
		Velocity = 0,
		Lifetime = Lifetime.Value,
		Fade = FadeTime.Value,
		Speed = ExpandSpeed.Value,
		Damper = ExpandDamper.Value
	})
end

local function destroyTracer(tracer)
	tracer.Beam:Destroy()
	tracer.First:Destroy()
	tracer.Second:Destroy()
end

BulletTracers = vape.Categories.Render:CreateModule({
	Name = 'BulletTracers',
	Function = function(callback)
		if callback then
			BulletTracers:Clean(rivals.packet('ItemChanged', function(packet)
				if rivals.enum(packet.Args[2]) ~= 'ShootEffect' or not isOwnItem(packet.Args[1]) then return end

				local viewmodel = rivals.Viewmodel
				local success, muzzle = pcall(viewmodel.GetMuzzlePosition, viewmodel)
				local shots = packet.Args[3]
				if not success or typeof(muzzle) ~= 'Vector3' or type(shots) ~= 'table' then return end

				local start = muzzle + workspace.CurrentCamera.CFrame.LookVector
				for _, shot in shots do
					if typeof(shot['\0']) == 'Vector3' then
						spawnTracer(start, shot['\0'])
					end
				end
			end))

			BulletTracers:Clean(runService.RenderStepped:Connect(function(delta)
				for index = #tracers, 1, -1 do
					local tracer = tracers[index]
					tracer.Age += delta

					if tracer.Expanding then
						-- a spring pulls the far end of the beam to the target
						local push = (1 - tracer.Progress) * tracer.Speed * tracer.Speed - tracer.Velocity * 2 * tracer.Damper * tracer.Speed
						tracer.Velocity += push * delta
						tracer.Progress = math.min(tracer.Progress + tracer.Velocity * delta, 1)
						tracer.Second.WorldPosition = tracer.Start:Lerp(tracer.Finish, tracer.Progress)
					end

					if tracer.Age >= tracer.Lifetime then
						tracer.Beam.Transparency = NumberSequence.new(tracer.Fade > 0 and math.clamp((tracer.Age - tracer.Lifetime) / tracer.Fade, 0, 1) or 1)
					end

					if tracer.Age >= tracer.Lifetime + tracer.Fade then
						destroyTracer(tracer)
						table.remove(tracers, index)
					end
				end
			end))
		else
			for _, tracer in tracers do
				destroyTracer(tracer)
			end
			table.clear(tracers)
		end
	end,
	Tooltip = 'Draws a beam for every shot you fire'
})
Style = BulletTracers:CreateDropdown({
	Name = 'Style',
	List = styleNames
})
Color = BulletTracers:CreateColorSlider({
	Name = 'Color',
	DefaultHue = 0.52,
	DefaultSat = 0.5
})
Width = BulletTracers:CreateSlider({
	Name = 'Width',
	Min = 0.02,
	Max = 0.5,
	Default = 0.06,
	Decimal = 100
})
TextureLength = BulletTracers:CreateSlider({
	Name = 'Texture length',
	Min = 0.5,
	Max = 20,
	Default = 4,
	Decimal = 10
})
TextureSpeed = BulletTracers:CreateSlider({
	Name = 'Texture speed',
	Min = 0,
	Max = 10,
	Default = 1,
	Decimal = 10
})
Lifetime = BulletTracers:CreateSlider({
	Name = 'Lifetime',
	Min = 0.1,
	Max = 5,
	Default = 0.8,
	Decimal = 10,
	Suffix = 's'
})
FadeTime = BulletTracers:CreateSlider({
	Name = 'Fade time',
	Min = 0,
	Max = 5,
	Default = 0.35,
	Decimal = 100,
	Suffix = 's'
})
Emission = BulletTracers:CreateSlider({
	Name = 'Emission',
	Min = 0,
	Max = 1,
	Default = 1,
	Decimal = 100
})
Glow = BulletTracers:CreateSlider({
	Name = 'Glow',
	Min = 1,
	Max = 25,
	Default = 1
})
Expand = BulletTracers:CreateToggle({
	Name = 'Expand',
	Default = true,
	Function = function(callback)
		-- the sliders do not exist yet when the toggle starts on
		if ExpandSpeed and ExpandDamper then
			ExpandSpeed.Object.Visible = callback
			ExpandDamper.Object.Visible = callback
		end
	end,
	Tooltip = 'The beam travels to the target instead of appearing whole'
})
ExpandSpeed = BulletTracers:CreateSlider({
	Name = 'Expand speed',
	Min = 1,
	Max = 60,
	Default = 18,
	Darker = true
})
ExpandDamper = BulletTracers:CreateSlider({
	Name = 'Expand damper',
	Min = 0.1,
	Max = 1,
	Default = 0.7,
	Decimal = 100,
	Darker = true
})
