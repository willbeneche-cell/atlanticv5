-- Bottom navigation bar. It is only a view over the existing sidebar buttons, so
-- profiles and the module API are untouched. Not stored in vape.Categories.
local component = {
	Items = {},
	Type = 'Dock'
}

local accent = Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
local accentText = vape:TextColor(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)

local dock = Instance.new('Frame')
dock.AnchorPoint = Vector2.new(0.5, 1)
dock.BackgroundColor3 = uipallet.Main
dock.Name = 'Dock'
dock.Position = UDim2.new(0.5, 0, 1, -48)
dock.Size = UDim2.fromOffset(70, 68)
dock.Parent = clickgui
component.Object = dock
addBlur(dock)
addCorner(dock, UDim.new(0, 18))
local stroke = Instance.new('UIStroke')
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = uipallet.Border
stroke.Transparency = 0.4
stroke.Parent = dock
local holder = Instance.new('ScrollingFrame')
holder.BackgroundTransparency = 1
holder.BorderSizePixel = 0
holder.CanvasSize = UDim2.new()
holder.Position = UDim2.fromOffset(6, 0)
holder.ScrollBarThickness = 0
holder.ScrollingDirection = Enum.ScrollingDirection.X
holder.Size = UDim2.new(1, -12, 1, 0)
holder.Parent = dock
local list = Instance.new('UIListLayout')
list.FillDirection = Enum.FillDirection.Horizontal
list.Padding = UDim.new(0, 4)
list.SortOrder = Enum.SortOrder.LayoutOrder
list.VerticalAlignment = Enum.VerticalAlignment.Center
list.Parent = holder

local logo = Instance.new('ImageLabel')
logo.BackgroundTransparency = 1
logo.Image = ''
logo.LayoutOrder = 0
logo.Size = UDim2.fromOffset(110, 52)
logo.Parent = holder
local logoimage = Instance.new('ImageLabel')
logoimage.AnchorPoint = Vector2.new(0.5, 0.5)
logoimage.BackgroundTransparency = 1
logoimage.Image = getvapeasset('atlanticv5/assets/new/atlanticmini.png')
logoimage.ImageColor3 = uipallet.Text
logoimage.Position = UDim2.fromScale(0.5, 0.5)
logoimage.Size = UDim2.fromOffset(98, 10)
logoimage.Parent = logo
local logotext = Instance.new('TextLabel')
logotext.BackgroundTransparency = 1
logotext.FontFace = uipallet.FontBoldItalic
logotext.Size = UDim2.fromScale(1, 1)
logotext.Text = 'ATLANTIC V5'
logotext.TextColor3 = uipallet.Text
logotext.TextSize = 14
logotext.Visible = logoimage.Image == ''
logotext.Parent = logo

local separators = {}

local function addSeparator(order)
	local separator = Instance.new('Frame')
	separator.BackgroundColor3 = color.Light(uipallet.Main, 0.1)
	separator.BorderSizePixel = 0
	separator.LayoutOrder = order
	separator.Size = UDim2.fromOffset(1, 28)
	separator.Parent = holder
	table.insert(separators, separator)
end
addSeparator(200)
addSeparator(300)

local orders = {
	Friends = 210,
	Profiles = 211,
	Targets = 212,
	Overlays = 310,
	Search = 311,
	Settings = 312,
	Discord = 313
}
local added = 0

local function refresh(item)
	local active = item.Window ~= nil and item.Window.Visible and not item.Window:GetAttribute('Closing')
	local labelled = active or item.Hover or item.Icon.Image == ''
	local foreground = active and accentText or vape.Glass and Color3.new(1, 1, 1) or color.Dark(uipallet.Text, 0.1)

	item.Dot.BackgroundColor3 = accent
	item.Dot.Visible = active
	item.Label.TextColor3 = foreground
	item.Label.Visible = labelled
	motion:Tween(item.Object, {
		BackgroundColor3 = active and accent or color.Light(uipallet.Main, 0.07),
		BackgroundTransparency = active and 0 or item.Hover and 0.2 or 1
	}, 'Fast')
	motion:Tween(item.Icon, {
		ImageColor3 = foreground,
		Position = UDim2.new(0.5, 0, 0.5, labelled and -7 or 0)
	}, 'Fast')
end

-- hovered icon grows, its neighbours follow
local function magnify(hovered)
	local order = table.clone(component.Items)
	table.sort(order, function(a, b)
		return a.Object.LayoutOrder < b.Object.LayoutOrder
	end)
	local center = table.find(order, hovered)

	for index, item in order do
		local distance = center and math.abs(index - center)
		motion:Tween(motion:ScaleOf(item.Object), {
			Scale = distance == 0 and 1.2 or distance == 1 and 1.08 or 1
		}, 'Spring')
	end
end

