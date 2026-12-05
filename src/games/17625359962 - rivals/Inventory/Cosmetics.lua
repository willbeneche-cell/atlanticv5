-- Unlock every cosmetic and pick skins, wraps, charms and finishers per weapon, only you see them.
-- The game still believes its own equip menu: the equip request is answered here instead of the server.
local httpService = cloneref(game:GetService('HttpService'))
local replicated = replicatedStorage
local saveFile = 'atlanticv5/profiles/rivals_cosmetics.json'
local slots = {Skin = true, Wrap = true, Charm = true, Finisher = true}
local scripted = {Wrap = true, Charm = true}
local slotOrder = {'Skin', 'Wrap', 'Charm', 'Finisher'}

local Cosmetics
local UnlockAll
local api = {Running = false, Saved = {}, Catalog = {}, Weapons = {}}
local stopBackend
local picker

local function startBackend()
	local scripts = rivals.scripts()
	local library = rivals.waitFor(function()
		return require(replicated.Modules.CosmeticLibrary)
	end)
	local replicatedClass = rivals.waitFor(function()
		return require(replicated.Modules.ReplicatedClass)
	end)
	local viewmodelClass = rivals.waitFor(function()
		return require(scripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem.ClientViewModel)
	end)
	local dataController = rivals.waitFor(function()
		return require(scripts.Controllers.PlayerDataController)
	end)
	local viewModels = rivals.waitFor(function()
		return scripts.Assets.ViewModels
	end)
	local classes = rivals.waitFor(function()
		return scripts.Modules.ViewModels
	end)
	local equipRemote = rivals.waitFor(function()
		return replicated.Remotes.Data.EquipCosmetic
	end)

	if not (library and replicatedClass and viewmodelClass and dataController and viewModels and classes and equipRemote) then
		vape:CreateNotification('Cosmetics', 'The game modules are not ready, try again in a few seconds', 8, 'alert')
		return
	end

	local added, saved, swaps, swapping = {}, {}, {}, {}
	local moduleCache, modelCache = {}, {}
	local alive = true
	local originalGet = replicatedClass.Get
	local originalViewmodelGet = rawget(viewmodelClass, 'Get')

	local function get(key)
		local success, value = pcall(dataController.CurrentData.Get, dataController.CurrentData, key)
		return success and value or nil
	end

	rivals.waitFor(function()
		return get('CosmeticInventory') and get('WeaponInventory')
	end)

	local function flush()
		pcall(function()
			writefile(saveFile, httpService:JSONEncode(saved))
		end)
	end

	local function findWeapon(weapon)
		local list = get('WeaponInventory')
		if not list then return end

		for _, entry in list do
			if entry.Name == weapon then
				return entry
			end
		end
	end

	-- only done while the Unlock all option is on, what was added is taken away again
	local function unlock(on)
		local inventory = get('CosmeticInventory')
		if not inventory then return end

		if on then
			for name in library.Cosmetics do
				if inventory[name] == nil then
					inventory[name] = true
					added[name] = true
				end
			end
		else
			for name in added do
				inventory[name] = nil
			end
			table.clear(added)
		end
	end
	api.Unlock = unlock
	unlock(UnlockAll and UnlockAll.Enabled)

	if isfile(saveFile) then
		pcall(function()
			saved = httpService:JSONDecode(readfile(saveFile))
		end)
	end

	for weapon, picks in saved do
		local entry = findWeapon(weapon)
		if entry then
			for slot, pick in picks do
				if slots[slot] and library.Cosmetics[pick.Name] then
					entry[slot] = pick
				end
			end
		end
	end

	local function foreignFighter(object)
		if type(object) ~= 'table' then return false end
		local item = rawget(object, 'ClientItem') or object
		local fighter = type(item) == 'table' and rawget(item, 'ClientFighter')
		if type(fighter) ~= 'table' then return false end

		local owner = rawget(fighter, 'Player')
		return owner ~= nil and owner ~= lplr
	end

	local function foreignArgs(...)
		for index = 1, math.min(select('#', ...), 3) do
			if foreignFighter((select(index, ...))) then
				return true
			end
		end

		return false
	end

	local function baseOf(name)
		local cosmetic = library.Cosmetics[name]
		if cosmetic and cosmetic.Type == 'Skin' and cosmetic.ItemName then
			return cosmetic.ItemName
		end

		return name
	end

	local function moduleOf(name)
		local cached = moduleCache[name]
		if cached == nil then
			local found = classes:FindFirstChild(name, true)
			cached = found and found:IsA('ModuleScript') and found or false
			moduleCache[name] = cached
		end

		return cached or nil
	end

	local function hasModel(name)
		local cached = modelCache[name]
		if cached == nil then
			cached = viewModels:FindFirstChild(name, true) ~= nil
			modelCache[name] = cached
		end

		return cached
	end

	local function skinClassFor(weapon, skin)
		local defaultModule = moduleOf(weapon)
		local skinModule = skin and moduleOf(skin.Name)
		if not (defaultModule and skinModule and hasModel(skin.Name)) then return end
		if skinModule.Parent ~= defaultModule.Parent and skinModule.Parent ~= defaultModule then return end

		local skinClass = rivals.require(skinModule)
		if type(skinClass) == 'table' and type(skinClass.new) == 'function' then
			return skinClass
		end
	end

	local function wantedSkin(weapon)
		local picks = saved[weapon]
		local skin = picks and picks.Skin
		if not skin then return false end

		if skinClassFor(weapon, skin) or (not moduleOf(skin.Name) and hasModel(skin.Name)) then
			return skin.Name
		end

		return false
	end

	local function installSwap(weapon)
		if swaps[weapon] then return end

		local defaultModule = moduleOf(weapon)
		local class = defaultModule and rivals.require(defaultModule)
		if type(class) ~= 'table' or type(class.new) ~= 'function' then return end

		local originalNew = class.new
		swaps[weapon] = {class = class, originalNew = originalNew, own = rawget(class, 'new') ~= nil}
		class.new = function(...)
			local thread = coroutine.running()
			local mine = alive and not swapping[thread] and not foreignArgs(...)
			local picks = mine and saved[weapon]
			local skin = picks and picks.Skin
			local skinClass = skin and skinClassFor(weapon, skin)

			if skinClass then
				swapping[thread] = {weapon = weapon, skin = skin.Name}
				local built, object = pcall(skinClass.new, ...)
				swapping[thread] = nil

				if built then
					if type(object) == 'table' then
						rawset(object, '_rivalsSkin', skin.Name)
					end
					return object
				end
			end

			local object = originalNew(...)
			if mine and type(object) == 'table' then
				rawset(object, '_rivalsSkin', not skinClass and wantedSkin(weapon))
			end

			return object
		end
	end

	-- a weapon already in hand is rebuilt so the new skin shows without switching
	local function rebuildHeld(weapon)
		if not alive then return end

		local wanted = wantedSkin(weapon)
		for _, object in getgc(true) do
			if type(object) == 'table' and type(rawget(object, 'Data')) == 'table' and rawget(object, 'Model') and not rawget(object, '_destroyed') then
				local item = rawget(object, 'ClientItem')
				if type(item) == 'table' and rawget(item, 'ViewModel') == object and baseOf(object.Data.Name) == weapon and not foreignFighter(object)
					and (rawget(object, '_rivalsSkin') or false) ~= wanted then
					local swap = swaps[weapon]
					local class = swap and swap.class or getmetatable(object)
					local serial = rawget(object, '_serial')

					if type(class) == 'table' and type(class.new) == 'function' and serial then
						pcall(function()
							if setthreadidentity then
								setthreadidentity(2)
							end

							local fresh = class.new(serial, item)
							if type(fresh) == 'table' then
								if rawget(fresh, '_rivalsSkin') == nil then
									rawset(fresh, '_rivalsSkin', wanted)
								end
								item.ViewModel = fresh
								pcall(object.Destroy, object)
							end
						end)
					end
				end
			end
		end
	end

	for weapon, picks in saved do
		if picks.Skin then
			installSwap(weapon)
		end
	end

	replicatedClass.Get = function(self, key)
		if alive and slots[key] and not foreignFighter(self) then
			local data = rawget(self, 'Data')
			local picks = data and saved[baseOf(data.Name)]
			local entry = picks and picks[key]
			if entry ~= nil then
				return entry
			end
			if data and data.Name ~= nil and scripted[key] then
				return nil
			end
		end

		return originalGet(self, key)
	end

	viewmodelClass.Get = function(self, key)
		if alive and key == 'Name' and not foreignFighter(self) then
			local data = rawget(self, 'Data')
			if data then
				local weapon = baseOf(data.Name)
				local active = swapping[coroutine.running()]
				if active and active.weapon == weapon then
					return active.skin
				end

				local picks = saved[weapon]
				local skin = picks and picks.Skin
				if skin and not moduleOf(skin.Name) and hasModel(skin.Name) and (data.Name == weapon or not moduleOf(data.Name)) then
					return skin.Name
				end
			end
		end

		return (originalViewmodelGet or replicatedClass.Get)(self, key)
	end

	-- wraps and charms are read once, the held weapon is told they changed
	local function refreshHeld(weapon, slot)
		if slot ~= 'Wrap' and slot ~= 'Charm' then return end

		for _, object in getgc(true) do
			if type(object) == 'table' and type(rawget(object, 'Data')) == 'table' and rawget(object, 'ClientItem') and rawget(object, 'Model') and not rawget(object, '_destroyed')
				and not foreignFighter(object) and baseOf(object.Data.Name) == weapon then
				local entry = saved[weapon] and saved[weapon][slot]
				object.Data[slot] = entry

				local signal = object._value_changed_events and object._value_changed_events[slot]
				if signal then
					pcall(signal.Fire, signal, entry)
				end
				if slot == 'Wrap' and object._UpdateWrap then
					pcall(object._UpdateWrap, object)
				end
			end
		end
	end

	local function equip(weapon, slot, name, extra)
		local entry = findWeapon(weapon)
		if not entry then return false end

		local pick
		if name then
			pick = {Name = name, Inverted = slot == 'Wrap' and extra and extra.IsInverted or nil}
		end

		entry[slot] = pick
		saved[weapon] = saved[weapon] or {}
		saved[weapon][slot] = pick

		if slot == 'Skin' then
			installSwap(weapon)
			task.spawn(rebuildHeld, weapon)
		end

		flush()
		refreshHeld(weapon, slot)
		return true
	end

	-- the game asks the server to equip, the answer comes from here
	getgenv().AtlanticEquipHandler = function(self, ...)
		if not alive or self ~= equipRemote then return false end

		local weapon, slot, name, extra = ...
		return slots[slot] and (name == nil or library.Cosmetics[name]) and equip(weapon, slot, name, extra) or false
	end

	if not getgenv().AtlanticNamecallOriginal then
		getgenv().AtlanticNamecallOriginal = hookmetamethod(game, '__namecall', newcclosure(function(self, ...)
			local handler = getgenv().AtlanticEquipHandler
			if handler and not checkcaller() and getnamecallmethod() == 'FireServer' and handler(self, ...) then
				return
			end

			return getgenv().AtlanticNamecallOriginal(self, ...)
		end))
	end

	-- what the picker needs
	table.clear(api.Catalog)
	local weaponSet = {}
	for name, cosmetic in library.Cosmetics do
		if slots[cosmetic.Type] then
			table.insert(api.Catalog, {Name = name, Type = cosmetic.Type, Weapon = cosmetic.Type == 'Skin' and cosmetic.ItemName or nil, Image = cosmetic.Image})
			if cosmetic.Type == 'Skin' and cosmetic.ItemName then
				weaponSet[cosmetic.ItemName] = true
			end
		end
	end
	for _, entry in get('WeaponInventory') or {} do
		weaponSet[entry.Name] = true
	end
	table.sort(api.Catalog, function(a, b)
		return a.Name < b.Name
	end)
	table.clear(api.Weapons)
	for weapon in weaponSet do
		table.insert(api.Weapons, weapon)
	end
	table.sort(api.Weapons)
	api.Saved = saved
	api.Equip = equip
	api.Library = library
	api.Running = true

	task.spawn(function()
		for weapon, picks in saved do
			if picks.Skin then
				rebuildHeld(weapon)
			end
			refreshHeld(weapon, 'Wrap')
			refreshHeld(weapon, 'Charm')
		end
	end)

	return function()
		alive = false
		api.Running = false
		api.Unlock = nil
		api.Library = nil
		getgenv().AtlanticEquipHandler = nil
		replicatedClass.Get = originalGet
		viewmodelClass.Get = originalViewmodelGet

		for _, swap in swaps do
			swap.class.new = swap.own and swap.originalNew or nil
		end

		local current = get('CosmeticInventory')
		if current then
			for name in added do
				current[name] = nil
			end
		end
	end
