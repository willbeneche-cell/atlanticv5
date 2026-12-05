-- Lighting service and atmosphere: every option is its own toggle, the ones that stay off are left to the game.
local lighting = cloneref(game:GetService('Lighting'))

local WorldLighting
local start
local sections = {}

local function shade(red, green, blue)
	return rivals.colorDefault(Color3.fromRGB(red, green, blue))
end

local function colorControl(name, red, green, blue)
	local properties = shade(red, green, blue)
	properties.Name = name

	return {name, 'ColorSlider', properties}
end

WorldLighting = vape.Categories.World:CreateModule({
	Name = 'WorldLighting',
	Function = function(callback)
		if callback then
			start()
		end
	end,
	Tooltip = 'Time of day, brightness, shadows, ambient colors, fog and atmosphere'
})

sections.Time = rivals.section(WorldLighting, 'Clock time', {
	{'Hour', 'Slider', {Min = 0, Max = 24, Default = 12, Decimal = 10}}
})
sections.Latitude = rivals.section(WorldLighting, 'Latitude', {
	{'Degrees', 'Slider', {Min = -90, Max = 90, Default = 41, Decimal = 10}}
})
sections.Brightness = rivals.section(WorldLighting, 'Brightness', {
	{'Amount', 'Slider', {Min = 0, Max = 10, Default = 2, Decimal = 10}}
})
sections.Exposure = rivals.section(WorldLighting, 'Exposure', {
	{'Compensation', 'Slider', {Min = -5, Max = 5, Default = 0, Decimal = 10}}
})
sections.Softness = rivals.section(WorldLighting, 'Shadow softness', {
	{'Amount', 'Slider', {Min = 0, Max = 1, Default = 0.5, Decimal = 100}}
})
sections.Style = rivals.section(WorldLighting, 'Lighting style', {
	{'Style', 'Dropdown', {List = {'Soft', 'Realistic'}}}
})
sections.ShadowColor = rivals.section(WorldLighting, 'Shadow color', {
	colorControl('Color', 179, 179, 184)
})
sections.Ambient = rivals.section(WorldLighting, 'Ambient colors', {
	colorControl('Indoor', 59, 203, 255),
	colorControl('Outdoor', 1, 102, 139)
})
sections.Shift = rivals.section(WorldLighting, 'Color shift', {
	colorControl('Top', 100, 160, 255),
	colorControl('Bottom', 20, 40, 90)
})
sections.Diffuse = rivals.section(WorldLighting, 'Environment diffuse', {
	{'Scale', 'Slider', {Min = 0, Max = 1, Default = 0, Decimal = 100}}
})
sections.Specular = rivals.section(WorldLighting, 'Environment specular', {
	{'Scale', 'Slider', {Min = 0, Max = 1, Default = 0, Decimal = 100}}
})
sections.Fog = rivals.section(WorldLighting, 'Fog', {
	colorControl('Color', 192, 192, 192),
	{'Start', 'Slider', {Min = 0, Max = 5000, Default = 0}},
	{'End', 'Slider', {Min = 0, Max = 100000, Default = 100000}}
})
local GlobalShadows = WorldLighting:CreateToggle({
	Name = 'Disable global shadows'
})
local Quality = WorldLighting:CreateToggle({
	Name = 'Prioritize lighting quality'
})
sections.Atmosphere = rivals.section(WorldLighting, 'Atmosphere', {
	{'Density', 'Slider', {Min = 0, Max = 1, Default = 0.4, Decimal = 100}},
	{'Offset', 'Slider', {Min = 0, Max = 1, Default = 0, Decimal = 100}},
	{'Glare', 'Slider', {Min = 0, Max = 10, Default = 0, Decimal = 10}},
	{'Haze', 'Slider', {Min = 0, Max = 10, Default = 0, Decimal = 10}},
	colorControl('Color', 200, 170, 108),
	colorControl('Decay', 92, 60, 14)
})

local function lightingProperties()
	local wanted = {}

	if sections.Time.on() then
		wanted.ClockTime = sections.Time.value('Hour')
	end
	if sections.Latitude.on() then
		wanted.GeographicLatitude = sections.Latitude.value('Degrees')
	end
	if sections.Brightness.on() then
		wanted.Brightness = sections.Brightness.value('Amount')
	end
	if sections.Exposure.on() then
		wanted.ExposureCompensation = sections.Exposure.value('Compensation')
	end
	if sections.Softness.on() then
		wanted.ShadowSoftness = sections.Softness.value('Amount')
	end
	if sections.Style.on() then
		wanted.LightingStyle = Enum.LightingStyle[sections.Style.value('Style')]
	end
	if sections.ShadowColor.on() then
		wanted.ShadowColor = sections.ShadowColor.color('Color')
	end
	if sections.Ambient.on() then
		wanted.Ambient = sections.Ambient.color('Indoor')
		wanted.OutdoorAmbient = sections.Ambient.color('Outdoor')
	end
	if sections.Shift.on() then
		wanted.ColorShift_Top = sections.Shift.color('Top')
		wanted.ColorShift_Bottom = sections.Shift.color('Bottom')
	end
	if sections.Diffuse.on() then
		wanted.EnvironmentDiffuseScale = sections.Diffuse.value('Scale')
	end
	if sections.Specular.on() then
		wanted.EnvironmentSpecularScale = sections.Specular.value('Scale')
	end
	if sections.Fog.on() then
		wanted.FogColor = sections.Fog.color('Color')
		wanted.FogStart = sections.Fog.value('Start')
		wanted.FogEnd = sections.Fog.value('End')
	end
	if GlobalShadows.Enabled then
		wanted.GlobalShadows = false
	end
	if Quality.Enabled then
		wanted.PrioritizeLightingQuality = true
	end

	return wanted
end

-- the game may have its own atmosphere, it is edited then, otherwise one is made while the option is on
local made

local function getAtmosphere()
	local existing = lighting:FindFirstChildOfClass('Atmosphere')
	if existing and existing ~= made then
		if made then
			made:Destroy()
			made = nil
		end

		return existing
	end

	if sections.Atmosphere.on() then
		if not made then
			made = Instance.new('Atmosphere')
			made.Parent = lighting
		end

		return made
	end

	if made then
		made:Destroy()
		made = nil
	end
end

local function atmosphereProperties()
	local section = sections.Atmosphere
	if not section.on() then
		return {}
	end

	return {
		Density = section.value('Density'),
		Offset = section.value('Offset'),
		Glare = section.value('Glare'),
		Haze = section.value('Haze'),
		Color = section.color('Color'),
		Decay = section.color('Decay')
	}
end

-- started with the module, the overrides stop with it
function start()
	rivals.override(WorldLighting, function()
		return lighting
	end, lightingProperties)
	rivals.override(WorldLighting, getAtmosphere, atmosphereProperties)
	WorldLighting:Clean(function()
		if made then
			made:Destroy()
			made = nil
		end
	end)
end
