local component = {
	Expanded = false,
	Name = props.Name,
	Type = 'Category'
}

local window = Instance.new('TextButton')
window.AutoButtonColor = false
window.BackgroundColor3 = uipallet.Main
window.Name = props.Name..'Category'
window.Position = UDim2.fromOffset(236, 60)
window.Size = UDim2.fromOffset(220, 41)
window.Text = ''
window.Visible = false
window.Parent = clickgui
addBlur(window)
addCorner(window, UDim.new(0, 14))
addDragHandler(window)
local sheen = Instance.new('UIGradient')
sheen.Color = ColorSequence.new(color.Light(uipallet.Main, 0.012), color.Dark(uipallet.Main, 0.012))
sheen.Rotation = 90
sheen.Parent = window
local header, recolor = addHeader(window, 39)
local accent = Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
local muted = color.Light(uipallet.Main, 0.45)
local icon = Instance.new('ImageLabel')
icon.BackgroundTransparency = 1
icon.Image = props.Icon
icon.ImageColor3 = accent
icon.Position = UDim2.fromOffset(12, (icon.Size.X.Offset > 20 and 14 or 13))
icon.Size = props.Size
icon.Parent = window
local title = Instance.new('TextLabel')
title.BackgroundTransparency = 1
title.FontFace = uipallet.Font
title.Size = UDim2.new(1, -(props.Size.X.Offset > 18 and 40 or 33), 0, 41)
title.Position = UDim2.fromOffset(math.abs(title.Size.X.Offset), 0)
title.Text = props.Name
title.TextColor3 = uipallet.Text
title.TextSize = 13
title.TextXAlignment = Enum.TextXAlignment.Left
title.Parent = window
local pencilbutton = Instance.new('TextButton')
pencilbutton.BackgroundTransparency = 1
pencilbutton.Position = UDim2.new(1, -49, 0, 0)
pencilbutton.Size = UDim2.fromOffset(20, 40)
pencilbutton.Text = ''
pencilbutton.Visible = false
pencilbutton.Parent = window
addTooltip(pencilbutton, 'Edit hidden modules')
local pencil = Instance.new('ImageLabel')
pencil.BackgroundTransparency = 1
pencil.Image = getvapeasset('atlanticv5/assets/new/editlarge.png')
pencil.ImageColor3 = muted
pencil.Size = UDim2.fromOffset(12, 12)
pencil.Position = UDim2.fromOffset(4, 14)
pencil.Parent = pencilbutton
local arrowbutton = Instance.new('TextButton')
arrowbutton.BackgroundTransparency = 1
arrowbutton.Position = UDim2.new(1, -29, 0, 0)
arrowbutton.Size = UDim2.fromOffset(27, 40)
arrowbutton.Text = ''
arrowbutton.Parent = window
local arrow = Instance.new('ImageLabel')
arrow.BackgroundTransparency = 1
arrow.Image = getvapeasset('atlanticv5/assets/new/downexpand.png')
arrow.ImageColor3 = muted
arrow.Size = UDim2.fromOffset(9, 4)
arrow.Position = UDim2.fromOffset(9, 18)
arrow.Rotation = 180
arrow.Parent = arrowbutton
local done = Instance.new('TextButton')
done.BackgroundTransparency = 1
done.FontFace = uipallet.Font
done.Position = UDim2.new(1, -73, 0, 0)
done.Size = UDim2.fromOffset(42, 40)
done.Text = 'DONE'
done.TextColor3 = muted
done.TextSize = 12
done.Visible = false
done.Parent = window
component.Done = done
local count = Instance.new('TextLabel')
count.BackgroundColor3 = accent
count.BackgroundTransparency = 0.86
count.FontFace = uipallet.Font
count.Name = 'Count'
count.Position = UDim2.new(1, -112, 0, 12)
count.Size = UDim2.fromOffset(36, 18)
count.Text = '0/0'
count.TextColor3 = accent
count.TextSize = 11
count.Parent = window
addCorner(count, UDim.new(1, 0))
local children = Instance.new('ScrollingFrame')
children.BackgroundTransparency = 1
children.BorderSizePixel = 0
children.CanvasSize = UDim2.new()
children.Name = 'Children'
children.Position = UDim2.fromOffset(0, 45)
children.ScrollBarThickness = 2
children.ScrollBarImageTransparency = 0.75
children.Size = UDim2.new(1, 0, 1, -49)
children.Visible = false
children.Parent = window
local divider = Instance.new('Frame')
divider.BackgroundColor3 = Color3.new(1, 1, 1)
divider.BackgroundTransparency = 0.928
divider.BorderSizePixel = 0
divider.Position = UDim2.fromOffset(0, 37)
divider.Size = UDim2.new(1, 0, 0, 1)
divider.Visible = false
divider.Parent = window
local stroke = Instance.new('UIStroke')
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = uipallet.Border
stroke.Transparency = 0.55
stroke.Parent = window
local windowlist = Instance.new('UIListLayout')
windowlist.HorizontalAlignment = Enum.HorizontalAlignment.Center
windowlist.Padding = UDim.new(0, 3)
windowlist.SortOrder = Enum.SortOrder.LayoutOrder
windowlist.Parent = children

function component:UpdateCount()
	local enabled, total = 0, 0
	for _, module in vape.Modules do
		if module.Category == props.Name then
			total += 1
			enabled += module.Enabled and 1 or 0
		end
	end

	local text = enabled..'/'..total
	if count.Text ~= text then
		count.Text = text
		motion:Pop(count, 1.35)
	end
