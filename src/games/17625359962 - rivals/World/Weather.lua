-- Weather: snow, rain or blizzard around the camera, with lightning and an ambient sound.
local lighting = cloneref(game:GetService('Lighting'))
local debris = cloneref(game:GetService('Debris'))

local Weather
local Preset
local Intensity
local Rate
local Height
local Speed
local Glow
local Size
local Spread
local Color
local WindStrength
local WindAngle
local sections = {}

-- rate, speed, size, texture and orientation of each weather, the sliders scale them
local presets = {
	Snow = {Rate = 120, Speed = 9, Size = 0.28, Transparency = 0.15, Orientation = Enum.ParticleOrientation.FacingCamera},
	Rain = {Rate = 380, Speed = 85, Size = 1.6, Transparency = 0.45, Orientation = Enum.ParticleOrientation.VelocityParallel},
	Blizzard = {Rate = 420, Speed = 28, Size = 0.3, Transparency = 0.1, Orientation = Enum.ParticleOrientation.FacingCamera}
}
local texture = 'rbxasset://textures/particles/sparkles_main.dds'

Weather = vape.Categories.World:CreateModule({
	Name = 'WorldWeather',
	Function = function(callback)
		if callback then
			Weather:Clean(rivals.weather())
		end
	end,
	Tooltip = 'Snow, rain or blizzard around you, with lightning and an ambient sound'
})
Preset = Weather:CreateDropdown({
	Name = 'Weather',
	List = {'Snow', 'Rain', 'Blizzard'}
})
Intensity = Weather:CreateSlider({Name = 'Intensity', Min = 0, Max = 2, Default = 1, Decimal = 100})
Rate = Weather:CreateSlider({Name = 'Rate', Min = 0, Max = 3, Default = 1, Decimal = 100})
Height = Weather:CreateSlider({Name = 'Height', Min = 10, Max = 100, Default = 45})
Speed = Weather:CreateSlider({Name = 'Speed', Min = 0.5, Max = 3, Default = 1, Decimal = 100})
Glow = Weather:CreateSlider({Name = 'Glow', Min = 0, Max = 1, Default = 0.6, Decimal = 100})
Size = Weather:CreateSlider({Name = 'Size', Min = 0.5, Max = 2, Default = 1, Decimal = 100})
Spread = Weather:CreateSlider({Name = 'Spread', Min = 0, Max = 3, Default = 1, Decimal = 100})
Color = Weather:CreateColorSlider({
	Name = 'Color',
	DefaultSat = 0,
	DefaultValue = 1
})
WindStrength = Weather:CreateSlider({Name = 'Wind strength', Min = 0, Max = 20, Default = 0})
WindAngle = Weather:CreateSlider({Name = 'Wind angle', Min = 0, Max = 360, Default = 0})

sections.Ambience = rivals.section(Weather, 'Ambient sound', {
	{'Sound', 'TextBox', {Placeholder = 'id, link or file'}},
	{'Volume', 'Slider', {Min = 0, Max = 5, Default = 1, Decimal = 10}}
})
sections.Lightning = rivals.section(Weather, 'Lightning', {
	{'Color', 'ColorSlider', rivals.colorDefault(Color3.fromRGB(214, 230, 255))},
	{'Interval', 'Slider', {Min = 0.2, Max = 10, Default = 2, Decimal = 10}},
	{'Distance', 'Slider', {Min = 10, Max = 200, Default = 80}},
	{'Height', 'Slider', {Min = 50, Max = 400, Default = 220}},
	{'Thickness', 'Slider', {Min = 0.5, Max = 12, Default = 4, Decimal = 10}},
	{'Jaggedness', 'Slider', {Min = 0, Max = 20, Default = 7}},
	{'Branches', 'Slider', {Min = 0, Max = 24, Default = 12}},
	{'Flash', 'Slider', {Min = 0, Max = 20, Default = 8}}
})
sections.Sparks = rivals.section(Weather, 'Lightning sparks', {
	{'Color', 'ColorSlider', rivals.colorDefault(Color3.fromRGB(238, 246, 255))},
	{'Count', 'Slider', {Min = 0, Max = 100, Default = 18}},
	{'Thickness', 'Slider', {Min = 0.2, Max = 6, Default = 2.2, Decimal = 10}},
	{'Distance', 'Slider', {Min = 1, Max = 80, Default = 22}},
	{'Speed', 'Slider', {Min = 1, Max = 80, Default = 22}}
})
sections.Explosion = rivals.section(Weather, 'Lightning explosion', {
	{'Color', 'ColorSlider', rivals.colorDefault(Color3.fromRGB(150, 200, 255))},
	{'Size', 'Slider', {Min = 0.1, Max = 3, Default = 0.45, Decimal = 100}},
	{'Bolts', 'Slider', {Min = 0, Max = 40, Default = 14}}
})
sections.Thunder = rivals.section(Weather, 'Lightning sound', {
	{'Sound', 'TextBox', {Placeholder = 'id, link or file'}},
	{'Volume', 'Slider', {Min = 0, Max = 5, Default = 1, Decimal = 10}},
	{'Delay', 'Toggle', {Default = true, Tooltip = 'The thunder comes after the flash, like in real life'}}
})

