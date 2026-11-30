-- Configs page: create, load, overwrite, delete, export and import profiles.
local component = {
	Type = 'Configs'
}

local window = Instance.new('TextButton')
window.AutoButtonColor = false
window.BackgroundColor3 = uipallet.Main
window.Name = 'ConfigsWindow'
window.Position = UDim2.new(0.5, -160, 0.5, -230)
window.Size = UDim2.fromOffset(320, 432)
window.Text = ''
window.Visible = false
window.Parent = clickgui
addBlur(window)
addCorner(window, UDim.new(0, 14))
addDragHandler(window)
local stroke = Instance.new('UIStroke')
stroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
stroke.Color = uipallet.Border
stroke.Transparency = 0.55
stroke.Parent = window
local header, recolor = addHeader(window, 39)
component.Object = window

local profilePath = 'atlanticv5/profiles/'
local soft = color.Light(uipallet.Main, 0.05)

local function accent()
	return Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
end

local function notify(text, kind)
	vape:CreateNotification('Configs', text, 6, kind)
end

local function addLabel(parent, text, position, size, textSize)
	local label = Instance.new('TextLabel')
	label.AutoLocalize = false
	label.BackgroundTransparency = 1
	label.FontFace = uipallet.Font
	label.Position = position
	label.Size = size
	label.Text = text
	label.TextColor3 = uipallet.Text
	label.TextSize = textSize or 13
	label.TextWrapped = true
	label.TextXAlignment = Enum.TextXAlignment.Left
	label.Parent = parent

	return label
end

local function addButton(parent, text, position, size, onClick)
	local button = Instance.new('TextButton')
	button.AutoButtonColor = false
	button.AutoLocalize = false
	button.BackgroundColor3 = soft
	button.BorderSizePixel = 0
	button.FontFace = uipallet.Font
	button.Position = position
	button.Size = size
	button.Text = text
	button.TextColor3 = uipallet.Text
	button.TextSize = 12
	button.Parent = parent
	addCorner(button, UDim.new(0, 8))

	button.MouseEnter:Connect(function()
		button.BackgroundColor3 = color.Light(uipallet.Main, 0.1)
	end)

	button.MouseLeave:Connect(function()
		button.BackgroundColor3 = soft
	end)

	button.MouseButton1Click:Connect(function()
		if vape.ThreadFix then
			setthreadidentity(8)
		end
		motion:Pop(button, 0.95)
		onClick(button)
	end)

	return button
end

local function addBox(parent, placeholder, position, size)
	local box = Instance.new('TextBox')
	box.BackgroundColor3 = soft
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.ClipsDescendants = true
	box.FontFace = uipallet.Font
	box.PlaceholderColor3 = color.Light(uipallet.Main, 0.4)
	box.PlaceholderText = placeholder
	box.Position = position
	box.Size = size
	box.Text = ''
	box.TextColor3 = uipallet.Text
	box.TextSize = 12
	box.Parent = parent
	addCorner(box, UDim.new(0, 8))

	return box
end

addLabel(window, 'Configs', UDim2.fromOffset(16, 10), UDim2.fromOffset(200, 22), 15)
addButton(window, 'X', UDim2.new(1, -36, 0, 9), UDim2.fromOffset(24, 24), function()
	motion:Show(window, false)
end)
local currentLabel = addLabel(window, '', UDim2.fromOffset(16, 48), UDim2.new(1, -32, 0, 18))
local nameBox = addBox(window, 'Name of a new config', UDim2.fromOffset(14, 72), UDim2.fromOffset(212, 30))

local list = Instance.new('ScrollingFrame')
list.BackgroundTransparency = 1
list.BorderSizePixel = 0
list.CanvasSize = UDim2.new()
list.AutomaticCanvasSize = Enum.AutomaticSize.Y
list.Position = UDim2.fromOffset(14, 110)
list.ScrollBarThickness = 2
list.Size = UDim2.new(1, -28, 0, 182)
list.Parent = window
local layout = Instance.new('UIListLayout')
layout.Padding = UDim.new(0, 4)
layout.SortOrder = Enum.SortOrder.LayoutOrder
layout.Parent = list

local refresh

-- file names must stay simple, and a config name cannot be empty
local function cleanName(text)
	local name = text:gsub('[^%w _%-]', ''):sub(1, 24)
	while name:sub(1, 1) == ' ' do
		name = name:sub(2)
	end
	while name:sub(-1) == ' ' do
		name = name:sub(1, -2)
	end

	return name
end

local function exists(name)
	return vape.Categories.Profiles:GetValue(name) ~= nil
end

local function switchTo(name)
	if name ~= vape.Profile then
		-- saves the current settings, then loads the other file (created from them if missing)
		vape:Save(name)
		vape:Load(true)
		vape.Categories.Profiles:ChangeValue()
	end
	refresh()
end

local function newName()
	local name = cleanName(nameBox.Text)
	if name == '' then
		notify('Type a name first (letters and numbers)', 'alert')
	elseif exists(name) then
		notify('"'..name..'" already exists', 'alert')
	else
		return name
	end
