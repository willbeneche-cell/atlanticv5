local vape = {
	ActiveBinds = {},
	Categories = {},
	GUIColor = {
		Hue = 0.46,
		Sat = 0.96,
		Value = 0.52
	},
	HeldKeybinds = {},
	Loaded = false,
	Libraries = {},
	Modules = {},
	Place = game.PlaceId,
	Profile = 'default',
	RainbowSliders = {},
	Settings = {},
	SettingToggleNotifications = {},
	ThreadFix = setthreadidentity and true or false,
	ToggleNotifications = {},
	Version = '5.0.0',
	Windows = {}
}

local run = function(func)
	func()
end
local cloneref = cloneref or function(obj)
	return obj
end
local tweenService = cloneref(game:GetService('TweenService'))
local inputService = cloneref(game:GetService('UserInputService'))
local textService = cloneref(game:GetService('TextService'))
local guiService = cloneref(game:GetService('GuiService'))
local runService = cloneref(game:GetService('RunService'))
local httpService = cloneref(game:GetService('HttpService'))
local playersService = cloneref(game:GetService('Players'))

local fontsize = Instance.new('GetTextBoundsParams')
fontsize.Width = math.huge
local notifications
local getvapeasset
local components
local clickgui
local scaledgui
local toolblur
local tooltip
local TextGUI
local scale = {Scale = 1}
local gui

local isfile = isfile or function(file)
	local success, data = pcall(function()
		return readfile(file)
	end)

	return success and data ~= nil and data ~= ''
end

local function loadJson(path)
	local success, data = pcall(function()
		return httpService:JSONDecode(readfile(path))
	end)

	return success and type(data) == 'table' and data or nil
end

--Libraries

local function addBlur(parent, notif, old)
	local blur
	if old then
		blur = Instance.new('ImageLabel')
		blur.Name = 'Blur'
		blur.Size = UDim2.new(1, 89, 1, 52)
		blur.Position = UDim2.fromOffset(-48, -31)
		blur.BackgroundTransparency = 1
		blur.Image = getvapeasset('atlanticv5/assets/new/'..(notif and 'blurnoti' or 'blur')..'.png')
		blur.ScaleType = Enum.ScaleType.Slice
		blur.SliceCenter = Rect.new(52, 31, 261, 502)
		blur.Parent = parent
	else
		blur = Instance.new('UIShadow')
		blur.BlurRadius = UDim.new(0, 13)
		blur.Transparency = 0.25
		blur.Parent = parent
	end

	return blur
end

local function addCorner(parent, radius)
	local corner = Instance.new('UICorner')
	corner.CornerRadius = radius or uipallet.Corner
	corner.Parent = parent

	return corner
end

-- thin gradient line under a window title
local function addHeader(parent, y)
	local line = Instance.new('Frame')
	line.BackgroundColor3 = Color3.new(1, 1, 1)
	line.BorderSizePixel = 0
	line.Name = 'Header'
	line.Position = UDim2.fromOffset(14, y)
	line.Size = UDim2.new(1, -28, 0, 2)
	line.Parent = parent
	local gradient = Instance.new('UIGradient')
	gradient.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.6, 0),
		NumberSequenceKeypoint.new(1, 1)
	})
	gradient.Parent = line

	local function recolor(accent)
		line.Size = UDim2.new(1, -28, 0, vape.Xmas and 3 or 2)

		if vape.Xmas then
			local keypoints = {}
			for index = 0, 7 do
				local stripe = index % 2 == 1 and Color3.new(1, 1, 1) or index % 4 == 0 and Color3.fromRGB(200, 32, 47) or Color3.fromRGB(17, 138, 85)
				table.insert(keypoints, ColorSequenceKeypoint.new(index / 8, stripe))
				table.insert(keypoints, ColorSequenceKeypoint.new((index + 1) / 8 - (index < 7 and 0.001 or 0), stripe))
			end
			gradient.Color = ColorSequence.new(keypoints)
		else
			gradient.Color = ColorSequence.new(accent, accent:Lerp(Color3.fromRGB(56, 199, 232), 0.8))
		end
	end
	recolor(Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value))

	return line, recolor
end