-- an id, a link or a file of the workspace, links are downloaded once
local assets = {}

local function soundAsset(text)
	text = (text or ''):gsub('^%s+', ''):gsub('%s+$', '')
	if text == '' then return end
	if assets[text] ~= nil then
		return assets[text] or nil
	end

	if text:match('^%d+$') then
		assets[text] = 'rbxassetid://' .. text
	elseif text:match('^rbxasset') then
		assets[text] = text
	elseif text:match('^https?://') then
		assets[text] = false
		task.spawn(function()
			local success, result = pcall(function()
				local sum = 0
				for index = 1, #text do
					sum = (sum * 31 + text:byte(index)) % 1000003
				end
				pcall(makefolder, 'atlanticv5/sounds')

				local path = 'atlanticv5/sounds/' .. sum .. '.ogg'
				if not isfile(path) then
					writefile(path, game:HttpGet(text))
				end

				return getcustomasset(path)
			end)
			assets[text] = success and result or false
		end)
		return
	elseif isfile and isfile(text) then
		assets[text] = getcustomasset(text)
	else
		assets[text] = false
	end

	return assets[text] or nil
end

local function ground(camera, x, z, params)
	local position = camera.CFrame.Position
	local top = Vector3.new(x, position.Y + sections.Lightning.value('Height'), z)
	local hit = workspace:Raycast(top, Vector3.new(0, -(sections.Lightning.value('Height') + 600), 0), params)

	return top, hit and hit.Position or Vector3.new(x, position.Y - 5, z)
end

local function segment(folder, from, to, thickness, color)
	local length = (to - from).Magnitude
	local part = Instance.new('Part')
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.CastShadow = false
	part.Material = Enum.Material.Neon
	part.Color = color
	part.Size = Vector3.new(thickness, thickness, math.max(length, 0.05))
	part.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
	part.Parent = folder

	return part
end

-- a path between two points that wanders off by the jaggedness
local function path(from, to, pieces, jaggedness)
	local points = {from}
	for index = 1, pieces - 1 do
		local base = from:Lerp(to, index / pieces)
		table.insert(points, base + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * jaggedness * 0.5)
	end
	table.insert(points, to)

	return points
end

local function draw(folder, points, thickness, color)
	for index = 1, #points - 1 do
		segment(folder, points[index], points[index + 1], thickness, color)
	end
end

local function flash(strength)
	local effect = Instance.new('ColorCorrectionEffect')
	effect.Name = 'AtlanticFlash'
	effect.Brightness = strength * 0.04
	effect.Parent = lighting

	tweenService:Create(effect, TweenInfo.new(0.45), {Brightness = 0}):Play()
	debris:AddItem(effect, 0.6)
end

local function sparks(position)
	local section = sections.Sparks
	local count = section.value('Count')
	if not section.on() or count <= 0 then return end

	local part = Instance.new('Part')
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.Size = Vector3.one
	part.Position = position
	part.Parent = workspace.CurrentCamera

	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = texture
	emitter.Color = ColorSequence.new(section.color('Color'))
	emitter.LightEmission = 1
	emitter.Rate = 0
	emitter.Speed = NumberRange.new(section.value('Speed') * 0.5, section.value('Speed'))
	emitter.Lifetime = NumberRange.new(section.value('Distance') / section.value('Speed') * 0.5, section.value('Distance') / section.value('Speed'))
	emitter.Size = NumberSequence.new(section.value('Thickness') * 0.15)
	emitter.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
	emitter.Acceleration = Vector3.new(0, -35, 0)
	emitter.SpreadAngle = Vector2.new(180, 180)
	emitter.Parent = part
	emitter:Emit(count)

	debris:AddItem(part, 3)
end

local function explosion(position)
	local section = sections.Explosion
	if not section.on() then return end

	local color = section.color('Color')
	local final = section.value('Size') * 20
	local ball = Instance.new('Part')
	ball.Shape = Enum.PartType.Ball
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.CastShadow = false
	ball.Material = Enum.Material.Neon
	ball.Color = color
	ball.Transparency = 0.3
	ball.Size = Vector3.one
	ball.Position = position
	ball.Parent = workspace.CurrentCamera

	tweenService:Create(ball, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
		Size = Vector3.one * final,
		Transparency = 1
	}):Play()
	debris:AddItem(ball, 0.5)

	local folder = Instance.new('Folder')
	folder.Parent = workspace.CurrentCamera
	for _ = 1, section.value('Bolts') do
		local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
		draw(folder, path(position, position + direction * final * (0.6 + math.random() * 0.8), 4, 2), 0.15, color)
	end
	debris:AddItem(folder, 0.3)
end

