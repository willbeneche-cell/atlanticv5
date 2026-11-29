local component = {
	Buttons = {},
	Type = 'MainWindow'
}

local window = Instance.new('TextButton')
window.AutoButtonColor = false
window.BackgroundColor3 = uipallet.Main
window.Name = 'GUICategory'
window.Position = UDim2.fromOffset(6, 60)
window.Text = ''
-- hidden: the dock navigates, this window only hosts the Settings and Overlays panels
window.Visible = false
window.Parent = clickgui
component.Object = window
addBlur(window)
addCorner(window)
addDragHandler(window)
local sheen = Instance.new('UIGradient')
sheen.Color = ColorSequence.new(color.Light(uipallet.Main, 0.012), color.Dark(uipallet.Main, 0.012))
sheen.Rotation = 90
sheen.Parent = window
local logo = Instance.new('ImageLabel')
logo.BackgroundTransparency = 1
logo.Image = getvapeasset('atlanticv5/assets/new/atlanticmini.png')
logo.Name = 'VapeLogo'
logo.Position = UDim2.fromOffset(12, 13)
logo.Size = UDim2.fromOffset(112, 11)
logo.Parent = window
local logotext = Instance.new('TextLabel')
logotext.BackgroundTransparency = 1
logotext.FontFace = uipallet.FontBoldItalic
logotext.Position = UDim2.fromOffset(12, 11)
logotext.Size = UDim2.fromOffset(140, 16)
logotext.Text = 'ATLANTIC V5'
logotext.TextColor3 = uipallet.Text
logotext.TextSize = 13
logotext.TextXAlignment = Enum.TextXAlignment.Left
logotext.Visible = logo.Image == ''
logotext.Parent = window
-- Kept as a child of the logo for backwards compatibility, it is the accent
-- colour source used by a few other components.
local v4logo = Instance.new('ImageLabel')
v4logo.BackgroundTransparency = 1
v4logo.Image = ''
v4logo.Name = 'V4Logo'
v4logo.Size = UDim2.fromOffset(0, 0)
v4logo.Parent = logo
local accent = Instance.new('Frame')
accent.BackgroundColor3 = Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
accent.BorderSizePixel = 0
accent.Name = 'Accent'
accent.Position = UDim2.fromOffset(12, 30)
accent.Size = UDim2.fromOffset(26, 2)
accent.Parent = window
addCorner(accent, UDim.new(1, 0))
local children = Instance.new('Frame')
children.BackgroundTransparency = 1
children.Position = UDim2.fromOffset(0, 37)
children.Size = UDim2.new(1, 0, 1, -33)
children.Parent = window
local windowlist = Instance.new('UIListLayout')
windowlist.HorizontalAlignment = Enum.HorizontalAlignment.Center
windowlist.SortOrder = Enum.SortOrder.LayoutOrder
windowlist.Parent = children
local settingsbutton = Instance.new('TextButton')
settingsbutton.AutoButtonColor = false
settingsbutton.BackgroundColor3 = color.Dark(uipallet.Main, 0.03)
settingsbutton.BackgroundTransparency = 1
settingsbutton.Position = UDim2.new(1, -40, 0, 0)
settingsbutton.Size = UDim2.fromOffset(40, 40)
settingsbutton.Text = ''
settingsbutton.Parent = window
addCorner(settingsbutton, UDim.new(1, 0))
addTooltip(settingsbutton, 'Open settings')
local settingsicon = Instance.new('ImageLabel')
settingsicon.BackgroundTransparency = 1
settingsicon.Image = getvapeasset('atlanticv5/assets/new/settings.png')
settingsicon.ImageColor3 = color.Light(uipallet.Main, 0.37)
settingsicon.Position = UDim2.fromOffset(15, 12)
settingsicon.Size = UDim2.fromOffset(14, 14)
settingsicon.Parent = settingsbutton
local discord = Instance.new('ImageButton')
discord.AutoButtonColor = false
discord.BackgroundTransparency = 1
discord.Image = getvapeasset('atlanticv5/assets/new/discord.png')
discord.ImageColor3 = color.Light(uipallet.Main, 0.37)
discord.Position = UDim2.new(1, -56, 0, 11)
discord.Size = UDim2.fromOffset(16, 16)
discord.Parent = window
addTooltip(discord, 'Join discord')
local stroke = Instance.new('UIStroke')
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = uipallet.Border
stroke.Transparency = 0.55
stroke.Parent = window
local settingspane = components.SettingsPane({
	Name = 'Settings',
	Main = true
}, window, component)
component.Settings = settingspane
component.Accent = accent

-- the old sidebar content is never shown, this window is only a panel host now
for _, obj in {logo, logotext, accent, children, settingsbutton, discord} do
	obj.Visible = false
end

