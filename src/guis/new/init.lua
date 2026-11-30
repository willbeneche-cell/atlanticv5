addMaid(vape)
gui = Instance.new('ScreenGui')
gui.Name = randomString()
gui.DisplayOrder = 9999999
gui.ZIndexBehavior = Enum.ZIndexBehavior.Global
gui.IgnoreGuiInset = true

if vape.ThreadFix then
	local holder = Instance.new('Folder')
	holder.Parent = cloneref(game:GetService('CoreGui'))
	gui.OnTopOfCoreBlur = true
	gui.Parent = (gethui and gethui()) or cloneref(game:GetService('CoreGui'))
	vape.holder = holder
else
	gui.Parent = cloneref(game:GetService('Players')).LocalPlayer.PlayerGui
	gui.ResetOnSpawn = false
	vape.holder = gui
end
vape.gui = gui

scaledgui = Instance.new('Frame')
scaledgui.BackgroundTransparency = 1
scaledgui.Name = 'ScaledGui'
scaledgui.Size = UDim2.fromScale(1, 1)
scaledgui.Parent = gui
clickgui = Instance.new('Frame')
clickgui.BackgroundTransparency = 1
clickgui.Name = 'ClickGui'
clickgui.Size = UDim2.fromScale(1, 1)
clickgui.Visible = false
clickgui.Parent = scaledgui
local scarcitybanner = Instance.new('TextLabel')
scarcitybanner.BackgroundTransparency = 1
scarcitybanner.FontFace = uipallet.Font
scarcitybanner.Position = UDim2.fromScale(0, 0.97)
scarcitybanner.Size = UDim2.fromScale(1, 0.018)
scarcitybanner.Text = 'Atlantic V5 - Update logs and game support are found in the discord, click the discord icon to join.'
scarcitybanner.TextColor3 = Color3.new(1, 1, 1)
scarcitybanner.TextScaled = true
scarcitybanner.TextStrokeTransparency = 0.5
scarcitybanner.Parent = clickgui
local modal = Instance.new('TextButton')
modal.BackgroundTransparency = 1
modal.Modal = true
modal.Text = ''
modal.Parent = clickgui
local cursor = Instance.new('ImageLabel')
cursor.BackgroundTransparency = 1
cursor.Image = 'rbxasset://textures/Cursors/KeyboardMouse/ArrowFarCursor.png'
cursor.Size = UDim2.fromOffset(64, 64)
cursor.Visible = false
cursor.Parent = gui
notifications = Instance.new('Folder')
notifications.Name = 'Notifications'
notifications.Parent = scaledgui
tooltip = Instance.new('TextLabel')
tooltip.BackgroundColor3 = color.Dark(uipallet.Main, 0.02)
tooltip.FontFace = uipallet.Font
tooltip.Position = UDim2.fromScale(-1, -1)
tooltip.RichText = true
tooltip.Text = ''
tooltip.TextColor3 = color.Dark(uipallet.Text, 0.16)
tooltip.TextSize = 12
tooltip.Visible = false
tooltip.ZIndex = 5
tooltip.Parent = scaledgui
toolblur = addBlur(tooltip)
addCorner(tooltip)
scale = Instance.new('UIScale')
scale.Scale = math.max(gui.AbsoluteSize.X / 1920, 0.6)
scale.Parent = scaledgui
scaledgui.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)
components.GUI({})
vape.Dock = components.Dock()

vape:CreateCategory({
	Name = 'Combat',
	Icon = getvapeasset('atlanticv5/assets/new/combat.png'),
	Size = UDim2.fromOffset(13, 14)
})
vape:CreateCategory({
	Name = 'Blatant',
	Icon = getvapeasset('atlanticv5/assets/new/blatant.png'),
	Size = UDim2.fromOffset(14, 14)
})
vape:CreateCategory({
	Name = 'Render',
	Icon = getvapeasset('atlanticv5/assets/new/render.png'),
	Size = UDim2.fromOffset(15, 14)
})
vape:CreateCategory({
	Name = 'Utility',
	Icon = getvapeasset('atlanticv5/assets/new/utility.png'),
	Size = UDim2.fromOffset(15, 14)
})
vape:CreateCategory({
	Name = 'World',
	Icon = getvapeasset('atlanticv5/assets/new/world.png'),
	Size = UDim2.fromOffset(14, 14)
})
vape:CreateCategory({
	Name = 'Inventory',
	Icon = getvapeasset('atlanticv5/assets/new/inventory.png'),
	Size = UDim2.fromOffset(15, 14)
})
vape.Categories.Main:CreateDivider({
	Text = 'misc'
})

