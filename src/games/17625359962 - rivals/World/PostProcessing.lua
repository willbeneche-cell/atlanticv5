-- Post processing effects: each one is an effect of its own placed in Lighting while its option is on.
local lighting = cloneref(game:GetService('Lighting'))
local heartbeat = cloneref(game:GetService('RunService')).Heartbeat

local PostProcessing
local sections = {}

PostProcessing = vape.Categories.World:CreateModule({
	Name = 'PostProcessing',
	Function = function(callback)
		if callback then
			PostProcessing:Clean(rivals.postProcessing())
		end
	end,
	Tooltip = 'Bloom, color correction, tonemapper, depth of field, motion blur and sun rays'
})

sections.Bloom = rivals.section(PostProcessing, 'Bloom', {
	{'Intensity', 'Slider', {Min = 0, Max = 5, Default = 0.4, Decimal = 100}},
	{'Size', 'Slider', {Min = 0, Max = 56, Default = 24}},
	{'Threshold', 'Slider', {Min = 0, Max = 5, Default = 0.95, Decimal = 100}}
})
sections.Correction = rivals.section(PostProcessing, 'Color correction', {
	{'Saturation', 'Slider', {Min = -1, Max = 3, Default = 0, Decimal = 100}},
	{'Brightness', 'Slider', {Min = -1, Max = 1, Default = 0, Decimal = 100}},
	{'Contrast', 'Slider', {Min = -1, Max = 3, Default = 0, Decimal = 100}},
	{'Tint', 'ColorSlider', rivals.colorDefault(Color3.new(1, 1, 1))}
})
sections.Grading = rivals.section(PostProcessing, 'Color grading', {
	{'Tonemapper', 'Dropdown', {List = {'Default', 'Retro'}}}
})
sections.Depth = rivals.section(PostProcessing, 'Depth of field', {
	{'Far intensity', 'Slider', {Min = 0, Max = 1, Default = 0.75, Decimal = 100}},
	{'Near intensity', 'Slider', {Min = 0, Max = 1, Default = 0.75, Decimal = 100}},
	{'Focus distance', 'Slider', {Min = 0, Max = 500, Default = 20, Decimal = 10}},
	{'In focus radius', 'Slider', {Min = 0, Max = 500, Default = 10, Decimal = 10}}
})
sections.Blur = rivals.section(PostProcessing, 'Motion blur', {
	{'Intensity', 'Slider', {Min = 1, Max = 56, Default = 10}},
	{'Sensitivity', 'Slider', {Min = 0.1, Max = 5, Default = 1, Decimal = 10}}
})
sections.Rays = rivals.section(PostProcessing, 'Sun rays', {
	{'Intensity', 'Slider', {Min = 0, Max = 1, Default = 0.25, Decimal = 100}},
	{'Spread', 'Slider', {Min = 0, Max = 1, Default = 1, Decimal = 100}}
})

-- what each effect needs: its class and how it follows the options
local effects = {
	Bloom = {'BloomEffect', function(effect, section)
		effect.Intensity = section.value('Intensity')
		effect.Size = section.value('Size')
		effect.Threshold = section.value('Threshold')
	end},
	Correction = {'ColorCorrectionEffect', function(effect, section)
		effect.Saturation = section.value('Saturation')
		effect.Brightness = section.value('Brightness')
		effect.Contrast = section.value('Contrast')
		effect.TintColor = section.color('Tint')
	end},
	Grading = {'ColorGradingEffect', function(effect, section)
		effect.TonemapperPreset = Enum.TonemapperPreset[section.value('Tonemapper')]
	end},
	Depth = {'DepthOfFieldEffect', function(effect, section)
		effect.FarIntensity = section.value('Far intensity')
		effect.NearIntensity = section.value('Near intensity')
		effect.FocusDistance = section.value('Focus distance')
		effect.InFocusRadius = section.value('In focus radius')
	end},
	Rays = {'SunRaysEffect', function(effect, section)
		effect.Intensity = section.value('Intensity')
		effect.Spread = section.value('Spread')
	end}
}

local lastLook
local smoothed = 0

-- the roblox blur is not a motion blur, it gets stronger as the camera turns
local function motionBlur(effect, section, delta)
	local camera = workspace.CurrentCamera
	local look = camera.CFrame.LookVector
	local turn = lastLook and math.deg(math.acos(math.clamp(look:Dot(lastLook), -1, 1))) / math.max(delta, 1 / 240) or 0
	lastLook = look

	local target = math.min(turn * section.value('Sensitivity') / 30, 1) * section.value('Intensity')
	smoothed += (target - smoothed) * math.min(delta * 12, 1)
	effect.Size = smoothed
end

function rivals.postProcessing()
	local made = {}
	local blur

	local connection = heartbeat:Connect(function(delta)
		for key, definition in effects do
			local section = sections[key]
			local effect = made[key]

			if section.on() then
				if not effect then
					effect = Instance.new(definition[1])
					effect.Name = 'Atlantic' .. key
					effect.Parent = lighting
					made[key] = effect
				end
				definition[2](effect, section)
			elseif effect then
				effect:Destroy()
				made[key] = nil
			end
		end

		if sections.Blur.on() then
			if not blur then
				blur = Instance.new('BlurEffect')
				blur.Name = 'AtlanticMotionBlur'
				blur.Size = 0
				blur.Parent = lighting
			end
			motionBlur(blur, sections.Blur, delta)
		elseif blur then
			blur:Destroy()
			blur = nil
		end
	end)

	return function()
		connection:Disconnect()
		for _, effect in made do
			effect:Destroy()
		end
		if blur then
			blur:Destroy()
		end

		table.clear(made)
		lastLook = nil
		smoothed = 0
	end
end