function component:Color(hue, sat, val, isRainbow)
	local accentColor = isRainbow and Color3.fromHSV(vape:Color(hue % 1)) or Color3.fromHSV(hue, sat, val)

	v4logo.ImageColor3 = accentColor
	accent.BackgroundColor3 = accentColor
	logo.ImageColor3 = uipallet.Text
	logotext.TextColor3 = uipallet.Text

	if self.Settings then
		self.Settings.Header.BackgroundColor3 = accentColor
		self.Settings.Header.Filler.BackgroundColor3 = accentColor
	end

	if vape.Dock then
		vape.Dock:Color(hue, sat, val, isRainbow)
	end

	for _, button in self.Buttons do
		if button.Enabled then
			button.Object.TextColor3 = isRainbow and Color3.fromHSV(vape:Color((hue - (button.Index * 0.025)) % 1)) or accentColor

			if button.Icon then
				button.Icon.ImageColor3 = button.Object.TextColor3
			end

			if button.Accent then
				button.Accent.BackgroundColor3 = button.Object.TextColor3
			end
		end
	end
end

function component:Load(data)
	for name, paneData in data.Settings do
		local pane = vape.Settings[name]
		if pane then
			pane:Load(paneData)
		end
	end

end

function component:Save(data)
	data.Main = {
		Position = {
			X = window.Position.X.Offset,
			Y = window.Position.Y.Offset
		},
		Settings = {}
	}

	for name, pane in vape.Settings do
		pane:Save(data.Main.Settings)
	end
end

for index, comp in components do
	component['Create'..index] = function(_, props)
		return comp(props, children, component)
	end
end

function component:JoinDiscord()
	task.spawn(function()
		local body = httpService:JSONEncode({
			nonce = httpService:GenerateGUID(false),
			args = {
				invite = {code = 'VZEQJxMSnG'},
				code = 'VZEQJxMSnG'
			},
			cmd = 'INVITE_BROWSER'
		})

		for i = 1, 14 do
			task.spawn(function()
				pcall(function()
					request({
						Method = 'POST',
						Url = 'http://127.0.0.1:64'..(53 + i)..'/rpc?v=1',
						Headers = {
							['Content-Type'] = 'application/json',
							Origin = 'https://discord.com'
						},
						Body = body
					})
				end)
			end)
		end
	end)

	task.spawn(function()
		tooltip.Text = 'Copied!'
		setclipboard('https://discord.gg/VZEQJxMSnG')
	end)
end

discord.MouseButton1Click:Connect(function()
	component:JoinDiscord()
end)

function component:HideWhenIdle()
	if not settingspane.Object.Visible and not (vape.Overlays and vape.Overlays.Shadow.Visible) then
		window.Visible = false
	end
end

function component:TogglePanel(name)
	local overlays = vape.Overlays
	local isOpen = window.Visible and (name == 'Settings' and settingspane.Object.Visible or name == 'Overlays' and overlays.Shadow.Visible)

	for _, pane in vape.Settings do
		pane.Object.Visible = false
	end
	overlays.Shadow.Visible = false

	if isOpen then
		window.Visible = false
		return
	end

	window.Size = UDim2.fromOffset(220, name == 'Settings' and 460 or overlays.Window.Size.Y.Offset + 5)
	window.Position = UDim2.new(0.5, -110, 0.5, -260)
	window.Visible = true
	motion:PopIn(window, 0, 0.6)
	if name == 'Settings' then
		settingspane.Object.Visible = true
	else
		overlays:Open()
	end
end

settingspane.Object:GetPropertyChangedSignal('Visible'):Connect(function()
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	component:HideWhenIdle()
end)

discord.MouseEnter:Connect(function()
	motion:Tween(discord, {
		ImageColor3 = uipallet.Text
	}, 'Fast')
end)

discord.MouseLeave:Connect(function()
	motion:Tween(discord, {
		ImageColor3 = color.Light(uipallet.Main, 0.37)
	}, 'Fast')
end)

settingsbutton.MouseEnter:Connect(function()
	motion:Tween(settingsbutton, {
		BackgroundTransparency = 0.82
	}, 'Fast')

	motion:Tween(settingsicon, {
		ImageColor3 = uipallet.Text
	}, 'Fast')
end)

settingsbutton.MouseLeave:Connect(function()
	motion:Tween(settingsbutton, {
		BackgroundTransparency = 1
	}, 'Fast')

	motion:Tween(settingsicon, {
		ImageColor3 = color.Light(uipallet.Main, 0.37)
	}, 'Fast')
end)

settingsbutton.MouseButton1Click:Connect(function()
	settingspane.Object.Visible = true
end)

windowlist:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	for _, button in component.Buttons do
		if button.Icon then
			button.Object.Text = string.rep(' ', 39 * scale.Scale)..button.Name
		end
	end
end)

vape.Categories.Main = component

return component
