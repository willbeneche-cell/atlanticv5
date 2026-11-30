local Watermark
local Corner
local Style
local label
local stroke
local corners = {
	['Top Left'] = {Vector2.new(0, 0), UDim2.fromOffset(12, 64)},
	['Top Right'] = {Vector2.new(1, 0), UDim2.new(1, -12, 0, 64)},
	['Bottom Left'] = {Vector2.new(0, 1), UDim2.new(0, 12, 1, -12)}
}

local function update()
	if not label then return end
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	local corner = corners[Corner.Value]
	label.AnchorPoint = corner[1]
	label.Position = corner[2]
	label.BackgroundColor3 = Style.Value == 'Glass' and Color3.new(1, 1, 1) or Color3.fromRGB(18, 20, 26)
	label.BackgroundTransparency = Style.Value == 'Glass' and 0.75 or 0.15
end

Watermark = vape.Categories.Render:CreateModule({
	Name = 'Watermark',
	Function = function(callback)
		if callback then
			if vape.ThreadFix then
				setthreadidentity(8)
			end

			label = Instance.new('TextLabel')
			label.AutoLocalize = false
			label.AutomaticSize = Enum.AutomaticSize.X
			label.Font = Enum.Font.GothamBold
			label.Size = UDim2.fromOffset(0, 30)
			label.Text = 'ATLANTIC V5'
			label.TextColor3 = Color3.new(1, 1, 1)
			label.TextSize = 14
			label.TextStrokeTransparency = 0.6
			local corner = Instance.new('UICorner')
			corner.CornerRadius = UDim.new(0, 10)
			corner.Parent = label
			local padding = Instance.new('UIPadding')
			padding.PaddingLeft = UDim.new(0, 12)
			padding.PaddingRight = UDim.new(0, 12)
			padding.Parent = label
			stroke = Instance.new('UIStroke')
			stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
			stroke.Thickness = 2
			stroke.Parent = label
			update()
			label.Parent = vape.gui
			Watermark:Clean(label)

			local frames, since = 0, os.clock()
			Watermark:Clean(runService.RenderStepped:Connect(function()
				frames += 1
				local elapsed = os.clock() - since
				if elapsed < 0.5 then return end
				if vape.ThreadFix then
					setthreadidentity(8)
				end

				label.Text = string.format('ATLANTIC V5  |  %d FPS  |  %d ms  |  %s', math.floor(frames / elapsed + 0.5), math.floor(lplr:GetNetworkPing() * 1000), os.date('%H:%M'))
				stroke.Color = Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
				frames, since = 0, os.clock()
			end))
		else
			label = nil
		end
	end,
	Tooltip = 'A bar with the FPS, ping and time'
})
Corner = Watermark:CreateDropdown({
	Name = 'Position',
	List = {'Top Left', 'Top Right', 'Bottom Left'},
	Function = update
})
Style = Watermark:CreateDropdown({
	Name = 'Style',
	List = {'Glass', 'Dark'},
	Function = update
})