end

local function overwrite(name)
	local previous = vape.Profile
	vape:Save()
	if name ~= previous then
		vape.Profile = name
		vape:Save()
		vape.Profile = previous
		vape:Save()
	end
	notify('Current settings saved in "'..name..'"')
end

local function remove(name)
	if name == vape.Profile then
		switchTo('default')
	end
	vape.Categories.Profiles:ChangeValue(name)
	vape:Save()
	refresh()
	notify('"'..name..'" deleted')
end

local function addRow(name, order)
	local active = name == vape.Profile
	local row = Instance.new('Frame')
	row.BackgroundColor3 = active and accent() or color.Light(uipallet.Main, 0.025)
	row.BackgroundTransparency = active and 0.8 or 0
	row.BorderSizePixel = 0
	row.LayoutOrder = order
	row.Size = UDim2.new(1, -4, 0, 34)
	row.Parent = list
	addCorner(row, UDim.new(0, 8))

	local select = Instance.new('TextButton')
	select.AutoLocalize = false
	select.BackgroundTransparency = 1
	select.FontFace = uipallet.Font
	select.Position = UDim2.fromOffset(10, 0)
	select.Size = UDim2.new(1, -128, 1, 0)
	select.Text = (active and '> ' or '')..name
	select.TextColor3 = uipallet.Text
	select.TextSize = 13
	select.TextTruncate = Enum.TextTruncate.AtEnd
	select.TextXAlignment = Enum.TextXAlignment.Left
	select.Parent = row
	select.MouseButton1Click:Connect(function()
		if vape.ThreadFix then
			setthreadidentity(8)
		end
		switchTo(name)
		notify('"'..name..'" loaded')
	end)

	addButton(row, 'Save', UDim2.new(1, -116, 0, 5), UDim2.fromOffset(52, 24), function()
		overwrite(name)
	end)

	if name ~= 'default' then
		local armed = false
		addButton(row, 'Delete', UDim2.new(1, -60, 0, 5), UDim2.fromOffset(54, 24), function(button)
			-- a second click confirms
			if armed then
				remove(name)
				return
			end

			armed = true
			button.Text = 'Sure?'
			task.delay(3, function()
				armed = false
				if button.Parent then
					button.Text = 'Delete'
				end
			end)
		end)
	end
end

function refresh()
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	currentLabel.Text = 'Current config: '..vape.Profile
	recolor(accent())

	for _, child in list:GetChildren() do
		if child:IsA('Frame') then
			child:Destroy()
		end
	end

	for index, profile in vape.Categories.Profiles.List do
		addRow(profile.Name, index)
	end
end

addButton(window, 'Create', UDim2.fromOffset(232, 72), UDim2.fromOffset(74, 30), function()
	local name = newName()
	if name then
		vape.Categories.Profiles:ChangeValue(name)
		switchTo(name)
		nameBox.Text = ''
		notify('"'..name..'" created from your current settings')
	end
end)

local codeBox = addBox(window, 'Paste a config code here', UDim2.fromOffset(14, 300), UDim2.fromOffset(212, 30))

addButton(window, 'Import', UDim2.fromOffset(232, 300), UDim2.fromOffset(74, 30), function()
	local name = newName()
	if not name then return end

	local success, data = pcall(function()
		return httpService:JSONDecode(codeBox.Text)
	end)
	-- only accept the shape the loader expects, anything else could break it
	local valid = success and type(data) == 'table' and data.v == 1
	for _, section in {'Modules', 'Legit', 'Categories'} do
		valid = valid and type(data[section]) == 'table'
		if valid then
			for _, entry in data[section] do
				valid = valid and type(entry) == 'table'
			end
		end
	end

	if not valid then
		notify('This is not a config code', 'alert')
		return
	end

	writefile(profilePath..name..vape.Place..'.txt', codeBox.Text)
	vape.Categories.Profiles:ChangeValue(name)
	switchTo(name)
	codeBox.Text = ''
	nameBox.Text = ''
	notify('"'..name..'" imported')
end)

addButton(window, 'Copy the current config', UDim2.fromOffset(14, 338), UDim2.new(1, -28, 0, 30), function()
	vape:Save()
	local file = profilePath..vape.Profile..vape.Place..'.txt'

	if setclipboard and isfile(file) then
		setclipboard(readfile(file))
		notify('Config code copied, paste it to share it')
	else
		notify('Your executor cannot copy to the clipboard', 'alert')
	end
end)

local help = addLabel(window, 'Click a name to load it. Lobby and matches keep their own settings: copy a config in one and import it in the other. Only import codes from people you trust.', UDim2.fromOffset(16, 376), UDim2.new(1, -32, 0, 48), 11)
help.TextColor3 = color.Light(uipallet.Main, 0.45)

vape.Dock:Add('Configs', getvapeasset('atlanticv5/assets/new/edit.png'), UDim2.fromOffset(14, 14), function()
	if window.Visible and not window:GetAttribute('Closing') then
		motion:Show(window, false)
	else
		refresh()
		motion:Show(window, true)
	end
end, window)

return component