local function thunder(distance)
	local section = sections.Thunder
	if not section.on() then return end

	local asset = soundAsset(section.value('Sound'))
	if not asset then return end

	task.delay(section.Controls.Delay.Enabled and distance / 340 or 0, function()
		local sound = Instance.new('Sound')
		sound.SoundId = asset
		sound.Volume = section.value('Volume') * math.max(0.2, 1 - distance / 600)
		sound.PlaybackSpeed = 0.85 + math.random() * 0.25
		sound.Parent = soundService
		sound:Play()
		debris:AddItem(sound, 15)
	end)
end

local function strike(params)
	local section = sections.Lightning
	local camera = workspace.CurrentCamera
	local angle = math.random() * math.pi * 2
	local distance = 10 + math.random() * (section.value('Distance') - 10)
	local origin = camera.CFrame.Position
	local top, bottom = ground(camera, origin.X + math.cos(angle) * distance, origin.Z + math.sin(angle) * distance, params)

	local color = section.color('Color')
	local thickness = section.value('Thickness') * 0.15
	local folder = Instance.new('Folder')
	folder.Name = 'AtlanticLightning'
	folder.Parent = camera

	local points = path(top, bottom, 14, section.value('Jaggedness') * 2)
	draw(folder, points, thickness, color)
	for _ = 1, section.value('Branches') do
		local start = points[math.random(2, #points - 2)]
		local direction = Vector3.new(math.random() - 0.5, -math.random() * 0.6 - 0.1, math.random() - 0.5).Unit
		draw(folder, path(start, start + direction * (8 + math.random() * 22), 5, section.value('Jaggedness')), thickness * 0.5, color)
	end

	for _, part in folder:GetChildren() do
		tweenService:Create(part, TweenInfo.new(0.4), {Transparency = 1}):Play()
	end
	debris:AddItem(folder, 0.6)

	flash(section.value('Flash'))
	sparks(bottom)
	explosion(bottom)
	thunder(distance)
end

function rivals.weather()
	local camera = workspace.CurrentCamera
	local emitterPart = Instance.new('Part')
	emitterPart.Name = 'AtlanticWeather'
	emitterPart.Anchored = true
	emitterPart.CanCollide = false
	emitterPart.CanQuery = false
	emitterPart.CanTouch = false
	emitterPart.Transparency = 1
	emitterPart.Size = Vector3.new(70, 1, 70)
	emitterPart.Parent = camera

	local emitter = Instance.new('ParticleEmitter')
	emitter.Texture = texture
	emitter.EmissionDirection = Enum.NormalId.Bottom
	emitter.Shape = Enum.ParticleEmitterShape.Box
	emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	emitter.Rotation = NumberRange.new(0, 360)
	emitter.Parent = emitterPart

	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	local nextStrike = 0
	local ambience
	local ambienceText

	local connection = runService.RenderStepped:Connect(function()
		camera = workspace.CurrentCamera
		if emitterPart.Parent ~= camera then
			emitterPart.Parent = camera
		end

		local base = presets[Preset.Value]
		local speed = base.Speed * Speed.Value
		local wind = math.rad(WindAngle.Value)
		emitterPart.Position = camera.CFrame.Position + Vector3.new(0, Height.Value, 0)

		emitter.Orientation = base.Orientation
		emitter.Rate = base.Rate * Rate.Value * Intensity.Value
		emitter.Speed = NumberRange.new(speed * 0.8, speed)
		emitter.Lifetime = NumberRange.new(Height.Value / speed * 1.1, Height.Value / speed * 1.4)
		emitter.Size = NumberSequence.new(base.Size * Size.Value)
		emitter.Transparency = NumberSequence.new(base.Transparency)
		emitter.LightEmission = Glow.Value
		emitter.Color = ColorSequence.new(Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
		emitter.SpreadAngle = Vector2.new(Spread.Value * 8, Spread.Value * 8)
		emitter.Acceleration = Vector3.new(math.cos(wind), 0, math.sin(wind)) * WindStrength.Value * (Preset.Value == 'Blizzard' and 2.5 or 1)

		params.FilterDescendantsInstances = {camera, lplr.Character}
		if sections.Lightning.on() and os.clock() > nextStrike then
			nextStrike = os.clock() + sections.Lightning.value('Interval') * (0.5 + math.random())
			task.spawn(strike, params)
		end

		-- the ambient sound follows its option and its text
		local wantedText = sections.Ambience.on() and sections.Ambience.value('Sound') or nil
		if wantedText ~= ambienceText then
			ambienceText = wantedText
			if ambience then
				ambience:Destroy()
				ambience = nil
			end
		end
		if wantedText and not ambience then
			local asset = soundAsset(wantedText)
			if asset then
				ambience = Instance.new('Sound')
				ambience.Name = 'AtlanticAmbience'
				ambience.SoundId = asset
				ambience.Looped = true
				ambience.Parent = soundService
				ambience:Play()
			end
		end
		if ambience then
			ambience.Volume = sections.Ambience.value('Volume')
		end
	end)

	return function()
		connection:Disconnect()
		emitterPart:Destroy()
		if ambience then
			ambience:Destroy()
		end
	end
end