function component:Add(name, icon, iconSize, onClick, window)
	added += 1

	local button = Instance.new('TextButton')
	button.AutoButtonColor = false
	button.BackgroundTransparency = 1
	button.LayoutOrder = orders[name] or 100 + added
	button.Name = name
	button.Size = UDim2.fromOffset(54, 52)
	button.Text = ''
	button.Parent = holder
	addCorner(button, UDim.new(0, 12))
	local image = Instance.new('ImageLabel')
	image.AnchorPoint = Vector2.new(0.5, 0.5)
	image.BackgroundTransparency = 1
	image.Image = icon or ''
	image.Position = UDim2.fromScale(0.5, 0.5)
	local size = iconSize or UDim2.fromOffset(16, 16)
	image.Size = UDim2.fromOffset(size.X.Offset * 1.2, size.Y.Offset * 1.2)
	image.Parent = button
	local label = Instance.new('TextLabel')
	label.BackgroundTransparency = 1
	label.FontFace = uipallet.Font
	label.Position = UDim2.new(0, 0, 1, -16)
	label.Size = UDim2.new(1, 0, 0, 12)
	label.Text = name
	label.TextSize = 10
	label.TextTruncate = Enum.TextTruncate.AtEnd
	label.Parent = button
	local dot = Instance.new('Frame')
	dot.AnchorPoint = Vector2.new(0.5, 0)
	dot.BorderSizePixel = 0
	dot.Position = UDim2.new(0.5, 0, 1, 2)
	dot.Size = UDim2.fromOffset(16, 2)
	dot.Parent = button
	addCorner(dot, UDim.new(1, 0))

	local item = {
		Dot = dot,
		Icon = image,
		Label = label,
		Object = button,
		Window = window
	}
	table.insert(self.Items, item)

	button.MouseEnter:Connect(function()
		item.Hover = true
		refresh(item)
		magnify(item)
	end)

	button.MouseLeave:Connect(function()
		item.Hover = false
		refresh(item)
		magnify(nil)
	end)

	button.MouseButton1Click:Connect(function()
		motion:Pop(button, 0.88)
		onClick()
	end)

	if window then
		window:GetPropertyChangedSignal('Visible'):Connect(function()
			if vape.ThreadFix then
				setthreadidentity(8)
			end

			refresh(item)
		end)

		window:GetAttributeChangedSignal('Closing'):Connect(function()
			if vape.ThreadFix then
				setthreadidentity(8)
			end

			refresh(item)
		end)

		window.Destroying:Once(function()
			local index = table.find(self.Items, item)
			if index then
				table.remove(self.Items, index)
				button:Destroy()
			end
		end)
	end

	refresh(item)

	return button
end

function component:Style()
	local glass = vape.Glass == true
	local white = Color3.new(1, 1, 1)

	paintGlass(dock)
	logoimage.ImageColor3 = glass and white or uipallet.Text
	logotext.TextColor3 = glass and white or uipallet.Text
	for _, separator in separators do
		separator.BackgroundColor3 = glass and white or color.Light(uipallet.Main, 0.1)
	end

	for _, item in self.Items do
		refresh(item)
	end
end

function component:Color(hue, sat, val, isRainbow)
	accent = isRainbow and Color3.fromHSV(vape:Color(hue % 1)) or Color3.fromHSV(hue, sat, val)
	accentText = isRainbow and Color3.new(0.19, 0.19, 0.19) or vape:TextColor(hue, sat, val)

	for _, item in self.Items do
		refresh(item)
	end
end

component:Add('Overlays', getvapeasset('atlanticv5/assets/new/overlays.png'), UDim2.fromOffset(18, 18), function()
	vape.Categories.Main:TogglePanel('Overlays')
end)
component:Add('Search', getvapeasset('atlanticv5/assets/new/search.png'), UDim2.fromOffset(14, 14), function()
	local box = vape.SearchBar and vape.SearchBar.Object:FindFirstChildOfClass('TextBox')
	if box then
		box:CaptureFocus()
	end
end)
component:Add('Settings', getvapeasset('atlanticv5/assets/new/settings.png'), UDim2.fromOffset(15, 15), function()
	vape.Categories.Main:TogglePanel('Settings')
end)
component:Add('Discord', getvapeasset('atlanticv5/assets/new/discord.png'), UDim2.fromOffset(16, 16), function()
	vape.Categories.Main:JoinDiscord()
end)

local function resize()
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	local content = list.AbsoluteContentSize.X / scale.Scale
	local available = clickgui.AbsoluteSize.X / scale.Scale - 12

	holder.CanvasSize = UDim2.fromOffset(content, 0)
	dock.Size = UDim2.fromOffset(available > 0 and math.min(content + 12, available) or content + 12, 68)
end

list:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(resize)
clickgui:GetPropertyChangedSignal('AbsoluteSize'):Connect(resize)
resize()
component:Style()

return component