--[[
	Friends
]]
do
	local friends
	local friendscolor = {
		Hue = 1,
		Sat = 1,
		Value = 1
	}

	friends = vape:CreateCategoryList({
		Name = 'Friends',
		Icon = getvapeasset('atlanticv5/assets/new/friends.png'),
		Size = UDim2.fromOffset(17, 16),
		Placeholder = 'Roblox username',
		Color = Color3.fromRGB(5, 134, 105),
		Player = true,
		Function = function()
			friends.Update:Fire()
			friends.ColorUpdate:Fire(friendscolor.Hue, friendscolor.Sat, friendscolor.Value)
		end
	})
	friends.Update = Instance.new('BindableEvent')
	friends.ColorUpdate = Instance.new('BindableEvent')
	friends:CreateToggle({
		Name = 'Recolor visuals',
		Darker = true,
		Default = true,
		Function = function()
			friends.Update:Fire()
			friends.ColorUpdate:Fire(friendscolor.Hue, friendscolor.Sat, friendscolor.Value)
		end
	})
	friendscolor = friends:CreateColorSlider({
		Name = 'Friends color',
		Darker = true,
		Function = function(hue, sat, val)
			for _, v in friends.Object.Children:GetChildren() do
				local dot = v:FindFirstChild('Dot')
				if dot and dot.BackgroundColor3 ~= color.Light(uipallet.Main, 0.37) then
					dot.BackgroundColor3 = Color3.fromHSV(hue, sat, val)
					dot.Dot.BackgroundColor3 = dot.BackgroundColor3
				end
			end

			friends.ColorUpdate:Fire(hue, sat, val)
		end
	})
	friends:CreateToggle({
		Name = 'Use friends',
		Darker = true,
		Default = true,
		Function = function()
			friends.Update:Fire()
			friends.ColorUpdate:Fire(friendscolor.Hue, friendscolor.Sat, friendscolor.Value)
		end
	})
	vape:Clean(friends.Update)
	vape:Clean(friends.ColorUpdate)
end

--[[
	Profiles
]]
vape:CreateCategoryList({
	Name = 'Profiles',
	Icon = getvapeasset('atlanticv5/assets/new/profiles.png'),
	Size = UDim2.fromOffset(17, 10),
	Position = UDim2.fromOffset(12, 16),
	Placeholder = 'Type name',
	Profiles = true
})

--[[
	Targets
]]
local targets
targets = vape:CreateCategoryList({
	Name = 'Targets',
	Icon = getvapeasset('atlanticv5/assets/new/friends.png'),
	Size = UDim2.fromOffset(17, 16),
	Placeholder = 'Roblox username',
	Player = true,
	Function = function()
		targets.Update:Fire()
	end
})
targets.Update = Instance.new('BindableEvent')
vape:Clean(targets.Update)

components.LegitWindow()
vape.SearchBar = components.SearchBar()
vape.Christmas = components.Christmas()
vape.Configs = components.Configs()
vape.Categories.Main:CreateOverlayBar()

--[[
	General Settings
]]

local general = vape.Categories.Main.Settings:CreateSettingsPane({Name = 'General'})
local settingConnections = {}
vape.MultiKeybind = general:CreateToggle({
	Name = 'Enable Multi-Keybinding',
	Tooltip = 'Allows multiple keys to be bound to a module (eg. G + H)'
})
general:CreateToggle({
	Name = 'Allow setting keybinds',
	Function = function(callback)
		if callback then
			for _, container in {vape.Modules, vape.Legit.Modules} do
				for _, module in container do
					for _, component in module.Options do
						if component.Type == 'Toggle' then
							local bind = components.Bind({
								Module = true
							}, nil, component)
							bind.Object.Position = UDim2.new(1, -40, 0, 5)

							table.insert(settingConnections, bind.Triggered:Connect(function(isDown)
								if bind.Hold then
									if component.Enabled ~= isDown then
										if vape.SettingToggleNotifications.Enabled then
											vape:CreateNotification(module.Name, component.Name..' '..(not component.Enabled and "<font color='#00AA00'>ON</font>" or "<font color='#FF5A5A'>OFF</font>"), 1.5)
										end

										component:Toggle()
									end
								else
									if vape.SettingToggleNotifications.Enabled then
										vape:CreateNotification(module.Name, component.Name..' '..(not component.Enabled and "<font color='#00AA00'>ON</font>" or "<font color='#FF5A5A'>OFF</font>"), 1.5)
									end

									component:Toggle()
								end
							end))

							table.insert(settingConnections, component.Object.MouseEnter:Connect(function()
								bind:SetVisible(true)
							end))

							table.insert(settingConnections, component.Object.MouseLeave:Connect(function()
								bind:SetVisible(false)
							end))
						end
					end
				end
			end
		else
			for _, container in {vape.Modules, vape.Legit.Modules} do
				for _, module in container do
					for _, component in module.Options do
						if component.Bind then
							component.Bind:Destroy()
						end
					end
				end
			end

			for _, connection in settingConnections do
				connection:Disconnect()
			end
			table.clear(settingConnections)
		end
	end,
	Tooltip = 'Hover a toggle setting to bind it to a key'
})