end

-- picker --

local function buildPicker()
	local gui = make('Frame', vape.gui, {
		Active = true,
		AnchorPoint = Vector2.new(0.5, 0.5),
		BackgroundColor3 = face,
		BorderSizePixel = 0,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(780, 480),
		Visible = false,
		ZIndex = 30
	})
	round(gui, UDim.new(0, 10))
	make('UIStroke', gui, {Color = dark, Transparency = 0.8, Thickness = 1})
	make('UIScale', gui, {Scale = math.min(workspace.CurrentCamera.ViewportSize.Y / 560, 1)})

	local state = {Weapon = nil, Slot = 'Skin', Inverted = false, Search = ''}
	local weaponButtons, cards = {}, {}

	local title = make('TextLabel', gui, {
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Position = UDim2.fromOffset(18, 10),
		Size = UDim2.fromOffset(300, 30),
		Text = 'Cosmetics',
		TextColor3 = dark,
		TextSize = 18,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 31
	})
	local subtitle = make('TextLabel', gui, {
		BackgroundTransparency = 1,
		Font = Enum.Font.Gotham,
		Position = UDim2.fromOffset(18, 36),
		Size = UDim2.new(1, -90, 0, 16),
		Text = 'Pick a weapon, then click a cosmetic to equip it, click it again to remove it',
		TextColor3 = dark:Lerp(face, 0.4),
		TextSize = 12,
		TextXAlignment = Enum.TextXAlignment.Left,
		ZIndex = 31
	})
	local close = make('TextButton', gui, {
		AutoButtonColor = false,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Position = UDim2.new(1, -44, 0, 12),
		Size = UDim2.fromOffset(30, 30),
		Text = 'X',
		TextColor3 = dark,
		TextSize = 16,
		ZIndex = 31
	})
	close.MouseButton1Click:Connect(function()
		gui.Visible = false
	end)

	-- the whole title area drags the window
	local drag
	title.Parent.InputBegan:Connect(function(input)
		if input.UserInputType ~= Enum.UserInputType.MouseButton1 and input.UserInputType ~= Enum.UserInputType.Touch then return end
		if input.Position.Y - gui.AbsolutePosition.Y > 56 then return end

		drag = gui.Position - UDim2.fromOffset(input.Position.X, input.Position.Y)
	end)
	inputService.InputChanged:Connect(function(input)
		if drag and (input.UserInputType == Enum.UserInputType.MouseMovement or input.UserInputType == Enum.UserInputType.Touch) then
			gui.Position = drag + UDim2.fromOffset(input.Position.X, input.Position.Y)
		end
	end)
	inputService.InputEnded:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			drag = nil
		end
	end)

	local weaponList = make('ScrollingFrame', gui, {
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		Position = UDim2.fromOffset(12, 64),
		ScrollBarThickness = 3,
		Size = UDim2.new(0, 170, 1, -76),
		ZIndex = 31
	})
	make('UIListLayout', weaponList, {Padding = UDim.new(0, 4), SortOrder = Enum.SortOrder.LayoutOrder})

	local tabRow = make('Frame', gui, {
		BackgroundTransparency = 1,
		Position = UDim2.fromOffset(196, 64),
		Size = UDim2.new(1, -208, 0, 32),
		ZIndex = 31
	})
	make('UIListLayout', tabRow, {
		FillDirection = Enum.FillDirection.Horizontal,
		Padding = UDim.new(0, 6),
		SortOrder = Enum.SortOrder.LayoutOrder
	})

	local search = make('TextBox', gui, {
		BackgroundColor3 = face:Lerp(dark, 0.07),
		BorderSizePixel = 0,
		ClearTextOnFocus = false,
		Font = Enum.Font.Gotham,
		PlaceholderText = 'Search',
		Position = UDim2.fromOffset(196, 104),
		Size = UDim2.new(1, -208, 0, 28),
		Text = '',
		TextColor3 = dark,
		TextSize = 13,
		ZIndex = 31
	})
	round(search, UDim.new(0, 6))

	local grid = make('ScrollingFrame', gui, {
		AutomaticCanvasSize = Enum.AutomaticSize.Y,
		BackgroundTransparency = 1,
		BorderSizePixel = 0,
		CanvasSize = UDim2.new(),
		Position = UDim2.fromOffset(196, 140),
		ScrollBarThickness = 3,
		Size = UDim2.new(1, -208, 1, -152),
		ZIndex = 31
	})
	make('UIGridLayout', grid, {
		CellPadding = UDim2.fromOffset(8, 8),
		CellSize = UDim2.fromOffset(112, 128),
		SortOrder = Enum.SortOrder.LayoutOrder
	})

	-- wraps and charms have no picture, they are drawn from the game's own models
	local assets = rivals.find(rivals.scripts(), 'Assets')
	local charmFolder = assets and assets:FindFirstChild('Charms')
	local wrapModel = rivals.find(assets, 'Misc/Wrap')
	local wrapTextures = assets and assets:FindFirstChild('WrapTextures')
	local previewToken = 0

	local function applyWrap(model, name, inverted)
		local cosmetic = api.Library and api.Library.Cosmetics[name]
		local groups = cosmetic and cosmetic.WrapGroups
		if not groups then return end

		local objects = model:GetDescendants()
		table.insert(objects, model)
		for _, object in objects do
			local group = object:HasTag('Wrappable') and object:GetAttribute('WrapGroup')
			if type(group) == 'number' then
				if inverted then
					group = group == 1 and 2 or group == 2 and 1 or group
				end

				local look = groups[group] or {}
				local keepTransparency = object:GetAttribute('IgnoreTransparency') == true
				local keepMaterial = object:GetAttribute('IgnoreMaterial') == true

				for _, child in object:GetChildren() do
					if child:IsA('SurfaceAppearance') then
						child:Destroy()
					end
				end

				if object:IsA('BasePart') then
					object.Color = look.Color or object.Color
					object.Reflectance = look.Reflectance or object.Reflectance
					if not keepTransparency then
						object.Transparency = look.Transparency or object.Transparency
					end
					if not keepMaterial then
						if look.Material and not (keepTransparency and look.Material == Enum.Material.ForceField) then
							object.Material = look.Material
						end
						object.MaterialVariant = look.MaterialVariant or object.MaterialVariant
					end
					if object:IsA('MeshPart') then
						object.TextureID = ''
					end

					local textures = not keepMaterial and look.Textures and wrapTextures and wrapTextures:FindFirstChild(look.Textures)
					if textures then
						for _, texture in textures:GetChildren() do
							texture:Clone().Parent = object
						end
					end
				elseif object:IsA('Decal') then
					if not keepTransparency then
						object.Transparency = look.Transparency or object.Transparency
					end
				elseif (object:IsA('Beam') or object:IsA('Trail') or object:IsA('ParticleEmitter')) and look.Color then
					object.Color = ColorSequence.new(look.Color)
				end
			end
		end
	end

	-- the model is put in a frame of the card and looked at from the front, a bit from above
	local function drawModel(card, model, turn)
		local frame = make('ViewportFrame', card, {
			Ambient = Color3.fromRGB(200, 200, 200),
			BackgroundTransparency = 1,
			LightColor = Color3.new(1, 1, 1),
			Position = UDim2.fromOffset(6, 6),
			Size = UDim2.new(1, -12, 1, -42),
			ZIndex = 34
		})
		local camera = make('Camera', frame, {FieldOfView = 25})
		frame.CurrentCamera = camera
		model.Parent = frame

		local center, size
		if model:IsA('Model') then
			center, size = model:GetBoundingBox()
		else
			center, size = model.CFrame, model.Size
		end
		camera.CFrame = CFrame.new(center.Position) * CFrame.Angles(0, turn, 0) * CFrame.Angles(-0.2617993877991494, 0, 0)
			* CFrame.new(0, 0, math.max(size.Magnitude, 0.5) * 1.6)
	end

	local function drawPreview(job)
		local cosmetic = job.Cosmetic
		local model
		if cosmetic.Type == 'Wrap' and wrapModel then
			model = wrapModel:Clone()
			model:PivotTo(CFrame.identity)
			applyWrap(model, cosmetic.Name, job.Inverted)
			drawModel(job.Card, model, 3.490658503988659)
		elseif cosmetic.Type == 'Charm' and charmFolder and charmFolder:FindFirstChild(cosmetic.Name) then
			model = charmFolder[cosmetic.Name]:Clone()
			if model:IsA('Model') then
				local primary = model:FindFirstChild('Primary')
				if primary and primary:IsA('BasePart') then
					model.PrimaryPart = primary
				end
				model:PivotTo(CFrame.identity)
				if model:FindFirstChild('Hook') then
					model.Hook:Destroy()
				end
			end
			drawModel(job.Card, model, 3.62836073281)
		else
			return
		end

		job.Image.Visible = false
	end

	local tabButtons = {}
	local function equipped(slot)
		local picks = state.Weapon and api.Saved[state.Weapon]
		return picks and picks[slot] and picks[slot].Name
	end

	local function paintCards()
		for _, card in cards do
			local selected = equipped(card.Slot) == card.Name
			card.Stroke.Color = selected and accentColor() or dark
			card.Stroke.Transparency = selected and 0 or 0.85
			card.Stroke.Thickness = selected and 2 or 1
		end

		for slot, button in tabButtons do
			local active = slot == state.Slot
			button.BackgroundColor3 = active and accentColor() or face:Lerp(dark, 0.07)
			button.TextColor3 = active and white or dark
		end

		for weapon, button in weaponButtons do
			local active = weapon == state.Weapon
			button.BackgroundColor3 = active and accentColor() or face:Lerp(dark, 0.05)
			button.TextColor3 = active and white or dark
		end
	end

	local function rebuild()
		for _, card in cards do
			card.Object:Destroy()
		end
		table.clear(cards)
		grid.CanvasPosition = Vector2.zero
		previewToken += 1
		local previews = {}

		if not state.Weapon then return end

		local wanted = state.Search:lower()
		for index, cosmetic in api.Catalog do
			local fits = cosmetic.Type == state.Slot and (cosmetic.Type ~= 'Skin' or cosmetic.Weapon == state.Weapon)
			if fits and (wanted == '' or cosmetic.Name:lower():find(wanted, 1, true)) then
				local object = make('TextButton', grid, {
					AutoButtonColor = false,
					BackgroundColor3 = face:Lerp(dark, 0.05),
					LayoutOrder = index,
					Text = '',
					ZIndex = 32
				})
				round(object, UDim.new(0, 8))
				local stroke = make('UIStroke', object, {Color = dark, Transparency = 0.85})

				local image = make('ImageLabel', object, {
					BackgroundTransparency = 1,
					Image = cosmetic.Image or '',
					Position = UDim2.fromOffset(6, 6),
					ScaleType = Enum.ScaleType.Fit,
					Size = UDim2.new(1, -12, 1, -42),
					ZIndex = 33
				})
				make('TextLabel', object, {
					BackgroundTransparency = 1,
					Font = Enum.Font.GothamMedium,
					Position = UDim2.new(0, 4, 1, -36),
					Size = UDim2.new(1, -8, 0, 32),
					Text = cosmetic.Name,
					TextColor3 = dark,
					TextSize = 11,
					TextWrapped = true,
					ZIndex = 33
				})

				object.MouseButton1Click:Connect(function()
					local current = equipped(cosmetic.Type)
					local name = current ~= cosmetic.Name and cosmetic.Name or nil
					if not api.Equip(state.Weapon, cosmetic.Type, name, {IsInverted = state.Inverted}) then
						vape:CreateNotification('Cosmetics', state.Weapon..' is not in your inventory', 6, 'alert')
						return
					end

					paintCards()
				end)

				table.insert(cards, {Object = object, Stroke = stroke, Name = cosmetic.Name, Slot = cosmetic.Type})
				table.insert(previews, {Cosmetic = cosmetic, Card = object, Image = image, Inverted = state.Inverted})
			end
		end

		paintCards()

		-- a few at a time, there can be hundreds of them
		local token = previewToken
		if state.Slot == 'Wrap' or state.Slot == 'Charm' then
			task.spawn(function()
				for index, job in previews do
					if token ~= previewToken or not gui.Parent then return end

					pcall(drawPreview, job)
					if index % 6 == 0 then
						task.wait()
						if vape.ThreadFix then
							setthreadidentity(8)
						end
					end
				end
			end)
		end
	end

	for index, slot in slotOrder do
		local button = make('TextButton', tabRow, {
			AutoButtonColor = false,
			Font = Enum.Font.GothamBold,
			LayoutOrder = index,
			Size = UDim2.fromOffset(84, 30),
			Text = slot..'s',
			TextSize = 13,
			ZIndex = 32
		})
		round(button, UDim.new(0, 6))
		button.MouseButton1Click:Connect(function()
			state.Slot = slot
			rebuild()
		end)
		tabButtons[slot] = button
	end

	local invert = make('TextButton', tabRow, {
		AutoButtonColor = false,
		BackgroundColor3 = face:Lerp(dark, 0.07),
		Font = Enum.Font.GothamBold,
		LayoutOrder = 10,
		Size = UDim2.fromOffset(96, 30),
		Text = 'Inverted: off',
		TextColor3 = dark,
		TextSize = 12,
		ZIndex = 32
	})
	round(invert, UDim.new(0, 6))
	invert.MouseButton1Click:Connect(function()
		state.Inverted = not state.Inverted
		invert.Text = 'Inverted: '..(state.Inverted and 'on' or 'off')
		-- the wrap in hand is equipped again with the new pattern
		local current = equipped('Wrap')
		if current and state.Weapon then
			api.Equip(state.Weapon, 'Wrap', current, {IsInverted = state.Inverted})
		end
	end)

	local reset = make('TextButton', tabRow, {
		AutoButtonColor = false,
		BackgroundColor3 = face:Lerp(dark, 0.07),
		Font = Enum.Font.GothamBold,
		LayoutOrder = 11,
		Size = UDim2.fromOffset(96, 30),
		Text = 'Reset weapon',
		TextColor3 = dark,
		TextSize = 12,
		ZIndex = 32
	})
	round(reset, UDim.new(0, 6))
	reset.MouseButton1Click:Connect(function()
		if not state.Weapon then return end

		for _, slot in slotOrder do
			api.Equip(state.Weapon, slot, nil)
		end
		paintCards()
	end)

	search:GetPropertyChangedSignal('Text'):Connect(function()
		state.Search = search.Text
		rebuild()
	end)

	local function fill()
		for _, button in weaponButtons do
			button:Destroy()
		end
		table.clear(weaponButtons)

		for index, weapon in api.Weapons do
			local button = make('TextButton', weaponList, {
				AutoButtonColor = false,
				Font = Enum.Font.GothamMedium,
				LayoutOrder = index,
				Size = UDim2.new(1, -6, 0, 28),
				Text = weapon,
				TextSize = 12,
				ZIndex = 32
			})
			round(button, UDim.new(0, 6))
			button.MouseButton1Click:Connect(function()
				state.Weapon = weapon
				rebuild()
			end)
			weaponButtons[weapon] = button
		end

		state.Weapon = state.Weapon or api.Weapons[1]
		rebuild()
	end

	return {Gui = gui, Fill = fill}
