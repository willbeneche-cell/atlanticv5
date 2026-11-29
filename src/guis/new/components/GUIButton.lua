local component = {
	Enabled = false,
	Index = getTableSize(api.Buttons),
	Name = props.Name
}

local button = Instance.new('TextButton')
button.AutoButtonColor = false
button.BackgroundColor3 = uipallet.Main
button.BorderSizePixel = 0
button.FontFace = uipallet.Font
button.Name = props.Name
button.Size = UDim2.fromOffset(220, 40)
button.Text = (props.Icon and string.rep(' ', 39) or props.Window and string.rep(' ', 17) or string.rep(' ', 10))..props.Name
button.TextColor3 = color.Dark(uipallet.Text, 0.16)
button.TextSize = 14
button.TextXAlignment = Enum.TextXAlignment.Left
button.Parent = children
component.Object = button

local accent = Instance.new('Frame')
accent.BackgroundColor3 = Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
accent.BackgroundTransparency = 1
accent.BorderSizePixel = 0
accent.Name = 'Accent'
accent.Position = UDim2.fromOffset(0, 10)
accent.Size = UDim2.fromOffset(2, 20)
accent.Parent = button
component.Accent = accent

local icon
if props.Icon then
	icon = Instance.new('ImageLabel')
	icon.BackgroundTransparency = 1
	icon.Image = props.Icon
	icon.ImageColor3 = color.Dark(uipallet.Text, 0.16)
	icon.Position = UDim2.fromOffset(16, 13)
	icon.Size = props.Size
	icon.Parent = button
	component.Icon = icon
end

if props.Name == 'Profiles' then
	local label = Instance.new('TextLabel')
	label.AnchorPoint = Vector2.new(1, 0)
	label.BackgroundColor3 = color.Light(uipallet.Main, 0.04)
	label.FontFace = uipallet.Font
	label.Position = UDim2.new(1, -36, 0, 8)
	label.Size = UDim2.fromOffset(53, 24)
	label.Text = 'default'
	label.TextColor3 = color.Dark(uipallet.Text, 0.29)
	label.TextSize = 12
	label.Parent = button
	addCorner(label)
	vape.ProfileLabel = label
end

local arrow = Instance.new('ImageLabel')
arrow.BackgroundTransparency = 1
arrow.Image = getvapeasset('atlanticv5/assets/new/expandarrow.png')
arrow.ImageColor3 = color.Light(uipallet.Main, 0.37)
arrow.Name = 'Arrow'
arrow.Position = UDim2.new(1, -20, 0, 16)
arrow.Size = UDim2.fromOffset(4, 8)
arrow.Parent = button

function component:Destroy()
	button:Destroy()
	button:ClearAllChildren()
end

function component:Toggle()
	if props.Window then
		self.Enabled = not self.Enabled
		motion:Tween(arrow, {
			Position = UDim2.new(1, self.Enabled and -14 or -20, 0, 16)
		}, 'Spring')

		motion:Tween(accent, {
			BackgroundTransparency = self.Enabled and 0 or 1
		}, 'Fast')

		button.TextColor3 = self.Enabled and Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value) or uipallet.Text
		if icon then
			icon.ImageColor3 = button.TextColor3
		end

		button.BackgroundColor3 = color.Light(uipallet.Main, 0.02)
		motion:Show(props.Window, self.Enabled)
	else
		motion:Pop(button, 0.985)
		props.Function()
	end
end

button.MouseEnter:Connect(function()
	if not component.Enabled then
		motion:Tween(button, {
			TextColor3 = uipallet.Text,
			BackgroundColor3 = color.Light(uipallet.Main, 0.012)
		}, 'Fast')

		if icon then
			motion:Tween(icon, {
				ImageColor3 = uipallet.Text
			}, 'Fast')
		end
	end
end)

button.MouseLeave:Connect(function()
	if not component.Enabled then
		motion:Tween(button, {
			TextColor3 = color.Dark(uipallet.Text, 0.16),
			BackgroundColor3 = uipallet.Main
		}, 'Fast')

		if icon then
			motion:Tween(icon, {
				ImageColor3 = color.Dark(uipallet.Text, 0.16)
			}, 'Fast')
		end
	end
end)

button.MouseButton1Click:Connect(function()
	component:Toggle()
end)

if props.Window and vape.Dock then
	vape.Dock:Add(props.Name, props.DockIcon or props.Icon, props.DockSize or props.Size, function()
		-- the search bar can reveal a window without toggling its button
		if props.Window.Visible and not component.Enabled and not props.Window:GetAttribute('Closing') then
			props.Window.Visible = false
		else
			component:Toggle()
		end
	end, props.Window)
end

api.Buttons[props.Name] = component

return component