general:CreateButton({
	Name = 'Reset current profile',
	Function = function()
	vape.Save = function() end
		if isfile('atlanticv5/profiles/'..vape.Profile..vape.Place..'.txt') and delfile then
			delfile('atlanticv5/profiles/'..vape.Profile..vape.Place..'.txt')
		end

		shared.vapereload = true
		if shared.VapeDeveloper then
			loadstring(readfile('atlanticv5/loader.lua'), 'loader')()
		else
			loadstring(game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..readfile('atlanticv5/profiles/commit.txt')..'/dist/loader.lua', true))()
		end
	end,
	Tooltip = 'This will set your profile to the default settings of Vape'
})

general:CreateButton({
	Name = 'Self destruct',
	Function = function()
		vape:Uninject()
	end,
	Tooltip = 'Removes vape from the current game'
})

general:CreateButton({
	Name = 'Reinject',
	Function = function()
		shared.vapereload = true
		if shared.VapeDeveloper then
			loadstring(readfile('atlanticv5/loader.lua'), 'loader')()
		else
			loadstring(game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..readfile('atlanticv5/profiles/commit.txt')..'/dist/loader.lua', true))()
		end
	end,
	Tooltip = 'Reloads vape for debugging purposes'
})

--[[
	Module Settings
]]

local modules = vape.Categories.Main.Settings:CreateSettingsPane({Name = 'Modules'})
modules:CreateToggle({
	Name = 'Teams by server',
	Tooltip = 'Ignore players on your team designated by the server',
	Default = true,
	Function = function()
		if vape.Libraries.entity and vape.Libraries.entity.Running then
			vape.Libraries.entity.refresh()
		end
	end
})

modules:CreateToggle({
	Name = 'Use team color',
	Tooltip = 'Uses the TeamColor property on players for render modules',
	Default = true,
	Function = function()
		if vape.Libraries.entity and vape.Libraries.entity.Running then
			vape.Libraries.entity.refresh()
		end
	end
})

--[[
	GUI Settings
]]

local guipane = vape.Categories.Main.Settings:CreateSettingsPane({Name = 'GUI'})
vape.Blur = guipane:CreateToggle({
	Name = 'Blur background',
	Function = function()
		vape:BlurCheck()
	end,
	Default = true,
	Tooltip = 'Blur the background of the GUI'
})

guipane:CreateToggle({
	Name = 'GUI bind indicator',
	Default = true,
	Tooltip = "Displays a message indicating your GUI upon injecting.\nI.E. 'Press RSHIFT to open GUI'"
})

guipane:CreateToggle({
	Name = 'Show tooltips',
	Function = function(enabled)
		tooltip.Visible = false
		toolblur.Enabled = enabled
	end,
	Default = true,
	Tooltip = 'Toggles visibility of these'
})

do
	local darkToggle = guipane:CreateToggle({
		Name = 'Dark mode',
		Default = uipallet.Dark,
		Function = function(enabled)
			writefile('atlanticv5/profiles/darkmode.txt', tostring(enabled))
			if enabled ~= (uipallet.Dark == true) then
				vape:CreateNotification('Atlantic', 'Run the script again to switch the theme', 8)
			end
		end,
		Tooltip = 'Dark theme, applied the next time the script runs'
	})
	-- that file is the only source: one theme for every game and profile
	darkToggle.Load = function() end
	darkToggle.Save = nil
end

guipane:CreateToggle({
	Name = 'Glassmorphism',
	Function = function(enabled)
		vape:SetGlass(enabled)
	end,
	Tooltip = 'Translucent glass windows and dock'
})