end

function component:Style(accentColor)
	local glass = vape.Glass == true
	local white = Color3.new(1, 1, 1)
	accentColor = accentColor or Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)

	paintGlass(window)
	title.TextColor3 = glass and white or uipallet.Text
	title.TextStrokeTransparency = glass and 0.6 or 1
	icon.ImageColor3 = glass and white or accentColor
	count.BackgroundColor3 = glass and white or accentColor
	count.TextColor3 = glass and white or accentColor
	count.TextStrokeTransparency = glass and 0.6 or 1
	arrow.ImageColor3 = glass and white or muted
	pencil.ImageColor3 = glass and white or muted
	done.TextColor3 = glass and white or muted
end

function component:Color(hue, sat, val, isRainbow)
	local accent = isRainbow and Color3.fromHSV(vape:Color(hue % 1)) or Color3.fromHSV(hue, sat, val)
	recolor(accent)
	self:Style(accent)
	divider.BackgroundColor3 = isRainbow and Color3.fromHSV(vape:Color(hue % 1)) or Color3.fromHSV(hue, sat, val)
	divider.BackgroundTransparency = 0.7
end

local function expandedHeight()
	return math.min(51 + windowlist.AbsoluteContentSize.Y / scale.Scale, 601)
end

function component:Expand()
	self.Expanded = not self.Expanded
	children.Visible = self.Expanded
	if self.Expanded then
		motion:Cascade(children)
	end
	divider.Visible = children.CanvasPosition.Y > 10 and children.Visible
	motion:Tween(window, {
		Size = UDim2.fromOffset(220, self.Expanded and expandedHeight() or 41)
	}, 'Smooth')
	motion:Tween(arrow, {
		Rotation = self.Expanded and 0 or 180
	}, 'Spring')
end

function component:Load(data)
	if data.Enabled then
		self.Button:Toggle()
	end

	if data.Expanded then
		self:Expand()
	end

	if data.Position then
		window.Position = UDim2.fromOffset(data.Position.X, data.Position.Y)
	end
end

function component:Save(data)
	data[props.Name] = {
		Enabled = self.Button.Enabled,
		Expanded = self.Expanded,
		Position = {
			X = window.Position.X.Offset,
			Y = window.Position.Y.Offset
		}
	}
end

for index, comp in components do
	component['Create'..index] = function(_, props)
		return comp(props, children, component)
	end
end

arrowbutton.MouseButton1Click:Connect(function()
	component:Expand()
end)

arrowbutton.MouseButton2Click:Connect(function()
	component:Expand()
end)

arrowbutton.MouseEnter:Connect(function()
	arrow.ImageTransparency = 0.35
end)

arrowbutton.MouseLeave:Connect(function()
	arrow.ImageTransparency = 0
end)

done.MouseButton1Click:Connect(function()
	vape.EditGUI = false
	pencilbutton.Visible = true

	for _, category in vape.Categories do
		if category.Type == 'Category' then
			category.Done.Visible = false
		end
	end

	for _, module in vape.Modules do
		module.Object.Visible = module.Visible
		module.Object.Text = string.rep(' ', 12)..module.Name
		module.Edit.Visible = false
	end
end)

done.MouseEnter:Connect(function()
	done.TextTransparency = 0.35
end)

done.MouseLeave:Connect(function()
	done.TextTransparency = 0
end)

pencilbutton.MouseButton1Click:Connect(function()
	vape.EditGUI = true
	pencilbutton.Visible = false

	for _, category in vape.Categories do
		if category.Type == 'Category' then
			category.Done.Visible = true
		end
	end

	for _, module in vape.Modules do
		module.Object.Visible = true
		module.Object.Text = string.rep(' ', 50)..module.Name
		module.Edit.Visible = true
	end
end)

pencilbutton.MouseButton2Click:Connect(function()
	component:Expand()
end)

pencilbutton.MouseEnter:Connect(function()
	pencil.ImageTransparency = 0.35
end)

pencilbutton.MouseLeave:Connect(function()
	pencil.ImageTransparency = 0
end)

window.MouseEnter:Connect(function()
	pencilbutton.Visible = not vape.EditGUI
end)

window.MouseLeave:Connect(function()
	pencilbutton.Visible = false
end)

window.InputBegan:Connect(function(input)
	if input.Position.Y < window.AbsolutePosition.Y + 41 and input.UserInputType == Enum.UserInputType.MouseButton2 then
		component:Expand()
	end
end)

children:GetPropertyChangedSignal('CanvasPosition'):Connect(function()
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	divider.Visible = children.CanvasPosition.Y > 10 and children.Visible
end)

windowlist:GetPropertyChangedSignal('AbsoluteContentSize'):Connect(function()
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	children.CanvasSize = UDim2.fromOffset(0, windowlist.AbsoluteContentSize.Y / scale.Scale)
	if component.Expanded then
		motion:Tween(window, {
			Size = UDim2.fromOffset(220, expandedHeight())
		}, 'Smooth')
	end
end)

component.Button = vape.Categories.Main:CreateGUIButton({
	Name = props.Name,
	Icon = props.Icon,
	Size = props.Size,
	Window = window
})

component.Object = window
vape.Categories[props.Name] = component
component:Style()

return component