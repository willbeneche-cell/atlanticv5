local Ambiance
local Preset
local Intensity
local MotionBlur
local correction
local bloom
-- brightness, contrast, saturation, tint, bloom
local presets = {
	['Cinematic'] = {0, 0.15, -0.1, Color3.fromRGB(255, 240, 225), 0.6},
	['Neon'] = {0.02, 0.2, 0.45, Color3.fromRGB(235, 225, 255), 1.2},
	['Retro'] = {0.03, 0.1, -0.3, Color3.fromRGB(255, 225, 180), 0.4},
	['Noir'] = {0, 0.35, -1, Color3.fromRGB(255, 255, 255), 0.3},
	['Warm'] = {0.03, 0.08, 0.15, Color3.fromRGB(255, 220, 190), 0.7},
	['Cold'] = {0, 0.1, 0.1, Color3.fromRGB(200, 220, 255), 0.7}
}

local function update()
	if not correction then return end
	local preset = presets[Preset.Value]
	local strength = Intensity.Value / 100

	correction.Brightness = preset[1] * strength
	correction.Contrast = preset[2] * strength
	correction.Saturation = preset[3] * strength
	correction.TintColor = Color3.new(1, 1, 1):Lerp(preset[4], math.min(strength, 1))
	bloom.Intensity = preset[5] * strength
end

Ambiance = vape.Categories.Render:CreateModule({
	Name = 'Ambiance',
	Function = function(callback)
		if callback then
			correction = Instance.new('ColorCorrectionEffect')
			correction.Parent = lightingService
			bloom = Instance.new('BloomEffect')
			bloom.Size = 24
			bloom.Threshold = 1
			bloom.Parent = lightingService
			local blur = Instance.new('BlurEffect')
			blur.Size = 0
			blur.Parent = gameCamera
			Ambiance:Clean(correction)
			Ambiance:Clean(bloom)
			Ambiance:Clean(blur)
			update()

			local last = gameCamera.CFrame.LookVector
			Ambiance:Clean(runService.RenderStepped:Connect(function()
				local look = gameCamera.CFrame.LookVector
				-- the faster the view turns, the stronger the blur
				local turned = (look - last).Magnitude
				last = look
				blur.Size = MotionBlur.Enabled and math.min(turned * 90, 14) or 0
			end))
		else
			correction = nil
			bloom = nil
		end
	end,
	Tooltip = 'Colour filters, glow and motion blur'
})
Preset = Ambiance:CreateDropdown({
	Name = 'Preset',
	List = {'Cinematic', 'Neon', 'Retro', 'Noir', 'Warm', 'Cold'},
	Function = update
})
Intensity = Ambiance:CreateSlider({
	Name = 'Intensity',
	Min = 0,
	Max = 150,
	Default = 100,
	Suffix = '%',
	Function = update
})
MotionBlur = Ambiance:CreateToggle({
	Name = 'Motion blur'
})