guipane:CreateToggle({
	Name = 'Christmas',
	Function = function(enabled)
		vape.Christmas:Set(enabled)
	end,
	Tooltip = 'Snow, Santa and holiday decorations'
})

guipane:CreateToggle({
	Name = 'Interface animations',
	Function = function(enabled)
		motion:SetEnabled(enabled)
	end,
	Default = true,
	Tooltip = 'Smooth transitions across the interface, turn off for lower end devices'
})

guipane:CreateToggle({
	Name = 'Show legit mode',
	Function = function(enabled)
		clickgui.Search.Legit.Visible = enabled
		clickgui.Search.LegitDivider.Visible = enabled
		clickgui.Search.TextBox.Size = UDim2.new(1, enabled and -50 or -10, 0, 37)
		clickgui.Search.TextBox.Position = UDim2.fromOffset(enabled and 50 or 10, 0)
	end,
	Default = true,
	Tooltip = 'Shows the button to switch to the legit mod menu'
})

local ScaleSlider = {Object = {}, Value = 1}
vape.Scale = guipane:CreateToggle({
	Name = 'Auto rescale',
	Default = true,
	Function = function(callback)
		ScaleSlider.Object.Visible = not callback
		if callback then
			--scale.Scale = math.max(gui.AbsoluteSize.X / 1920, 0.6)
		else
			scale.Scale = ScaleSlider.Value
		end
	end,
	Tooltip = 'Automatically rescales the gui using the screens resolution'
})

ScaleSlider = guipane:CreateSlider({
	Name = 'Scale',
	Min = 0.1,
	Max = 2,
	Decimal = 10,
	Function = function(val, final)
		if final and not vape.Scale.Enabled then
			scale.Scale = val
		end
	end,
	Default = 1,
	Darker = true,
	Visible = false
})

vape.RainbowSpeed = guipane:CreateSlider({
	Name = 'Rainbow speed',
	Min = 0.1,
	Max = 10,
	Decimal = 10,
	Default = 1,
	Tooltip = 'Adjusts the speed of rainbow values'
})

vape.RainbowUpdateSpeed = guipane:CreateSlider({
	Name = 'Rainbow update rate',
	Min = 1,
	Max = 144,
	Default = 60,
	Tooltip = 'Adjusts the update rate of rainbow values',
	Suffix = 'hz'
})

--[[guipane:CreateDropdown({
	Name = 'GUI Theme',
	List = inputService.TouchEnabled and {'new', 'old'} or {'new', 'old', 'rise'},
	Function = function(val, mouse)
		if mouse then
			writefile('atlanticv5/profiles/gui.txt', val)
			shared.vapereload = true
			if shared.VapeDeveloper then
				loadstring(readfile('atlanticv5/loader.lua'), 'loader')()
			else
				loadstring(game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..readfile('atlanticv5/profiles/commit.txt')..'/dist/loader.lua', true))()
			end
		end
	end,
	Tooltip = 'new - The newest vape theme to since v4.05\nold - The vape theme pre v4.05\nrise - Rise 6.0'
})]]

guipane:CreateDropdown({
	Name = 'Search bar style',
	List = {'Floating', 'None'},
	Default = 'Floating',
	Function = function(value)
		vape.SearchBar.Object.Visible = value == 'Floating'
	end,
	Tooltip = 'Switch between search bar styles'
})

vape.RainbowMode = guipane:CreateDropdown({
	Name = 'Rainbow Mode',
	List = {'Normal', 'Gradient', 'Retro'},
	Tooltip = 'Normal - Smooth color fade\nGradient - Gradient color fade\nRetro - Static color'
})

guipane:CreateButton({
	Name = 'Reset GUI positions',
	Function = function()
		for _, category in vape.Categories do
			category.Object.Position = UDim2.fromOffset(6, 42)
		end
	end,
	Tooltip = 'This will reset your GUI back to the default'
})