end

local function openPicker()
	if not api.Running then
		vape:CreateNotification('Cosmetics', 'Enable the module first', 5, 'alert')
		return
	end

	if not picker then
		picker = buildPicker()
		vape:Clean(picker.Gui)
	end

	picker.Fill()
	picker.Gui.Visible = not picker.Gui.Visible
end

Cosmetics = vape.Categories.Misc:CreateModule({
	Name = 'Skin Changer',
	Function = function(callback)
		if callback then
			task.spawn(function()
				if vape.ThreadFix then
					setthreadidentity(8)
				end

				local stop = startBackend()
				if stop and Cosmetics.Enabled then
					stopBackend = stop
				elseif stop then
					stop()
				elseif Cosmetics.Enabled then
					Cosmetics:Toggle()
				end
			end)
		else
			if stopBackend then
				stopBackend()
				stopBackend = nil
			end
			if picker then
				picker.Gui.Visible = false
			end
		end
	end,
	Tooltip = 'Unlocks every cosmetic and lets you wear them, only you see them'
})
-- never turned on by the saved profile, only by hand
Cosmetics.Manual = true
UnlockAll = Cosmetics:CreateToggle({
	Name = 'Unlock all',
	Function = function(callback)
		if api.Unlock then
			api.Unlock(callback)
		end
	end,
	Tooltip = 'Every cosmetic counts as yours in the game menus'
})
Cosmetics:CreateButton({
	Name = 'Open picker',
	Function = openPicker,
	Tooltip = 'Weapons, skins, wraps, charms and finishers with a preview'
})