-- Glass: a very see-through pane with a diagonal light falloff and a bright edge.
-- The drop shadow is hidden because it shows through and turns the glass grey.
local function paintGlass(obj)
	local glass = vape.Glass == true
	obj.BackgroundTransparency = glass and 0.66 or 0

	local shadow = obj:FindFirstChildOfClass('UIShadow')
	if shadow then
		shadow.Transparency = glass and 1 or 0.25
	end

	local stroke = obj:FindFirstChildOfClass('UIStroke')
	if stroke then
		if stroke:GetAttribute('BaseTransparency') == nil then
			stroke:SetAttribute('BaseTransparency', stroke.Transparency)
			stroke:SetAttribute('BaseColor', stroke.Color)
		end

		stroke.Color = glass and Color3.new(1, 1, 1) or stroke:GetAttribute('BaseColor')
		stroke.Transparency = glass and 0.3 or stroke:GetAttribute('BaseTransparency')
	end

	local gradient = obj:FindFirstChildOfClass('UIGradient')
	if not gradient then
		gradient = Instance.new('UIGradient')
		gradient.Rotation = 90
		gradient.Parent = obj
	end
	gradient.Transparency = NumberSequence.new(0, glass and 0.6 or 0)
end

function vape:SetGlass(enabled)
	self.Glass = enabled

	for _, module in self.Modules do
		if module.Style then
			module:Style()
			module:StyleSwitch()
		end
	end

	for _, category in self.Categories do
		if category.Style then
			category:Style()
		end
	end

	if self.Dock then
		self.Dock:Style()
	end

	if self.SearchBar then
		self.SearchBar:Style()
	end
end

local function addCloseButton(parent, mini, offset)
	local close = Instance.new('ImageButton')
	close.AutoButtonColor = false
	close.BackgroundColor3 = uipallet.Text
	close.BackgroundTransparency = 1
	close.Image = getvapeasset('atlanticv5/assets/new/'..(mini and 'closemini' or 'close')..'.png')
	close.ImageColor3 = color.Light(uipallet.Text, 0.2)
	close.ImageTransparency = 0.5
	close.Name = 'Close'
	close.Position = offset or (mini and UDim2.new(1, -28, 0, 11) or UDim2.new(1, -35, 0, 9))
	close.Size = mini and UDim2.fromOffset(20, 20) or UDim2.fromOffset(24, 24)
	close.Parent = parent
	addCorner(close, UDim.new(1, 0))

	close.MouseEnter:Connect(function()
		close.ImageTransparency = 0.3
		motion:Tween(close, {
			BackgroundTransparency = 0.75
		}, 'Fast')
	end)

	close.MouseLeave:Connect(function()
		close.ImageTransparency = 0.5
		motion:Tween(close, {
			BackgroundTransparency = 1
		}, 'Fast')
	end)

	return close
end