guipane:CreateButton({
	Name = 'Sort GUI',
	Function = function()
		local priority = {
			GUICategory = 1,
			CombatCategory = 2,
			BlatantCategory = 3,
			RenderCategory = 4,
			UtilityCategory = 5,
			WorldCategory = 6,
			InventoryCategory = 7,
			FriendsCategory = 8,
			ProfilesCategory = 9
		}

		local categories = {}
		for _, category in vape.Categories do
			if category.Type ~= 'Overlay' then
				table.insert(categories, category)
			end
		end

		table.sort(categories, function(a, b)
			return (priority[a.Object.Name] or 99) < (priority[b.Object.Name] or 99)
		end)

		local index = 0
		for _, category in categories do
			if category.Object.Visible then
				category.Object.Position = UDim2.fromOffset(6 + (index % 8 * 230), 60 + (index > 7 and 360 or 0))
				index += 1
			end
		end
	end,
	Tooltip = 'Sorts GUI by category order'
})

--[[
	Notification Settings
]]

local notifpane = vape.Categories.Main.Settings:CreateSettingsPane({Name = 'Notifications'})
vape.Notifications = notifpane:CreateToggle({
	Name = 'Notifications',
	Function = function(enabled)
		if vape.ToggleNotifications.Object then
			vape.ToggleNotifications.Object.Visible = enabled
		end

		if vape.SettingToggleNotifications.Object then
			vape.SettingToggleNotifications.Object.Visible = enabled
		end
	end,
	Tooltip = 'Shows notifications',
	Default = true
})

vape.ToggleNotifications = notifpane:CreateToggle({
	Name = 'Toggle alert',
	Tooltip = 'Notifies you if a module is enabled/disabled.',
	Default = true,
	Darker = true
})
vape.SettingToggleNotifications = notifpane:CreateToggle({
	Name = 'Setting toggle alert',
	Tooltip = 'Notifies you when a bound setting is toggled.',
	Default = true,
	Darker = true
})

vape.GUIColor = vape.Categories.Main.Settings:CreateGUISlider({
	Name = 'GUI Theme',
	Function = function(h, s, v)
		vape:UpdateGUI()
	end
})

vape.GUIBind = vape.Categories.Main.Settings:CreateBind({
	Name = 'Rebind GUI',
	Default = {'RightShift'},
	NoRemove = true,
	Tooltip = 'Change the bind of the GUI'
})

--Overlays

vape:Clean(task.spawn(function()
	local hue = 0
	repeat
		for _, component in vape.RainbowSliders do
			if component.Type == 'GUISlider' then
				component:SetValue(vape:Color(hue))
			else
				component:SetValue(hue)
			end
		end

		local delta = task.wait(1 / vape.RainbowUpdateSpeed.Value)
		hue = (hue + (delta * (0.2 * vape.RainbowSpeed.Value))) % 1
	until false
end))

local function playEntrance()
	if not clickgui.Visible or not motion:IsEnabled() then
		return
	end

	if vape.Dock then
		motion:Enter(vape.Dock.Object, 16, 0)
	end

	if vape.SearchBar then
		motion:Enter(vape.SearchBar.Object, -8, 0.05)
	end

	local delay = 0.02
	for _, category in vape.Categories do
		if (category.Type == 'Category' or category.Type == 'CategoryList') and category.Object.Visible then
			motion:PopIn(category.Object, delay, 0.6)
			delay += 0.045
		end
	end
end

local cursorConnection
vape:Clean(clickgui:GetPropertyChangedSignal('Visible'):Connect(function()
	vape:UpdateGUI()

	if clickgui.Visible then
		playEntrance()
	end

	if clickgui.Visible and inputService.MouseEnabled then
		if cursorConnection then
			cursorConnection:Disconnect()
		end

		cursorConnection = runService.RenderStepped:Connect(function()
			local isVisible = clickgui.Visible
			for _, window in vape.Windows do
				isVisible = isVisible or window.Visible
			end

			if not isVisible then
				cursor.Visible = false
				cursorConnection:Disconnect()
				cursorConnection = nil
				return
			end

			cursor.Visible = not inputService.MouseIconEnabled
			if cursor.Visible then
				local mouseLocation = inputService:GetMouseLocation()
				cursor.Position = UDim2.fromOffset(mouseLocation.X - 31, mouseLocation.Y - 32)
			end
		end)
	end
end))

vape:Clean(function()
	if cursorConnection then
		cursorConnection:Disconnect()
	end
end)

vape:Clean(gui:GetPropertyChangedSignal('AbsoluteSize'):Connect(function()
	if vape.Scale.Enabled then
		scale.Scale = math.max(gui.AbsoluteSize.X / 1920, 0.6)
	end
end))