local function addDragHandler(gui, window)
	gui.InputBegan:Connect(function(input)
		if window and not window.Visible then return end

		if
			(input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch)
			and (input.Position.Y - gui.AbsolutePosition.Y < 40 or window)
		then
			local dragPosition = Vector2.new(
				gui.AbsolutePosition.X - input.Position.X,
				gui.AbsolutePosition.Y - input.Position.Y + guiService:GetGuiInset().Y
			) / scale.Scale

			local lift = gui.Parent == clickgui and motion:ScaleOf(gui)
			if lift then
				motion:Tween(lift, {Scale = 1.03}, 'Fast')
			end

			local releaseConnection
			local moveConnection = inputService.InputChanged:Connect(function(newInput)
				if newInput.UserInputType == (input.UserInputType == Enum.UserInputType.MouseButton1 and Enum.UserInputType.MouseMovement or Enum.UserInputType.Touch) then
					local position = newInput.Position
					if inputService:IsKeyDown(Enum.KeyCode.LeftShift) then
						dragPosition = (dragPosition // 3) * 3
						position = (position // 3) * 3
					end

					gui.Position = UDim2.fromOffset((position.X / scale.Scale) + dragPosition.X, (position.Y / scale.Scale) + dragPosition.Y)
				end
			end)

			releaseConnection = input.Changed:Connect(function()
				if input.UserInputState == Enum.UserInputState.End then
					moveConnection:Disconnect()
					releaseConnection:Disconnect()

					if lift then
						motion:Tween(lift, {Scale = 1}, 'Spring')
					end
				end
			end)
		end
	end)
end

local function addMaid(obj)
	obj.Connections = {}

	function obj:Clean(callback)
		if typeof(callback) == 'Instance' then
			table.insert(self.Connections, {
				Disconnect = function()
					callback:ClearAllChildren()
					callback:Destroy()
				end
			})
		elseif type(callback) == 'thread' then
			table.insert(self.Connections, {
				Disconnect = function()
					if coroutine.status(callback) ~= 'dead' then
						task.cancel(callback)
					end
				end
			})
		elseif type(callback) == 'function' then
			table.insert(self.Connections, {
				Disconnect = callback
			})
		else
			table.insert(self.Connections, callback)
		end
	end
end

local function addTooltip(gui, text, customText, visCheck)
	if not text then return end

	local function tooltipMoved(x, y)
		if visCheck and visCheck() then
			return
		end

		local isRight = x + 16 + tooltip.Size.X.Offset > (scale.Scale * 1920)
		tooltip.Position = UDim2.fromOffset(
			(isRight and x - (tooltip.Size.X.Offset * scale.Scale) - 16 or x + 16) / scale.Scale,
			((y + 11) - (tooltip.Size.Y.Offset / 2)) / scale.Scale
		)

		tooltip.Visible = toolblur.Enabled
	end

	local function callback()
		local newText = customText()
		tooltip.Text = newText
		local tooltipSize = getfontbounds(tooltip.ContentText, tooltip.TextSize, uipallet.Font)
		tooltip.Size = UDim2.fromOffset(tooltipSize.X + 10, tooltipSize.Y + 10)
	end

	gui.MouseEnter:Connect(function(x, y)
		if visCheck and visCheck() then
			return
		end

		tooltip.Text = text
		local tooltipSize = getfontbounds(tooltip.ContentText, tooltip.TextSize, uipallet.Font)
		tooltip.Size = UDim2.fromOffset(tooltipSize.X + 10, tooltipSize.Y + 10)
		tooltipMoved(x, y)

		if customText then
			vape.CurrentTooltip = callback
			callback()
		end
	end)
	gui.MouseMoved:Connect(tooltipMoved)
	gui.MouseLeave:Connect(function()
		if visCheck and visCheck() then
			return
		end

		tooltip.Visible = false
		vape.CurrentTooltip = nil
	end)
end

local function createSignal()
	local signal = {
		Connections = {}
	}

	function signal:Connect(callback)
		table.insert(self.Connections, callback)

		return {
			Disconnect = function()
				local index = table.find(signal.Connections, callback)
				if index then
					table.remove(signal.Connections, index)
				end
			end
		}
	end

	function signal:Fire(...)
		for _, callback in self.Connections do
			task.spawn(callback, ...)
		end
	end

	return signal
end

local function checkKeybinds(compare, target, key)
	if type(target) == 'table' then
		if table.find(target, key) then
			for _, key in target do
				if not table.find(compare, key) then
					return false
				end
			end

			return true
		end
	end

	return false
end

local function getPlayerFromText(text)
	if text ~= '' then
		for _, plr in playersService:GetPlayers() do
			if plr.Name:sub(1, #text):lower() == text:lower() then
				return plr.Name
			end
		end
	end
end

local function getTableSize(dict)
	local size = 0
	for _ in dict do
		size += 1
	end

	return size
end

local function loopClean(obj)
	for index, value in obj do
		if type(value) == 'table' then
			loopClean(value)
		end

		obj[index] = nil
	end
end

local function randomString()
	local array = {}
	for i = 1, math.random(10, 100) do
		array[i] = string.char(math.random(32, 126))
	end

	return table.concat(array)
end

local function removeTags(text)
	text = text:gsub('<br%s*/>', '\n')
	return text:gsub('<[^<>]->', '')
end

function vape:BlurCheck()
	if self.ThreadFix then
		setthreadidentity(8)
		runService:SetRobloxGuiFocused((clickgui.Visible or guiService:GetErrorType() ~= Enum.ConnectionError.OK) and self.Blur.Enabled)
	end
end

function vape:CreateCategory(props)
	return components.Category(props)
end

function vape:CreateCategoryList(props)
	return components.CategoryList(props)
end

function vape:CreateNotification(title, text, duration, type)
	if not self.Notifications.Enabled then
		return
	end

	task.delay(0, function()
		if self.ThreadFix then
			setthreadidentity(8)
		end

		local index = #notifications:GetChildren() + 1
		local notification = Instance.new('ImageLabel')
		notification.BackgroundTransparency = 1
		notification.Position = UDim2.new(1, 0, 1, -(29 + (78 * index)))
		notification.Image = getvapeasset('atlanticv5/assets/new/notification.png')
		notification.ScaleType = Enum.ScaleType.Slice
		notification.SliceCenter = Rect.new(7, 7, 9, 9)
		notification.ZIndex = 5
		notification.Parent = notifications
		addBlur(notification, true, true)
		local accentbar = Instance.new('Frame')
		accentbar.BackgroundColor3 =
			type == 'alert' and Color3.fromRGB(250, 50, 56)
			or type == 'warning' and Color3.fromRGB(236, 129, 44)
			or Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
		accentbar.BorderSizePixel = 0
		accentbar.Position = UDim2.new(0, 0, 0, 14)
		accentbar.Size = UDim2.new(0, 2, 1, -28)
		accentbar.ZIndex = 5
		accentbar.Parent = notification
		addCorner(accentbar, UDim.new(1, 0))
		local iconshadow = Instance.new('ImageLabel')
		iconshadow.BackgroundTransparency = 1
		iconshadow.Image = getvapeasset('atlanticv5/assets/new/noti_'..(type or 'info')..'.png')
		iconshadow.ImageColor3 = Color3.new()
		iconshadow.ImageTransparency = 0.5
		iconshadow.Position = UDim2.fromOffset(-5, -8)
		iconshadow.Size = UDim2.fromOffset(60, 60)
		iconshadow.ZIndex = 5
		iconshadow.Parent = notification
		local icon = iconshadow:Clone()
		icon.ImageColor3 = Color3.new(1, 1, 1)
		icon.ImageTransparency = 0
		icon.Position = UDim2.fromOffset(-1, -1)
		icon.Parent = iconshadow
		motion:Pop(iconshadow, 1.12, 'Spring')
		local label = Instance.new('TextLabel')
		label.AutoLocalize = false
		label.BackgroundTransparency = 1
		label.FontFace = uipallet.FontSemiBold
		label.Position = UDim2.fromOffset(46, 16)
		label.RichText = true
		label.Size = UDim2.new(1, -56, 0, 20)
		label.Text = "<stroke joins='round' thickness='0.3' transparency='0.5'>"..title..'</stroke>'
		label.TextColor3 = type == 'alert' and Color3.fromRGB(250, 50, 56) or Color3.new(1, 1, 1)
		label.TextSize = 14
		label.TextXAlignment = Enum.TextXAlignment.Left
		label.TextYAlignment = Enum.TextYAlignment.Top
		label.ZIndex = 5
		label.Parent = notification
		local textshadow = Instance.fromExisting(label)
		textshadow.FontFace = uipallet.Font
		textshadow.Position = UDim2.fromOffset(47, 44)
		textshadow.RichText = false
		textshadow.Text = removeTags(text)
		textshadow.TextColor3 = Color3.new()
		textshadow.TextTransparency = 0.5
		textshadow.Parent = notification
		notification.Size = UDim2.fromOffset(math.max(getfontbounds(textshadow.Text, 14, uipallet.Font).X + 80, 266), 75)
		local textlabel = Instance.fromExisting(textshadow)
		textlabel.Position = UDim2.fromOffset(-1, -1)
		textlabel.RichText = true
		textlabel.Text = text
		textlabel.TextColor3 = Color3.fromRGB(170, 170, 170)
		textlabel.TextTransparency = 0
		textlabel.Parent = textshadow
		local progress = Instance.new('Frame')
		progress.BackgroundColor3 = accentbar.BackgroundColor3
		progress.BorderSizePixel = 0
		progress.Position = UDim2.new(0, 3, 1, -4)
		progress.Size = UDim2.new(1, -13, 0, 1)
		progress.ZIndex = 5
		progress.Parent = notification

		if tween.Tween then
			tween:Tween(notification, TweenInfo.new(0.38, Enum.EasingStyle.Quint, Enum.EasingDirection.Out), {
				AnchorPoint = Vector2.new(1, 0)
			}, 'tweenstwo')

			tween:Tween(progress, TweenInfo.new(duration, Enum.EasingStyle.Linear), {
				Size = UDim2.fromOffset(0, 1)
			})
		end

		task.delay(duration, function()
			if tween.Tween then
				tween:Tween(notification, TweenInfo.new(0.24, Enum.EasingStyle.Quint, Enum.EasingDirection.In), {
					AnchorPoint = Vector2.new(0, 0)
				}, 'tweenstwo')
			end

			task.wait(0.2)
			notification:ClearAllChildren()
			notification:Destroy()
		end)
	end)
end

function vape:CreateOverlay(props)
	return components.Overlay(props)
end

-- Safe start: the journal names the modules being restored. If it is still there at the
-- next launch, the game died in between and everything starts turned off.
vape.Journal = 'atlanticv5/profiles/loading.txt'

-- an error in one saved entry must not block the whole menu
function vape:Restore(component, data, name)
	local success, err = pcall(component.Load, component, data)
	if not success then
		warn('Atlantic: '..name..' could not be restored: '..tostring(err))
		self:CreateNotification('Atlantic', name..' could not be restored, see the console (F9)', 15, 'alert')
	end
end

-- Turning everything on while a match is still loading crashes the game: wait for the
-- character, then enable one module per second. The journal holds the names enabled so far,
-- so that after a crash the last one is the suspect.
function vape:EnableWaiting(waiting)
	local deadline = os.clock() + 30
	repeat
		task.wait(0.5)
	until playersService.LocalPlayer.Character or os.clock() > deadline
	task.wait(3)

	local enabled = {}
	for _, entry in waiting do
		local module, name = entry[1], entry[2]
		-- uninjected, or the player already toggled it
		if self.Loaded == nil then return end
		if not module.Pending then continue end
		module.Pending = nil

		if not module.Enabled and not (module.Bind and module.Bind.Hold) then
			table.insert(enabled, name)
			writefile(self.Journal, table.concat(enabled, ', '))
			if self.ThreadFix then
				setthreadidentity(8)
			end
			module:Toggle(true)
			task.wait(1)
		end
	end

	-- modules keep starting for a while after this point, a crash can still come
	task.wait(20)
	writefile(self.Journal, '')
end

function vape:Load(skipgui, profile)
	local guiData = {Categories = {}}
	local oldProfile = self.Profile
	local canSave = true
	local toggleCount = 0
	local crashed = not skipgui and isfile(self.Journal) and readfile(self.Journal) or ''
	local waiting = {}

	local function restoreModule(module, data, name)
		if crashed ~= '' or module.Manual then
			data.Enabled = false
		elseif data.Enabled and not skipgui then
			-- switched on later, one at a time, once the game is ready
			module.Pending = true
			table.insert(waiting, {module, name})
			data.Enabled = false
		end

		self:Restore(module, data, name)
	end

	if not skipgui then
		writefile(self.Journal, '')
		-- leaving the server is not a crash
		self:Clean(playersService.LocalPlayer.OnTeleport:Connect(function()
			writefile(self.Journal, '')
		end))
	end

	if isfile('atlanticv5/profiles/'..game.GameId..'.gui.txt') then
		guiData = loadJson('atlanticv5/profiles/'..game.GameId..'.gui.txt')
		if not guiData then
			guiData = {Categories = {}}
			self:CreateNotification('Atlantic', 'Failed to load GUI settings.', 10, 'alert')
			canSave = false
		end

		if guiData.v ~= 1 then
			guiData.Categories.Main = nil
		end

		self.Profile = profile or guiData.Profile or 'default'
		if self.ProfileLabel then
			self.ProfileLabel.Text = #self.Profile > 10 and self.Profile:sub(1, 10)..'...' or self.Profile
			self.ProfileLabel.Size = UDim2.fromOffset(getfontbounds(self.ProfileLabel.Text, self.ProfileLabel.TextSize, self.ProfileLabel.Font).X + 16, 24)
		end

		if not skipgui then
			for name, data in guiData.Categories do
				local category = self.Categories[name]
				if category then
					self:Restore(category, data, name)
				end
			end
		end
	end

	if not self.Categories.Profiles:GetValue('default') then
		self.Categories.Profiles:ChangeValue('default', true)
	end

	if isfile('atlanticv5/profiles/'..self.Profile..self.Place..'.txt') then
		local mainData = loadJson('atlanticv5/profiles/'..self.Profile..self.Place..'.txt')
		if not mainData then
			mainData = {Categories = {}, Modules = {}, Legit = {}}
			self:CreateNotification('Atlantic', 'Failed to load '..self.Profile..' profile.', 10, 'alert')
			canSave = false
		end

		if mainData.v ~= 1 then
			for _, data in mainData.Modules do
				data.Bind = {Keys = data.Bind}
				data.Visible = true
			end
		end

		for name, data in mainData.Categories do
			local category = self.Categories[name]
			if category then
				self:Restore(category, data, name)
			end
		end

		for name, data in mainData.Modules do
			local module = self.Modules[name]
			if module then
				restoreModule(module, data, name)
				toggleCount += module.Enabled and 1 or 0
			end
		end

		for name, data in mainData.Legit do
			local module = self.Legit.Modules[name]
			if module then
				restoreModule(module, data, name)
			end
		end

		self:UpdateTextGUI(true)
	else
		self:Save()
	end

	if self.Profile ~= oldProfile and skipgui then
		self:CreateNotification('Profile swap to <font color="#FFAA00">'..self.Profile..'</font>', toggleCount..' modules enabled', 3)
	end

	if self.Downloader then
		self.Downloader:Destroy()
		self.Downloader = nil
	end

	self.Loaded = canSave

	if crashed ~= '' then
		self:CreateNotification('Atlantic', 'The game stopped during the last launch, modules are off. Being turned on: '..crashed, 30, 'alert')
	elseif #waiting > 0 and self.ManualModules then
		-- they stay Pending, so the config still saves them as enabled for the lobby
		self:CreateNotification('Atlantic', 'Match: your modules are off, turn on the ones you want', 10)
	elseif #waiting > 0 then
		task.spawn(function()
			self:EnableWaiting(waiting)
		end)
	end

	if inputService.TouchEnabled and not skipgui then
		local button = Instance.new('TextButton')
		button.BackgroundColor3 = Color3.new()
		button.BackgroundTransparency = 0.2
		button.Position = UDim2.new(1, -90, 0, 4)
		button.Size = UDim2.fromOffset(32, 32)
		button.Text = ''
		button.Parent = gui
		local image = Instance.new('ImageLabel')
		image.BackgroundTransparency = 1
		image.Image = getvapeasset('atlanticv5/assets/new/vape.png')
		image.Position = UDim2.fromOffset(6, 6)
		image.Size = UDim2.fromOffset(20, 20)
		image.Parent = button
		addCorner(button, UDim.new(1, 0))

		button.MouseButton1Click:Connect(function()
			self.GUIBind.Triggered:Fire(true)
		end)
	end

	return toggleData
end

function vape:LoadOptions(obj, data)
	for name, componentData in data do
		local component = obj.Options[name]

		if component then
			component:Load(componentData)
		end
	end
end

function vape:LoadGUI()
--Init
end

function vape:Remove(obj)
	local container = (self.Modules[obj] and self.Modules or self.Legit.Modules[obj] and self.Legit.Modules or self.Categories)
	if container and container[obj] then
		local component = container[obj]
		local isModule = component.Type == 'Module'
		if self.ThreadFix then
			setthreadidentity(8)
		end

		if component.Destroy then
			component:Destroy()
		end

		for _, child in {'Object', 'Children', 'Toggle', 'Button'} do
			child = typeof(component[child]) == 'table' and component[child].Object or component[child]

			if typeof(child) == 'Instance' then
				child:Destroy()
				child:ClearAllChildren()
			end
		end

		loopClean(component)
		container[obj] = nil

		if isModule then
			self:SortCategories()
		end
	end
end

function vape:Save(newProfile)
	if not self.Loaded then
		return
	end

	local guiData = {
		Categories = {},
		Profile = newProfile or self.Profile,
		v = 1
	}

	local mainData = {
		Modules = {},
		Categories = {},
		Legit = {},
		v = 1
	}

	for name, category in self.Categories do
		category:Save((category.Type == 'Overlay' and mainData or guiData).Categories)
	end

	for _, module in self.Modules do
		module:Save(mainData.Modules)
	end

	for _, module in self.Legit.Modules do
		module:Save(mainData.Legit)
	end

	writefile('atlanticv5/profiles/'..game.GameId..'.gui.txt', httpService:JSONEncode(guiData))
	writefile('atlanticv5/profiles/'..self.Profile..self.Place..'.txt', httpService:JSONEncode(mainData))
end

function vape:SaveOptions(obj)
	local data = {}
	for _, component in obj.Options do
		if not component.Save then
			continue
		end

		component:Save(data)
	end

	return data
end

function vape:SortCategories()
	local sorting = {}
	for _, module in self.Modules do
		sorting[module.Category] = sorting[module.Category] or {}
		table.insert(sorting[module.Category], module.Name)
	end

	for _, sort in sorting do
		table.sort(sort)

		local index = 2
		for _, name in sort do
			self.Modules[name].Index = index / 2
			self.Modules[name].Object.LayoutOrder = index
			self.Modules[name].Children.LayoutOrder = index + 1
			index += 2
		end
	end
end

function vape:Uninject()
	self:Save()
	if self.Loaded then
		writefile(self.Journal, '')
	end
	self.Loaded = nil

	for _, module in self.Modules do
		if module.Enabled then
			module:Toggle()
		end
	end

	for _, module in self.Legit.Modules do
		if module.Enabled then
			module:Toggle()
		end
	end

	for _, category in self.Categories do
		if category.Type == 'Overlay' and category.Button.Enabled then
			category.Button:Toggle()
		end
	end

	for _, connection in self.Connections do
		pcall(function()
			connection:Disconnect()
		end)
	end

	if self.ThreadFix then
		setthreadidentity(8)
		clickgui.Visible = false
		self:BlurCheck()
	end

	gui:ClearAllChildren()
	gui:Destroy()
	table.clear(self.Connections)
	table.clear(self.Libraries)
	loopClean(self)

	shared.vape = nil
	shared.vapereload = nil
	shared.VapeIndependent = nil
end

local guiUpdate
function vape:UpdateGUI()
	if guiUpdate then
		return
	end

	guiUpdate = runService.RenderStepped:Once(function()
		if vape.Loaded ~= nil then
			vape:UpdateGUIQueue(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
		end

		guiUpdate = nil
	end)
end

function vape:UpdateGUIQueue(hue, sat, val)
	if TextGUI.Button.Enabled then
		TextGUI:UpdateColor(hue, sat, val, default)
	end

	if not clickgui.Visible and not vape.Legit.Window.Visible then return end
	local isRainbow = vape.GUIColor.Rainbow and vape.RainbowMode.Value ~= 'Retro'

	for name, component in vape.Categories do
		component:Color(hue, sat, val, isRainbow)
	end

	for _, component in vape.Modules do
		component:Color(hue, sat, val, isRainbow)
	end

	for _, component in vape.Overlays.Options do
		if component.Color then
			component:Color(hue, sat, val, isRainbow)
		end
	end

	for _, pane in vape.Settings do
		for _, component in pane.Options do
			if component.Color then
				component:Color(hue, sat, val, isRainbow)
			end
		end
	end

	if vape.Legit.Window.Visible then
		for _, component in vape.Legit.Modules do
			component:Color(hue, sat, val, isRainbow)
		end
	end
end

--Components

vape.Components = setmetatable(components, {
	__newindex = function(_, index, callback)
		for _, module in vape.Modules do
			rawset(module, 'Create'..index, function(_, props)
				return callback(props, module.Children, module)
			end)
		end

		if vape.Legit then
			for _, module in vape.Legit.Modules do
				rawset(module, 'Create'..index, function(_, props)
					return callback(props, module.Children, module)
				end)
			end
		end

		rawset(components, index, callback)
	end
})

vape:LoadGUI()

return vape