vape:Clean(notifications.ChildRemoved:Connect(function()
	for index, notif in notifications:GetChildren() do
		if tween.Tween then
			tween:Tween(notif, TweenInfo.new(0.326, Enum.EasingStyle.Exponential), {
				Position = UDim2.new(1, 0, 1, -(29 + (78 * index)))
			})
		end
	end
end))

vape:Clean(scale:GetPropertyChangedSignal('Scale'):Connect(function()
	scaledgui.Size = UDim2.fromScale(1 / scale.Scale, 1 / scale.Scale)

	for _, obj in scaledgui:QueryDescendants('GuiObject >> [Visible = true]') do
		obj.Visible = false
		obj.Visible = true
	end
end))

vape:Clean(vape.GUIBind.Triggered:Connect(function()
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	for _, window in self.Windows do
		window.Visible = false
	end

	for _, module in self.Modules do
		if module.Bind.Mobile then
			module.Bind.Mobile.Visible = clickgui.Visible
		end
	end

	clickgui.Visible = not clickgui.Visible
	vape:BlurCheck()
end))

local mouseButtons = {
	[Enum.UserInputType.MouseButton1] = 'Mouse1',
	[Enum.UserInputType.MouseButton2] = 'Mouse2',
	[Enum.UserInputType.MouseButton3] = 'Mouse3'
}
local mouseKeys = {Mouse1 = true, Mouse2 = true, Mouse3 = true, Mouse4 = true, Mouse5 = true}

local function getInputName(input)
	if input.KeyCode ~= Enum.KeyCode.Unknown then
		return input.KeyCode.Name
	end

	return mouseButtons[input.UserInputType]
end

local function keyPressed(name)
	if inputService:GetFocusedTextBox() then return end
	table.insert(vape.HeldKeybinds, name)

	if vape.Binding then
		vape.Binding.Pressed[name] = true
		return
	end

	for _, bind in vape.ActiveBinds do
		-- clicks made inside the menu must not toggle modules
		if mouseKeys[name] and clickgui.Visible and bind ~= vape.GUIBind then continue end

		if checkKeybinds(vape.HeldKeybinds, bind.Keys, name) then
			bind.Triggered:Fire(true)
		end
	end
end

local function keyReleased(name)
	if not inputService:GetFocusedTextBox() then
		local binding = vape.Binding
		if binding then
			-- ignore the click that started the binding, the click on its own button (removes it),
			-- and left or right click for the menu bind
			local ignored = mouseKeys[name] and (
				not binding.Pressed[name]
				or name == 'Mouse1' and binding.Hovered
				or binding == vape.GUIBind and (name == 'Mouse1' or name == 'Mouse2')
			)

			if not ignored then
				if not vape.MultiKeybind.Enabled then
					vape.HeldKeybinds = {name}
				end

				binding:SetBind(vape.HeldKeybinds, true)
				vape.Binding = nil
			end
		else
			for _, bind in vape.ActiveBinds do
				if bind.Hold and checkKeybinds(vape.HeldKeybinds, bind.Keys, name) then
					bind.Triggered:Fire(false)
				end
			end
		end
	end

	local index = table.find(vape.HeldKeybinds, name)
	if index then
		table.remove(vape.HeldKeybinds, index)
	end
end

vape:Clean(inputService.InputBegan:Connect(function(input)
	if vape.CurrentTooltip and input.KeyCode == Enum.KeyCode.LeftShift then
		vape.CurrentTooltip()
	end

	if vape.Autocomplete and input.KeyCode == Enum.KeyCode.Tab then
		vape.Autocomplete()
	end

	local name = getInputName(input)
	if name then
		keyPressed(name)
	end
end))

vape:Clean(inputService.InputEnded:Connect(function(input)
	if vape.CurrentTooltip and input.KeyCode == Enum.KeyCode.LeftShift then
		vape.CurrentTooltip()
	end

	local name = getInputName(input)
	if name then
		keyReleased(name)
	end
end))

-- Roblox does not report the side buttons, only executors with iskeypressed can read them
if iskeypressed then
	local sideButtons = {Mouse4 = 0x05, Mouse5 = 0x06}
	local sideDown = {}

	vape:Clean(runService.RenderStepped:Connect(function()
		for name, code in sideButtons do
			local success, result = pcall(iskeypressed, code)
			local down = success and result == true

			if down ~= (sideDown[name] or false) then
				sideDown[name] = down

				if vape.ThreadFix then
					setthreadidentity(8)
				end

				if down then
					keyPressed(name)
				else
					keyReleased(name)
				end
			end
		end
	end))
end