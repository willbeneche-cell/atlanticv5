-- Rivals: the base trims the menu and holds the shared game access, every feature has its own file in Combat, Render, Utility, World and Misc.
-- every feature file runs through this, one that fails must not take the others down with it
local run = function(func)
	-- after a wait the thread may have lost the permissions to make instances
	if shared.vape.ThreadFix then
		setthreadidentity(8)
	end

	local success, message = xpcall(func, function(failure)
		return debug.traceback(tostring(failure), 2)
	end)
	if not success then
		warn('Atlantic: a Rivals file failed: '..message)
		pcall(function()
			local log = isfile('atlanticv5/profiles/error.txt') and readfile('atlanticv5/profiles/error.txt') or ''
			writefile('atlanticv5/profiles/error.txt', log..message..'\n\n')
			shared.vape:CreateNotification('Atlantic', 'A Rivals file failed: '..message:match('^[^\n]*'), 30, 'alert')
		end)
	end
end
local vape = shared.vape
local cloneref = cloneref or function(obj)
	return obj
end
local lplr = cloneref(game:GetService('Players')).LocalPlayer
local entitylib = vape.Libraries.entity
local gameCamera = workspace.CurrentCamera

if vape.ThreadFix then
	setthreadidentity(8)
end

-- menu --

-- only the modules named here are kept in their category
local kept = {
	Blatant = {
		Spider = true,
		SpinBot = true,
		HitBoxes = true,
		MouseTP = true,
		Speed = true,
		Fly = true,
		HighJump = true
	},
	Utility = {
		AutoRejoin = true,
		Rejoin = true,
		ServerHop = true,
		StaffDetector = true,
		Panic = true,
		AntiRagdoll = true
	},
	World = {
		['Anti-AFK'] = true,
		Freecam = true
	}
}
-- these categories keep everything but the modules named here
local removed = {
	Combat = {AutoClicker = true, Reach = true},
	Render = {Search = true, Waypoints = true, Health = true, Fullbright = true}
}

local unwanted = {}
for name, module in vape.Modules do
	local keep = kept[module.Category] ~= nil and kept[module.Category][name] or false
	if removed[module.Category] then
		keep = not removed[module.Category][name]
	end

	if not keep then
		table.insert(unwanted, name)
	end
end

for _, name in unwanted do
	vape:Remove(name)
end

vape:Remove('Inventory')

-- only turned on by hand, never restored from the saved profile
vape.Modules.StaffDetector.Manual = true

for _, name in {'Combat', 'Blatant', 'Render', 'Utility', 'World'} do
	vape.Categories[name]:UpdateCount()
end

-- the legit mods have their own tab (added below), the search bar button is not needed
local legitToggle = vape.Settings.GUI.Options['Show legit mode']
if legitToggle then
	if legitToggle.Enabled then
		legitToggle:Toggle()
	end
	legitToggle.Object.Visible = false
end

vape:CreateCategory({
	Name = 'Misc',
	Icon = vape.Libraries.getvapeasset('atlanticv5/assets/new/utility.png'),
	Size = UDim2.fromOffset(15, 14)
})

vape.Dock:Add('Legit', vape.Libraries.getvapeasset('atlanticv5/assets/new/legit_switch.png'), UDim2.fromOffset(29, 16), function()
	-- same behaviour as the search bar button: the menu closes so the HUD can be placed
	vape.Categories.Main.Object.Parent.Visible = false
	vape.Legit.Window.Position = UDim2.new(0.5, -350, 0.5, -194)
	vape.Legit.Window.Visible = true
end, vape.Legit.Window)

-- skins, wraps and charms live in Misc/Cosmetics.lua

-- game access shared by the feature files --

local replicatedStorage = cloneref(game:GetService('ReplicatedStorage'))
local rivals = {}

function rivals.find(parent, path)
	for _, name in path:split('/') do
		parent = parent and parent:FindFirstChild(name)
	end

	return parent
end

function rivals.waitFor(getter, timeout)
	local deadline = os.clock() + (timeout or 90)
	while os.clock() < deadline do
		local success, value = pcall(getter)
		-- requiring a module of the game can lower the permissions of the thread
		if vape.ThreadFix then
			setthreadidentity(8)
		end
		if success and value then
			return value
		end
		task.wait(0.5)
		if vape.ThreadFix then
			setthreadidentity(8)
		end
	end
end

function rivals.require(module)
	local success, result = pcall(require, module)
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	return success and result or nil
end

-- the game's own tables are often frozen, a patch gives back what it replaced
function rivals.patch(tbl, key, replacement)
	local old = rawget(tbl, key)
	local frozen = table.isfrozen(tbl)
	if frozen and setreadonly then
		setreadonly(tbl, false)
	end

	rawset(tbl, key, replacement)
	if frozen and setreadonly then
		setreadonly(tbl, true)
	end

	return function()
		if frozen and setreadonly then
			setreadonly(tbl, false)
		end
		rawset(tbl, key, old)
		if frozen and setreadonly then
			setreadonly(tbl, true)
		end
	end
end

function rivals.scripts()
	return lplr:WaitForChild('PlayerScripts', 20)
end

-- where the game keeps the modules the features reach into
local gameModules = {
	-- ReplicatedStorage.Modules
	CONSTANTS = 'R', EnumLibrary = 'R', InputLibrary = 'R', SeasonLibrary = 'R', CosmeticLibrary = 'R', ItemLibrary = 'R',
	DuelLibrary = 'R', Utility = 'R', PlayerDataUtility = 'R', TaskLibrary = 'R', ReplicatedClass = 'R', OutOfBoundsMachine = 'R',
	-- PlayerScripts.Controllers
	PlayerDataController = 'C', MatchmakingController = 'C', LeaderboardController = 'C', FighterController = 'C',
	MechanicsController = 'C', EnemyController = 'C', ShootingRangeController = 'C', ArcadeController = 'C',
	CameraController = 'C', DuelController = 'C', ComplianceController = 'C', ControlsController = 'C',
	-- PlayerScripts.Modules
	CosmeticSlot = 'S', Crosshair = 'S', CosmeticViewportFrame = 'S', ReplicatedController = 'S', Pages = 'S',
	Gun = 'S/ItemTypes', Throwable = 'S/ItemTypes',
	-- PlayerScripts.Modules.ClientReplicatedClasses
	ClientEntity = 'K', ClientDueler = 'K', ClientFighter = 'K', ClientFighterCharacter = 'K/ClientFighter', ClientItem = 'K/ClientFighter',
	ClientViewModel = 'K/ClientFighter/ClientItem', ViewModelAnimator = 'K/ClientFighter/ClientItem/ClientViewModel',
	ItemInterfaceOther = 'K/ClientFighter/ClientItem/ItemInterface', Scope = 'K/ClientFighter/ClientItem/ItemInterface/Mouse'
}
local gameModuleNames = {ItemInterfaceOther = 'Other'}
local gameModuleCache = {}

function rivals.module(name)
	if gameModuleCache[name] then
		return gameModuleCache[name]
	end

	local place = gameModules[name]
	if not place then return end

	local scripts = rivals.scripts()
	local roots = {
		R = replicatedStorage:FindFirstChild('Modules'),
		C = scripts and scripts:FindFirstChild('Controllers'),
		S = scripts and scripts:FindFirstChild('Modules'),
		K = rivals.find(scripts, 'Modules/ClientReplicatedClasses')
	}
	local root, rest = place:match('^(%u)/?(.*)$')
	local folder = roots[root]
	local object = folder and rivals.find(folder, rest ~= '' and rest..'/'..(gameModuleNames[name] or name) or gameModuleNames[name] or name)
	local result = object and object:IsA('ModuleScript') and rivals.require(object)
	gameModuleCache[name] = result or nil

	return result
end

-- the game announces what happens to every object through ReplicatedController._ObjectChanged,
-- a packet handler may look at it, change its arguments or stop it
local namedPackets = {}
local packetRestore

local function hookPackets()
	if packetRestore then return end
	packetRestore = function() end

	task.spawn(function()
		local controller = rivals.waitFor(function()
			return rivals.module('ReplicatedController')
		end)
		local enums = rivals.module('EnumLibrary')
		local from = enums and rawget(enums, '_from_enum')
		local original = controller and rawget(controller, '_ObjectChanged')
		if not (original and from) then
			vape:CreateNotification('Atlantic', 'ReplicatedController._ObjectChanged not found, packet features are off', 8, 'alert')
			return
		end

		packetRestore = rivals.patch(controller, '_ObjectChanged', function(self, objectId, kind, ...)
			local handlers = namedPackets[from[kind]]
			if not handlers or type(objectId) ~= 'string' or not next(handlers) then
				return coroutine.wrap(original)(self, objectId, kind, ...)
			end

			local packet = {Block = false, ObjectId = objectId, EnumName = from[kind], Args = table.pack(...)}
			local identity = getthreadidentity and getthreadidentity()
			if setthreadidentity then
				setthreadidentity(8)
			end
			for _, handler in handlers do
				pcall(handler, packet)
				if packet.Block then break end
			end
			if setthreadidentity and identity then
				setthreadidentity(identity)
			end

			if packet.Block then return end
			return coroutine.wrap(original)(self, objectId, kind, table.unpack(packet.Args, 1, packet.Args.n))
		end)
	end)
end

-- name is an enum of the game, like 'ItemChanged' or 'EntityChanged'
function rivals.packet(name, handler)
	hookPackets()
	local key = {}
	namedPackets[name] = namedPackets[name] or {}
	namedPackets[name][key] = handler

	return function()
		namedPackets[name][key] = nil
	end
end

-- what an enum value of a packet stands for, like 'ShootEffect'
function rivals.enum(value)
	local enums = rivals.module('EnumLibrary')
	local from = enums and rawget(enums, '_from_enum')
	return from and from[value]
end

-- the viewmodel of the own character is moved every frame by ClientViewModel.SetCFrame,
-- the files that change the weapon or the arms all listen to it from here
local viewmodelListeners = {}
local viewmodelRestore
rivals.ThirdPerson = false

function rivals.own(viewmodel)
	local item = type(viewmodel) == 'table' and rawget(viewmodel, 'ClientItem')
	local fighter = type(item) == 'table' and rawget(item, 'ClientFighter')
	return type(fighter) == 'table' and rawget(fighter, 'Player') == lplr
end
local ownViewmodel = rivals.own

local function hookViewmodel()
	if viewmodelRestore then return end
	viewmodelRestore = function() end

	task.spawn(function()
		local scripts = rivals.scripts()
		local module = scripts and rivals.waitFor(function()
			return rivals.find(scripts, 'Modules/ClientReplicatedClasses/ClientFighter/ClientItem/ClientViewModel')
		end)
		local class = module and rivals.require(module)
		local original = class and rawget(class, 'SetCFrame')
		if not original then
			vape:CreateNotification('Atlantic', 'ClientViewModel.SetCFrame not found, viewmodel features are off', 8, 'alert')
			return
		end

		viewmodelRestore = rivals.patch(class, 'SetCFrame', function(self, cframe)
			if ownViewmodel(self) then
				rivals.Viewmodel = self
			end
			if ownViewmodel(self) and next(viewmodelListeners) then
				local model = rawget(self, 'Model')
				local offset
				for _, listener in viewmodelListeners do
					local success, result = pcall(listener, self, model, cframe)
					if success and result then
						offset = offset and offset * result or result
					end
				end

				local root = model and model.PrimaryPart
				if root and rivals.ThirdPerson then
					-- the weapon has no place in front of a camera that looks at the back
					root.CFrame = cframe * CFrame.new(0, -1000, 0)
					return
				end
				if offset and root then
					root.CFrame = cframe * offset
					return
				end
			end

			return original(self, cframe)
		end)
	end)
end

-- listener(viewmodel, model, cframe) may return an offset to apply to the weapon
function rivals.viewmodel(listener)
	hookViewmodel()
	local key = {}
	viewmodelListeners[key] = listener

	return function()
		viewmodelListeners[key] = nil
	end
end

-- what the client sends to the server when the player uses an item goes through ClientItem.Input,
-- a handler gets {Type, ObjectId, Args, Block} before it is sent
local inputHandlers = {}
local inputRestore

local function hookInput()
	if inputRestore then return end
	inputRestore = function() end

	task.spawn(function()
		local class = rivals.waitFor(function()
			return rivals.module('ClientItem')
		end)
		local input = class and rawget(class, 'Input')
		if not input then
			vape:CreateNotification('Atlantic', 'ClientItem.Input not found, the weapon handling options are off', 8, 'alert')
			return
		end

		for _, upvalue in debug.getupvalues(input) do
			if type(upvalue) == 'table' then
				for key, value in upvalue do
					if typeof(value) == 'Instance' and value:IsA('ReplicatedStorage') then
						local fake = {Remotes = {Replication = {Fighter = {UseItem = {
							FireServer = function(_, objectId, kind, args, ...)
								local packet = {Block = false, ObjectId = objectId, Type = rivals.enum(kind), Args = args}
								for _, handler in inputHandlers do
									pcall(handler, packet)
									if packet.Block then break end
								end
								if packet.Block then return end

								replicatedStorage.Remotes.Replication.Fighter.UseItem:FireServer(objectId, kind, packet.Args, ...)
							end
						}}}}}

						inputRestore = rivals.patch(upvalue, key, fake)
						return
					end
				end
			end
		end

		vape:CreateNotification('Atlantic', 'The input of the items could not be reached, the weapon handling options are off', 8, 'alert')
	end)
end

function rivals.input(handler)
	hookInput()
	local key = {}
	inputHandlers[key] = handler

	return function()
		inputHandlers[key] = nil
	end
end

-- a toggle that shows its own options when it is on
-- controls: {{key, 'Slider' | 'Dropdown' | 'ColorSlider' | 'Toggle' | 'TextBox', properties}}
function rivals.section(module, label, controls)
	local section = {Controls = {}}
	section.Toggle = module:CreateToggle({
		Name = label,
		Function = function(callback)
			for _, control in section.Controls do
				control.Object.Visible = callback
			end
		end
	})

	for _, definition in controls do
		local properties = table.clone(definition[3] or {})
		properties.Name = properties.Name or definition[1]
		-- options are saved by name, two of the same name in one module would share one entry
		if module.Options[properties.Name] then
			properties.Name = label .. ' ' .. properties.Name:lower()
		end
		properties.Darker = true
		properties.Visible = false
		section.Controls[definition[1]] = module['Create' .. definition[2]](module, properties)
	end

	function section.on()
		return section.Toggle.Enabled
	end
	function section.value(key)
		return section.Controls[key].Value
	end
	function section.color(key)
		local control = section.Controls[key]
		return Color3.fromHSV(control.Hue, control.Sat, control.Value)
	end

	return section
end

-- default properties of a color slider
function rivals.colorDefault(color)
	local hue, saturation, value = color:ToHSV()
	return {DefaultHue = hue, DefaultSat = saturation, DefaultValue = value}
end

-- while the module is on, the properties returned by compute() are held on the instance,
-- the ones that are not returned any more (and all of them at the end) go back to what the game had
function rivals.override(module, getInstance, compute)
	local heartbeat = cloneref(game:GetService('RunService')).Heartbeat
	local current
	local originals = {}

	local function restore()
		if current then
			for property, original in originals do
				pcall(function()
					current[property] = original
				end)
			end
		end

		current = nil
		table.clear(originals)
	end

	module:Clean(heartbeat:Connect(function()
		local instance = getInstance()
		if instance ~= current then
			restore()
			current = instance
		end
		if not current then return end

		local wanted = compute()
		for property, original in originals do
			if wanted[property] == nil then
				pcall(function()
					current[property] = original
				end)
				originals[property] = nil
			end
		end
		for property, value in wanted do
			pcall(function()
				if originals[property] == nil then
					originals[property] = current[property]
				end
				if current[property] ~= value then
					current[property] = value
				end
			end)
		end
	end))
	module:Clean(restore)
end

local function releaseHooks()
	table.clear(viewmodelListeners)
	table.clear(namedPackets)
	table.clear(inputHandlers)
	if inputRestore then
		inputRestore()
	end
	if viewmodelRestore then
		viewmodelRestore()
	end
	if packetRestore then
		packetRestore()
	end
end
vape:Clean(releaseHooks)

-- a teleport takes the game down and hooks left in it can crash the client: the state is
-- saved, everything is turned off and the profile is not written again
vape:Clean(lplr.OnTeleport:Connect(function()
	if vape.Teleporting then return end

	vape.Teleporting = true
	pcall(vape.Save, vape)
	local save = vape.Save
	vape.Save = function() end

	for _, module in vape.Modules do
		if module.Enabled then
			pcall(module.Toggle, module)
		end
	end
	releaseHooks()

	-- a teleport that does not happen leaves the menu usable
	task.delay(30, function()
		vape.Teleporting = nil
		vape.Save = save
	end)
end))

-- emote wheel --

local runService = cloneref(game:GetService('RunService'))
local inputService = cloneref(game:GetService('UserInputService'))
local tweenService = cloneref(game:GetService('TweenService'))
local soundService = cloneref(game:GetService('SoundService'))

-- {name, catalog emote id, music id}
local emotePages = {
	{Emotes = {
		{'Griddy', 129149402922241, 78666225605635},
		{'Renegade', 89159315725217, 137248427115861},
		{'Savage', 103409080045176, 137248427115861},
		{'Say So', 124586496099716, 1840025162},
		{'Dougie', 114756515400742, 140336894268417},
		{'Toosie Slide', 132431826795517, 140336894268417},
		{'Sturdy', 120302905807132, 74037293261598},
		{'Smeeze', 138492827713202, 74037293261598}
	}},
	{Emotes = {
		{'Default Dance', 99818263438846, 129727927754845},
		{'Orange Justice', 110064349530772, 129727927754845},
		{'Floss', 5917570207, 1844301271},
		{'Take the L', 114693924122763, 132603353628722},
		{'Electro Shuffle', 96426537876059, 1847238776},
		{'Billy Bounce', 93450937830334, 107410816015171},
		{'Whip Nae Nae', 123955691598090, 140336894268417},
		{'Dab', 124450033904654, 129727927754845}
	}},
	{Emotes = {
		{'Rat Dance', 83606297144428, 119598380829349},
		{'IShowSpeed', 83215289068456, 140336894268417},
		{'Siuuu', 107447321843426, 75459386297792},
		{'Rick Roll', 136988673134455, 6283514170},
		{'Kazotsky Kick', 91616063091292, 1839900676},
		{'Caramelldansen', 130815097772428, 83293656328683},
		{'Sigma Walk', 76652628117042, 101382134303698},
		{'Skibidi Shake', 83213430603200, 133664122932845}
	}},
	{Emotes = {
		{'Toc Toc', 132899764035296, 131436821410072},
		{'French Style', 131722032935997, 109064513755588},
		{'Tecktonik', 73657522845412, 78501744272032},
		{'Jumpstyle', 99563839802389, 1839246711},
		{'Gangnam Style', 80923445784018, 88329784011316},
		{'Macarena', 73946479113094, 74547115940194},
		{'APT', 91794290502203, 82714161279225},
		{'Soda Pop', 105669765010094, 94165558109445}
	}},
	{Emotes = {
		{'Slickback', 103789826265487, 91573311463790},
		{'Moonwalk', 128788035323021, 103883340936672},
		{'Breakdance', 119910677379813, 1836038918},
		{'Worm', 108956933782219, 1847690763},
		{'Helicopter', 80053913043265, 99103708154004}
	}}
}

local Emotes
local Music
local Volume
local showVolume
local maxVolume = 300
local DanceCamera
local wheel
local title
local slots = {}
local page = 1
local animations = {}
local track
local sound
local watcher
local request = 0
local cameraKey = 'AtlanticEmoteCamera'
local white = Color3.new(1, 1, 1)
local palette = vape.Libraries.uipallet
local face = palette.Dark and palette.Main or white
local dark = palette.Dark and palette.Text or Color3.fromRGB(35, 38, 45)

local function accentColor()
	return Color3.fromHSV(vape.GUIColor.Hue, vape.GUIColor.Sat, vape.GUIColor.Value)
end

local function tween(obj, time, props, style)
	tweenService:Create(obj, TweenInfo.new(time, style or Enum.EasingStyle.Quad), props):Play()
end

local function stopEmote()
	request += 1

	if watcher then
		watcher:Disconnect()
		watcher = nil
		runService:UnbindFromRenderStep(cameraKey)
	end

	if track then
		track:Stop(0.2)
		track = nil
	end

	if sound then
		sound:Destroy()
		sound = nil
	end
end

-- a catalog emote is a wrapper around the Animation that has to be played
local function getAnimationId(id)
	if not animations[id] then
		local success, objects = pcall(function()
			return game:GetObjects('rbxassetid://'..id)
		end)
		local object = success and objects[1]
		local animation = object and (object:IsA('Animation') and object or object:FindFirstChildWhichIsA('Animation', true))
		animations[id] = animation and animation.AnimationId
	end

	return animations[id]
end

local function danceCamera(character, root)
	if not DanceCamera.Enabled then return end
	local camera = workspace.CurrentCamera

	camera.CFrame = CFrame.lookAt((root.CFrame * CFrame.new(0, 2.5, -11)).Position, root.Position + Vector3.new(0, 0.5, 0))

	-- first person hides the own body, show it while dancing
	for _, part in character:GetDescendants() do
		if part:IsA('BasePart') or part:IsA('Decal') then
			part.LocalTransparencyModifier = 0
		end
	end
end

-- a file the player put in atlanticv5/emotes replaces the default music
local soundFolder = 'atlanticv5/emotes'
if makefolder and isfolder and not isfolder(soundFolder) then
	makefolder(soundFolder)
end

-- other file names accepted for an emote, compared without case, spaces or symbols
local soundAliases = {
	siuuu = 'sui',
	sigmawalk = 'sigmaboy',
	breakdance = 'breakdown',
	skibidishake = 'skibidi'
}

local function simplify(name)
	return (name:lower():gsub('[^%a%d]', ''))
end

local function findSound(emote)
	if not (listfiles and isfolder and isfolder(soundFolder)) then return end
	local wanted = simplify(emote)

	for _, file in listfiles(soundFolder) do
		-- %w and not %a: "mp3" has a digit in it
		local name, extension = file:match('([^/\\]+)%.(%w+)$')
		extension = extension and extension:lower()

		if extension == 'mp3' or extension == 'ogg' then
			local found = simplify(name)
			if found == wanted or found == soundAliases[wanted] then
				return file
			end
		end
	end
end

-- generated loops kept in the repository, apart from the player's own files
local function getPlaceholder(name)
	if not (writefile and isfile and makefolder and isfolder) then return end
	local folder = soundFolder..'/placeholders'
	local file = folder..'/'..name..'.mp3'

	if not isfile(file) then
		local data
		-- emotes/loops holds a generated loop per emote, so that none stays silent
		for _, repoFolder in {'/emotes/', '/emotes/loops/'} do
			local success, body = pcall(function()
				local commit = (readfile('atlanticv5/profiles/commit.txt'):gsub('%s+', ''))
				return game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..commit..repoFolder..(name:gsub(' ', '%%20'))..'.mp3', true)
			end)

			-- an mp3 starts with an ID3 tag or a frame marker, an error page does not
			if success and (body:sub(1, 3) == 'ID3' or body:byte(1) == 255) then
				data = body
				break
			end
		end
		if not data then return end

		if not isfolder(folder) then
			makefolder(folder)
		end
		writefile(file, data)
	end

	return file
end

local function getMusic(emote)
	local custom = getcustomasset or getsynasset
	local file = custom and (findSound(emote[1]) or getPlaceholder(emote[1]))
	if file then
		local success, asset = pcall(custom, file)
		if success then
			return asset
		end
	end

	return 'rbxassetid://'..emote[3]
end

local function playEmote(emote)
	stopEmote()
	local current = request

	local animationId = getAnimationId(emote[2])
	if current ~= request then return end

	local character = lplr.Character
	local humanoid = character and character:FindFirstChildOfClass('Humanoid')
	local root = humanoid and humanoid.RootPart
	if not animationId or not root then
		vape:CreateNotification('Emotes', 'Could not load '..emote[1], 6, 'alert')
		return
	end

	local animation = Instance.new('Animation')
	animation.AnimationId = animationId
	local success, loaded = pcall(function()
		return (humanoid:FindFirstChildOfClass('Animator') or humanoid):LoadAnimation(animation)
	end)
	if not success then
		vape:CreateNotification('Emotes', emote[1]..' is not allowed in this game', 6, 'alert')
		return
	end

	track = loaded
	track.Priority = Enum.AnimationPriority.Action4
	track.Looped = true
	track:Play(0.2)

	runService:BindToRenderStep(cameraKey, Enum.RenderPriority.Last.Value, function()
		danceCamera(character, root)
	end)

	-- moving, jumping or dying ends the dance
	watcher = runService.Heartbeat:Connect(function()
		if lplr.Character ~= character or humanoid.Health <= 0 or humanoid.MoveDirection.Magnitude > 0.1 or humanoid.Jump then
			stopEmote()
		end
	end)

	if Music.Enabled then
		local soundId = getMusic(emote)
		if current ~= request then return end

		sound = Instance.new('Sound')
		sound.SoundId = soundId
		sound.Looped = true
		sound.Volume = Volume.Value / 100
		sound.Parent = soundService
		sound:Play()
	end
end

local function showPage(index)
	page = (index - 1) % #emotePages + 1
	title.Text = page..' / '..#emotePages

	for slot, button in slots do
		-- the last page is not full
		local emote = emotePages[page].Emotes[slot]
		button.Visible = emote ~= nil
		button.Text = emote and emote[1] or ''
		local scale = button:FindFirstChildOfClass('UIScale')
		scale.Scale = 0.4
		task.delay((slot - 1) * 0.02, tween, scale, 0.25, {Scale = 1}, Enum.EasingStyle.Back)
	end
end

local function make(class, parent, props)
	local obj = Instance.new(class)
	for name, value in props do
		obj[name] = value
	end
	obj.Parent = parent

	return obj
end

local function round(parent, radius)
	make('UICorner', parent, {CornerRadius = radius or UDim.new(1, 0)})
end

local function wheelButton(parent, position, size, text, onClick)
	local button = make('TextButton', parent, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		AutoLocalize = false,
		BackgroundColor3 = face,
		Font = Enum.Font.GothamBold,
		Position = position,
		Size = size,
		Text = text,
		TextColor3 = dark,
		TextSize = 14,
		TextWrapped = true,
		ZIndex = 23
	})
	round(button, UDim.new(0, 16))
	local scale = make('UIScale', button, {})

	button.MouseEnter:Connect(function()
		tween(button, 0.15, {BackgroundColor3 = accentColor(), TextColor3 = white})
		tween(scale, 0.2, {Scale = 1.15}, Enum.EasingStyle.Back)
	end)

	button.MouseLeave:Connect(function()
		tween(button, 0.15, {BackgroundColor3 = face, TextColor3 = dark})
		tween(scale, 0.15, {Scale = 1})
	end)

	button.MouseButton1Click:Connect(onClick)

	return button
end

-- volume bar under the wheel buttons, drives the module's Volume slider
local function addVolumeBar()
	local bar = make('TextButton', wheel, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = face,
		Position = UDim2.new(0.5, 0, 0.5, 112),
		Size = UDim2.fromOffset(132, 38),
		Text = '',
		ZIndex = 23
	})
	round(bar, UDim.new(0, 12))
	local label = make('TextLabel', bar, {
		AutoLocalize = false,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Position = UDim2.fromOffset(0, 3),
		Size = UDim2.new(1, 0, 0, 20),
		TextColor3 = dark,
		TextSize = 13,
		ZIndex = 24
	})
	local rail = make('Frame', bar, {
		BackgroundColor3 = face:Lerp(dark, 0.18),
		BorderSizePixel = 0,
		Position = UDim2.new(0, 12, 1, -11),
		Size = UDim2.new(1, -24, 0, 5),
		ZIndex = 24
	})
	round(rail)
	local fill = make('Frame', rail, {
		BorderSizePixel = 0,
		ZIndex = 25
	})
	round(fill)

	showVolume = function(value)
		label.Text = 'Volume '..value..'%'
		fill.BackgroundColor3 = accentColor()
		fill.Size = UDim2.fromScale(math.clamp(value / maxVolume, 0, 1), 1)
	end
	showVolume(Volume.Value)

	local function setFrom(x, released)
		if vape.ThreadFix then
			setthreadidentity(8)
		end

		local position = math.clamp((x - rail.AbsolutePosition.X) / rail.AbsoluteSize.X, 0, 1)
		Volume:SetValue(math.floor(position * maxVolume + 0.5), nil, released)
	end

	bar.InputBegan:Connect(function(input)
		local touch = input.UserInputType == Enum.UserInputType.Touch
		if not touch and input.UserInputType ~= Enum.UserInputType.MouseButton1 then return end

		local move = inputService.InputChanged:Connect(function(moved)
			if moved.UserInputType == (touch and Enum.UserInputType.Touch or Enum.UserInputType.MouseMovement) then
				setFrom(moved.Position.X)
			end
		end)
		local release
		release = input.Changed:Connect(function()
			if input.UserInputState == Enum.UserInputState.End then
				move:Disconnect()
				release:Disconnect()
				setFrom(input.Position.X, true)
			end
		end)

		setFrom(input.Position.X)
	end)
end

local function buildWheel()
	-- a modal button frees the mouse even in first person
	wheel = make('TextButton', vape.gui, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoButtonColor = false,
		BackgroundColor3 = Color3.fromRGB(20, 24, 32),
		BackgroundTransparency = 0.35,
		Modal = true,
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(470, 470),
		Text = '',
		Visible = false,
		ZIndex = 21
	})
	round(wheel)
	make('UIScale', wheel, {})
	local ring = make('UIStroke', wheel, {Color = white, Thickness = 2, Transparency = 0.5})
	ring.ApplyStrokeMode = Enum.ApplyStrokeMode.Border

	for slot = 1, 8 do
		local angle = math.rad((slot - 1) * 45 - 90)
		slots[slot] = wheelButton(wheel, UDim2.new(0.5, math.cos(angle) * 170, 0.5, math.sin(angle) * 170), UDim2.fromOffset(100, 62), '', function()
			local emote = emotePages[page].Emotes[slot]
			if Emotes.Enabled then
				Emotes:Toggle()
			end
			task.spawn(playEmote, emote)
		end)
	end

	title = make('TextLabel', wheel, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		AutoLocalize = false,
		BackgroundTransparency = 1,
		Font = Enum.Font.GothamBold,
		Position = UDim2.new(0.5, 0, 0.5, -28),
		Size = UDim2.fromOffset(170, 48),
		TextColor3 = white,
		TextSize = 17,
		ZIndex = 23
	})
	wheelButton(wheel, UDim2.new(0.5, -48, 0.5, 20), UDim2.fromOffset(40, 40), '<', function()
		showPage(page - 1)
	end)
	wheelButton(wheel, UDim2.new(0.5, 48, 0.5, 20), UDim2.fromOffset(40, 40), '>', function()
		showPage(page + 1)
	end)
	wheelButton(wheel, UDim2.new(0.5, 0, 0.5, 70), UDim2.fromOffset(76, 30), 'Stop', function()
		stopEmote()
		if Emotes.Enabled then
			Emotes:Toggle()
		end
	end)

	addVolumeBar()

	vape:Clean(wheel)
	vape:Clean(inputService.InputChanged:Connect(function(input)
		if wheel.Visible and input.UserInputType == Enum.UserInputType.MouseWheel then
			showPage(page + (input.Position.Z > 0 and -1 or 1))
		end
	end))
end

local mouseIcon

Emotes = vape.Categories.Misc:CreateModule({
	Name = 'Emotes',
	Function = function(callback)
		if vape.ThreadFix then
			setthreadidentity(8)
		end

		if callback then
			if not wheel then
				buildWheel()
			end

			mouseIcon = inputService.MouseIconEnabled
			inputService.MouseIconEnabled = true

			local size = math.min(workspace.CurrentCamera.ViewportSize.Y / 800, 1)
			local scale = wheel:FindFirstChildOfClass('UIScale')
			scale.Scale = size * 0.6
			wheel.Rotation = -25
			wheel.Visible = true
			tween(scale, 0.3, {Scale = size}, Enum.EasingStyle.Back)
			tween(wheel, 0.3, {Rotation = 0}, Enum.EasingStyle.Back)
			showPage(page)
		elseif wheel then
			wheel.Visible = false
			if mouseIcon ~= nil then
				inputService.MouseIconEnabled = mouseIcon
			end
		end
	end,
	Tooltip = 'Bind a key to open the emote wheel, move to stop dancing'
})
Music = Emotes:CreateToggle({
	Name = 'Music',
	Default = true,
	Function = function(callback)
		if sound then
			sound.Volume = callback and Volume.Value / 100 or 0
		end
	end,
	Tooltip = 'Only you can hear it'
})
Volume = Emotes:CreateSlider({
	Name = 'Volume',
	Min = 0,
	Max = maxVolume,
	Default = 50,
	Suffix = '%',
	Function = function(value)
		if sound then
			sound.Volume = value / 100
		end
		if showVolume then
			showVolume(value)
		end
	end
})
-- a volume saved at the old maximum (100) must not jump to the new one
Volume.Load = function(self, data)
	self:SetValue(data.Value, nil, true)
end
DanceCamera = Emotes:CreateToggle({
	Name = 'Dance camera',
	Default = true,
	Tooltip = 'Shows your character from the front while dancing'
})

vape:Clean(stopEmote)


run(function()
	-- Weapon handling: recoil, spread, automatic fire, aim speed, cooldowns, melee range and grenade fuses.
	-- Every option is its own toggle, the ones that stay off leave the weapon as the game made it.
	local WeaponHandling
	local sections = {}
	
	local function percentage(label, name, low, high, default)
		return rivals.section(WeaponHandling, label, {{'Percentage', 'Slider', {Min = low, Max = high, Default = default, Suffix = '%'}}})
	end
	
	WeaponHandling = vape.Categories.Combat:CreateModule({
		Name = 'WeaponHandling',
		Function = function(callback)
			rivals.handling(callback)
		end,
		Tooltip = 'Recoil, spread, aim speed, cooldowns, melee range and grenade fuse of your weapons'
	})
	
	-- aim and fire
	sections.Recoil = percentage('Reduce recoil', 'Recoil', 0, 100, 75)
	sections.Spread = rivals.section(WeaponHandling, 'Remove spread', {})
	sections.Automatic = rivals.section(WeaponHandling, 'Automatic fire', {})
	sections.AimSpeed = percentage('Aim speed override', 'AimSpeed', 50, 500, 300)
	-- cooldowns
	sections.FireCooldown = percentage('Fire cooldown override', 'FireCooldown', 0, 100, 25)
	sections.AimCooldown = percentage('Aim cooldown override', 'AimCooldown', 1, 100, 50)
	sections.MeleeCooldown = percentage('Melee cooldown override', 'MeleeCooldown', 0, 100, 25)
	sections.DashCooldown = percentage('Dash cooldown override', 'DashCooldown', 0, 100, 25)
	-- melee
	sections.MeleeRange = rivals.section(WeaponHandling, 'Extend melee range', {
		{'Range', 'Slider', {Min = 5, Max = 20, Default = 10}}
	})
	-- grenades
	sections.Fuse = rivals.section(WeaponHandling, 'Fuse override', {
		{'Explode on', 'Dropdown', {List = {'Impact', 'Throw'}}},
		{'Remove fuse', 'Toggle', {}}
	})
	
	-- the fields of Info that are changed, with the way each one is made from the original
	local function scale(section, factor)
		return function(original)
			if section.on() and original ~= nil then
				return original * factor(section.value('Percentage'))
			end
	
			return original
		end
	end
	
	local changes = {
		ShootRecoil = scale(sections.Recoil, function(value)
			return 1 - value / 100
		end),
		AimSpeed = scale(sections.AimSpeed, function(value)
			return value / 100
		end),
		ShootCooldown = scale(sections.FireCooldown, function(value)
			return value / 100
		end),
		AttackCooldown = scale(sections.MeleeCooldown, function(value)
			return value / 100
		end),
		DashCooldown = scale(sections.DashCooldown, function(value)
			return value / 100
		end),
		InputSpammingEnabled = function(original)
			if sections.Automatic.on() and type(original) == 'table' then
				local copy = table.clone(original)
				copy.StartShooting = 0
				copy.StartReloading = 0
				return copy
			end
	
			return original
		end
	}
	
	local originals = setmetatable({}, {__mode = 'k'})
	local equipHooks = setmetatable({}, {__mode = 'k'})
	local running = false
	
	local function heldItem()
		local viewmodel = rivals.Viewmodel
		local success, item = pcall(function()
			return viewmodel and viewmodel.ClientItem
		end)
	
		return success and type(item) == 'table' and item or nil
	end
	
	local function infoOf(item)
		local info = item and rawget(item, 'Info')
		return type(info) == 'table' and info or nil
	end
	
	local function applyInfo(info)
		local base = originals[info]
		if not base then
			base = {}
			for field in changes do
				base[field] = {Value = rawget(info, field)}
			end
			originals[info] = base
		end
	
		for field, change in changes do
			local wanted = change(base[field].Value)
			if rawget(info, field) ~= wanted then
				pcall(rawset, info, field, wanted)
			end
		end
	end
	
	-- the aim cooldown is part of the equip cooldown, only StartAiming gets the shorter one
	local function hookEquip(item)
		if equipHooks[item] then return end
	
		local oldMetatable = getmetatable(item)
		local index = oldMetatable and rawget(oldMetatable, '__index')
		if not index then return end
	
		local record = {OldMetatable = oldMetatable, Cooldown = rawget(item, '_equip_cooldown')}
		local aimCooldown = record.Cooldown
		equipHooks[item] = record
	
		setmetatable(item, {
			__index = function(_, key)
				if key == '_equip_cooldown' then
					if sections.AimCooldown.on() and debug.info(3, 'n') == 'StartAiming' then
						return aimCooldown
					end
	
					return record.Cooldown
				end
	
				if type(index) == 'function' then
					return index(item, key)
				end
	
				return index[key]
			end,
			__newindex = function(self, key, value)
				if key == '_equip_cooldown' then
					local now = tick()
					aimCooldown = now + (value - now) * (sections.AimCooldown.value('Percentage') / 100)
					record.Cooldown = value
					return
				end
	
				rawset(self, key, value)
			end
		})
		rawset(item, '_equip_cooldown', nil)
	end
	
	local function unhookEquip()
		for item, record in equipHooks do
			setmetatable(item, record.OldMetatable)
			rawset(item, '_equip_cooldown', record.Cooldown)
		end
	
		table.clear(equipHooks)
	end
	
	local function decodeCFrame(data)
		if type(data) ~= 'table' then return end
	
		local values = {}
		for index = 0, 5 do
			values[index] = data[string.char(index)]
			if type(values[index]) ~= 'number' then return end
		end
	
		return CFrame.new(values[0], values[1], values[2]) * CFrame.fromOrientation(values[3], values[4], values[5])
	end
	
	local function encodeCFrame(cframe)
		local x, y, z = cframe:ToOrientation()
	
		return {
			['\0'] = cframe.X, ['\1'] = cframe.Y, ['\2'] = cframe.Z,
			['\3'] = x, ['\4'] = y, ['\5'] = z
		}
	end
	
	local function closestEnemy(position, range)
		local closest, distance = nil, range
		for _, entity in entitylib.List do
			if entity.Targetable and entity.Health > 0 and entity.RootPart and entitylib.isVulnerable(entity) then
				local away = (entity.RootPart.Position - position).Magnitude
				if away < distance then
					closest, distance = entity.RootPart, away
				end
			end
		end
	
		return closest
	end
	
	-- how long a thrown grenade takes to reach what it is aimed at
	local function impactFuse(visual)
		local last = rawget(visual, '_last_args')
		local step = last and last[4] or 0.05
		local sphere = rawget(visual, '_impact_sphere')
		local segments = rawget(visual, '_segments')
		if not (sphere and segments) then return end
	
		for index, segment in segments do
			if segment.CFrame == sphere.CFrame then
				return (index - 2) * step
			end
		end
	end
	
	local trajectory
	local fuseConstant
	
	local function removeFuse(enable)
		local throwable = rivals.module('Throwable')
		local method = throwable and rawget(throwable, '_StartThrow')
		if not method then return end
	
		if enable and not fuseConstant then
			for index, constant in debug.getconstants(method) do
				if constant == '_cook_detonate_delay' then
					debug.setconstant(method, index, '\0')
					fuseConstant = function()
						debug.setconstant(method, index, '_cook_detonate_delay')
					end
					return
				end
			end
		elseif not enable and fuseConstant then
			fuseConstant()
			fuseConstant = nil
		end
	end
	
	local function handleInput(packet)
		local item = heldItem()
		local kind = item and rawget(item, '__type')
		local args = packet.Args
		if type(args) ~= 'table' then return end
	
		if packet.Type == 'StartShooting' and kind == 'Gun' and sections.Spread.on() then
			args['\2'] = true
		end
	
		if (packet.Type == 'StartShooting' or packet.Type == 'StartAiming') and kind == 'Melee' and sections.MeleeRange.on() then
			local aim = args['\1']
			local origin = type(aim) == 'table' and decodeCFrame(aim['\0'])
			local target = origin and closestEnemy(origin.Position, sections.MeleeRange.value('Range'))
			if target then
				local cframe = encodeCFrame(CFrame.new(target.Position) * CFrame.fromOrientation(-math.pi / 2, 0, 0))
				aim['\0'] = cframe
				aim['\1'] = table.clone(cframe)
			end
		end
	
		if kind == 'Throwable' and sections.Fuse.on() and type(rawget(item, 'Info')) == 'table' and rawget(item, 'Info').CanCook then
			if packet.Type == 'StartShooting' or packet.Type == 'StartAiming' then
				trajectory = rawget(item, '_trajectory_visual')
				if sections.Fuse.Controls['Remove fuse'].Enabled then
					rawset(item, '_cook_detonate_delay', nil)
				end
			elseif packet.Type == 'FinishShooting' or packet.Type == 'FinishAiming' then
				if sections.Fuse.value('Explode on') == 'Throw' then
					args['\3'] = 0
				else
					args['\3'] = trajectory and impactFuse(trajectory) or args['\3']
				end
				trajectory = nil
			end
		end
	end
	
	function rivals.handling(enable)
		if enable and not running then
			running = true
			local stopInput = rivals.input(handleInput)
			local stopViewmodel = rivals.viewmodel(function()
				local item = heldItem()
				local info = infoOf(item)
				if info then
					applyInfo(info)
				end
				if item and sections.AimCooldown.on() then
					hookEquip(item)
				elseif item and equipHooks[item] and not sections.AimCooldown.on() then
					unhookEquip()
				end
			end)
	
			WeaponHandling:Clean(function()
				running = false
				stopInput()
				stopViewmodel()
				unhookEquip()
				removeFuse(false)
				for info, base in originals do
					for field, original in base do
						pcall(rawset, info, field, original.Value)
					end
				end
				table.clear(originals)
			end)
			WeaponHandling:Clean(runService.Heartbeat:Connect(function()
				removeFuse(sections.Fuse.on() and sections.Fuse.Controls['Remove fuse'].Enabled)
			end))
		end
	end
	
end)

run(function()
	-- A beam from the muzzle to where each of your shots goes.
	local BulletTracers
	local Style
	local Color
	local Width
	local TextureLength
	local TextureSpeed
	local Lifetime
	local FadeTime
	local Emission
	local Glow
	local Expand
	local ExpandSpeed
	local ExpandDamper
	
	local textures = {
		Plain = '',
		Beam = 'rbxassetid://12781852245',
		Lightning = 'rbxassetid://446111271',
		Trail = 'rbxassetid://6419989824',
		Zigzag = 'rbxassetid://1274380363',
		Heartrate = 'rbxassetid://5830549480',
		Chain = 'rbxassetid://9632168658',
		Glitch = 'rbxassetid://8089467613',
		Swirl = 'rbxassetid://5638168605'
	}
	local styleNames = {'Plain', 'Beam', 'Lightning', 'Trail', 'Zigzag', 'Heartrate', 'Chain', 'Glitch', 'Swirl'}
	local idFields = {'ObjectID', 'ObjectId', 'ID', 'Id', '_object_id', '_id'}
	local tracers = {}
	local reported
	
	local function isOwnItem(id)
		local viewmodel = rivals.Viewmodel
		local item = type(viewmodel) == 'table' and rawget(viewmodel, 'ClientItem')
		if type(item) ~= 'table' then return false end
	
		for _, field in idFields do
			if rawget(item, field) == id then
				return true
			end
		end
	
		if not reported then
			reported = true
			print('[Bullet Tracers] a shot of item '..tostring(id)..' is not yours, the fields of your item are:')
			for key, value in item do
				if type(value) ~= 'table' and type(value) ~= 'function' then
					print('   '..tostring(key)..' = '..tostring(value))
				end
			end
		end
	
		return false
	end
	
	local function spawnTracer(start, finish)
		local first = Instance.new('Attachment')
		first.WorldPosition = start
		first.Parent = workspace.Terrain
		local second = Instance.new('Attachment')
		second.WorldPosition = start
		second.Parent = workspace.Terrain
	
		local beam = Instance.new('Beam')
		beam.Attachment0 = first
		beam.Attachment1 = second
		beam.Color = ColorSequence.new(Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
		beam.Width0 = Width.Value
		beam.Width1 = Width.Value
		beam.FaceCamera = true
		beam.LightEmission = Emission.Value
		beam.LightInfluence = 0
		-- the glow slider goes from 1 to 25, the brightness of a beam from 1 to 10000
		beam.Brightness = 10000 ^ ((Glow.Value - 1) / 24)
		beam.Transparency = NumberSequence.new(0)
	
		local texture = textures[Style.Value]
		if texture and texture ~= '' then
			beam.Texture = texture
			beam.TextureLength = TextureLength.Value
			beam.TextureSpeed = TextureSpeed.Value
		end
		beam.Parent = workspace.Terrain
	
		local expanding = Expand.Enabled
		if not expanding then
			second.WorldPosition = finish
		end
	
		table.insert(tracers, {
			Beam = beam,
			First = first,
			Second = second,
			Start = start,
			Finish = finish,
			Age = 0,
			Expanding = expanding,
			Progress = 0,
			Velocity = 0,
			Lifetime = Lifetime.Value,
			Fade = FadeTime.Value,
			Speed = ExpandSpeed.Value,
			Damper = ExpandDamper.Value
		})
	end
	
	local function destroyTracer(tracer)
		tracer.Beam:Destroy()
		tracer.First:Destroy()
		tracer.Second:Destroy()
	end
	
	BulletTracers = vape.Categories.Render:CreateModule({
		Name = 'BulletTracers',
		Function = function(callback)
			if callback then
				BulletTracers:Clean(rivals.packet('ItemChanged', function(packet)
					if rivals.enum(packet.Args[2]) ~= 'ShootEffect' or not isOwnItem(packet.Args[1]) then return end
	
					local viewmodel = rivals.Viewmodel
					local success, muzzle = pcall(viewmodel.GetMuzzlePosition, viewmodel)
					local shots = packet.Args[3]
					if not success or typeof(muzzle) ~= 'Vector3' or type(shots) ~= 'table' then return end
	
					local start = muzzle + workspace.CurrentCamera.CFrame.LookVector
					for _, shot in shots do
						if typeof(shot['\0']) == 'Vector3' then
							spawnTracer(start, shot['\0'])
						end
					end
				end))
	
				BulletTracers:Clean(runService.RenderStepped:Connect(function(delta)
					for index = #tracers, 1, -1 do
						local tracer = tracers[index]
						tracer.Age += delta
	
						if tracer.Expanding then
							-- a spring pulls the far end of the beam to the target
							local push = (1 - tracer.Progress) * tracer.Speed * tracer.Speed - tracer.Velocity * 2 * tracer.Damper * tracer.Speed
							tracer.Velocity += push * delta
							tracer.Progress = math.min(tracer.Progress + tracer.Velocity * delta, 1)
							tracer.Second.WorldPosition = tracer.Start:Lerp(tracer.Finish, tracer.Progress)
						end
	
						if tracer.Age >= tracer.Lifetime then
							tracer.Beam.Transparency = NumberSequence.new(tracer.Fade > 0 and math.clamp((tracer.Age - tracer.Lifetime) / tracer.Fade, 0, 1) or 1)
						end
	
						if tracer.Age >= tracer.Lifetime + tracer.Fade then
							destroyTracer(tracer)
							table.remove(tracers, index)
						end
					end
				end))
			else
				for _, tracer in tracers do
					destroyTracer(tracer)
				end
				table.clear(tracers)
			end
		end,
		Tooltip = 'Draws a beam for every shot you fire'
	})
	Style = BulletTracers:CreateDropdown({
		Name = 'Style',
		List = styleNames
	})
	Color = BulletTracers:CreateColorSlider({
		Name = 'Color',
		DefaultHue = 0.52,
		DefaultSat = 0.5
	})
	Width = BulletTracers:CreateSlider({
		Name = 'Width',
		Min = 0.02,
		Max = 0.5,
		Default = 0.06,
		Decimal = 100
	})
	TextureLength = BulletTracers:CreateSlider({
		Name = 'Texture length',
		Min = 0.5,
		Max = 20,
		Default = 4,
		Decimal = 10
	})
	TextureSpeed = BulletTracers:CreateSlider({
		Name = 'Texture speed',
		Min = 0,
		Max = 10,
		Default = 1,
		Decimal = 10
	})
	Lifetime = BulletTracers:CreateSlider({
		Name = 'Lifetime',
		Min = 0.1,
		Max = 5,
		Default = 0.8,
		Decimal = 10,
		Suffix = 's'
	})
	FadeTime = BulletTracers:CreateSlider({
		Name = 'Fade time',
		Min = 0,
		Max = 5,
		Default = 0.35,
		Decimal = 100,
		Suffix = 's'
	})
	Emission = BulletTracers:CreateSlider({
		Name = 'Emission',
		Min = 0,
		Max = 1,
		Default = 1,
		Decimal = 100
	})
	Glow = BulletTracers:CreateSlider({
		Name = 'Glow',
		Min = 1,
		Max = 25,
		Default = 1
	})
	Expand = BulletTracers:CreateToggle({
		Name = 'Expand',
		Default = true,
		Function = function(callback)
			-- the sliders do not exist yet when the toggle starts on
			if ExpandSpeed and ExpandDamper then
				ExpandSpeed.Object.Visible = callback
				ExpandDamper.Object.Visible = callback
			end
		end,
		Tooltip = 'The beam travels to the target instead of appearing whole'
	})
	ExpandSpeed = BulletTracers:CreateSlider({
		Name = 'Expand speed',
		Min = 1,
		Max = 60,
		Default = 18,
		Darker = true
	})
	ExpandDamper = BulletTracers:CreateSlider({
		Name = 'Expand damper',
		Min = 0.1,
		Max = 1,
		Default = 0.7,
		Decimal = 100,
		Darker = true
	})
	
end)

run(function()
	-- Field of view, the overlays of the game, stretched resolution and third person.
	-- field of view --
	
	local CameraFOV
	local FOVValue
	local fovConnection
	
	local function applyFOV()
		local camera = workspace.CurrentCamera
		if camera and CameraFOV.Enabled and camera.FieldOfView ~= FOVValue.Value then
			camera.FieldOfView = FOVValue.Value
		end
	end
	
	CameraFOV = vape.Categories.Render:CreateModule({
		Name = 'CameraFOV',
		Function = function(callback)
			if callback then
				-- the game sets its own field of view when you aim, it is put back right away
				CameraFOV:Clean(runService.RenderStepped:Connect(applyFOV))
				local function bind()
					if fovConnection then
						fovConnection:Disconnect()
					end
	
					local camera = workspace.CurrentCamera
					if camera then
						fovConnection = camera:GetPropertyChangedSignal('FieldOfView'):Connect(applyFOV)
					end
				end
				bind()
				CameraFOV:Clean(workspace:GetPropertyChangedSignal('CurrentCamera'):Connect(bind))
				CameraFOV:Clean(function()
					if fovConnection then
						fovConnection:Disconnect()
						fovConnection = nil
					end
				end)
			end
		end,
		Tooltip = 'Changes the field of view, even when you aim'
	})
	FOVValue = CameraFOV:CreateSlider({
		Name = 'Field of view',
		Min = 30,
		Max = 120,
		Default = 90,
		Function = applyFOV
	})
	
	-- overlays of the game --
	
	local Overlays
	local Flashbang
	local Burn
	local AdsVignette
	local ScopeOverlay
	local ScopeReticle
	local Hitmarker
	local overlayRestores = {}
	local hitmarkers = {}
	
	local function setScope()
		local scope = rivals.module('Scope')
		local original = scope and rawget(scope, 'SetActive')
		local hide = Overlays.Enabled and (ScopeOverlay.Enabled or ScopeReticle.Enabled)
	
		if hide and not overlayRestores.Scope and original then
			overlayRestores.Scope = rivals.patch(scope, 'SetActive', function(self, ...)
				coroutine.wrap(original)(self, ...)
				if not rawget(self, '_is_scope_active') then return end
	
				local circle, blur, reticle = rawget(self, 'CircleFrame'), rawget(self, 'BlurFrame'), rawget(self, 'ReticleContainer')
				if circle and blur then
					circle.Visible = not (Overlays.Enabled and ScopeOverlay.Enabled)
					blur.Visible = circle.Visible
				end
				if reticle then
					reticle.Visible = not (Overlays.Enabled and ScopeReticle.Enabled)
				end
			end)
		elseif not hide and overlayRestores.Scope then
			overlayRestores.Scope()
			overlayRestores.Scope = nil
		end
	end
	
	local function setVignette()
		local other = rivals.module('ItemInterfaceOther')
		local update = other and rawget(other, 'Update')
		local hide = Overlays.Enabled and AdsVignette.Enabled
	
		-- the vignette is drawn when a value is under a constant of Update, no value gets over 999
		if hide and not overlayRestores.Vignette and update then
			local original = debug.getconstant(update, 2)
			debug.setconstant(update, 2, 999)
			overlayRestores.Vignette = function()
				debug.setconstant(update, 2, original)
			end
		elseif not hide and overlayRestores.Vignette then
			overlayRestores.Vignette()
			overlayRestores.Vignette = nil
		end
	end
	
	local function syncOverlays()
		task.spawn(function()
			setScope()
			setVignette()
		end)
	end
	
	local function findHitmarkers()
		table.clear(hitmarkers)
		local gui = lplr:FindFirstChildOfClass('PlayerGui')
		if gui then
			for _, object in gui:GetDescendants() do
				if object.Name == 'Hitmarker' and object:IsA('GuiObject') then
					table.insert(hitmarkers, object)
				end
			end
		end
	end
	
	Overlays = vape.Categories.Render:CreateModule({
		Name = 'GameplayOverlays',
		Function = function(callback)
			if callback then
				Overlays:Clean(rivals.packet('ItemChanged', function(packet)
					if Flashbang.Enabled and rivals.enum(packet.Args[2]) == 'BlindEffect' then
						packet.Block = true
					end
				end))
				Overlays:Clean(rivals.packet('EntityChanged', function(packet)
					if Burn.Enabled and rivals.enum(packet.Args[1]) == 'BurnEffect' then
						packet.Block = true
					end
				end))
	
				local nextSearch = 0
				Overlays:Clean(runService.RenderStepped:Connect(function()
					if not Hitmarker.Enabled then return end
	
					if os.clock() > nextSearch then
						nextSearch = os.clock() + 1
						findHitmarkers()
					end
					for _, object in hitmarkers do
						if object.Visible then
							object.Visible = false
						end
					end
				end))
			else
				for _, object in hitmarkers do
					object.Visible = true
				end
				table.clear(hitmarkers)
			end
	
			syncOverlays()
		end,
		Tooltip = 'Hides screen effects of the game'
	})
	Flashbang = Overlays:CreateToggle({Name = 'Hide flashbang effect'})
	Burn = Overlays:CreateToggle({Name = 'Hide burn effect'})
	AdsVignette = Overlays:CreateToggle({Name = 'Hide ADS vignette', Function = syncOverlays})
	ScopeOverlay = Overlays:CreateToggle({Name = 'Hide scope overlay', Function = syncOverlays})
	ScopeReticle = Overlays:CreateToggle({Name = 'Hide scope reticle', Function = syncOverlays})
	Hitmarker = Overlays:CreateToggle({
		Name = 'Hide hitmarker',
		Function = function(callback)
			if not callback then
				for _, object in hitmarkers do
					object.Visible = true
				end
			end
		end
	})
	
	-- stretched resolution --
	
	local Stretched
	local StretchX
	local StretchY
	
	Stretched = vape.Categories.Render:CreateModule({
		Name = 'StretchedResolution',
		Function = function(callback)
			if callback then
				runService:BindToRenderStep('AtlanticStretch', Enum.RenderPriority.Last.Value, function()
					local camera = workspace.CurrentCamera
					-- the rotation part of a CFrame scales the picture
					camera.CFrame *= CFrame.new(0, 0, 0, StretchX.Value, 0, 0, 0, StretchY.Value, 0, 0, 0, 1)
				end)
			else
				runService:UnbindFromRenderStep('AtlanticStretch')
			end
		end,
		Tooltip = 'Squeezes the picture like a lower stretched resolution'
	})
	StretchX = Stretched:CreateSlider({
		Name = 'X scale',
		Min = 0.01,
		Max = 1,
		Default = 1,
		Decimal = 100
	})
	StretchY = Stretched:CreateSlider({
		Name = 'Y scale',
		Min = 0.01,
		Max = 1,
		Default = 0.7,
		Decimal = 100
	})
	
	-- third person --
	
	local ThirdPerson
	local RayCheck
	local ShowReplica
	local OffsetX
	local OffsetY
	local OffsetZ
	local replica
	local replicaParts = {}
	
	local function destroyReplica()
		if replica then
			replica:Destroy()
			replica = nil
			table.clear(replicaParts)
		end
	end
	
	-- a copy of the character that follows its pose, for when the real body stays hidden
	local function updateReplica(character)
		if not replica then
			character.Archivable = true
			replica = character:Clone()
			for _, object in replica:GetDescendants() do
				if object:IsA('Script') or object:IsA('LocalScript') or object:IsA('Humanoid') then
					object:Destroy()
				elseif object:IsA('BasePart') then
					object.CanCollide = false
					object.CanQuery = false
					object.CanTouch = false
					object.Anchored = true
				end
			end
			replica.Parent = workspace.CurrentCamera
		end
	
		for _, part in character:GetDescendants() do
			if part:IsA('BasePart') then
				local copy = replicaParts[part]
				if not copy then
					copy = replica:FindFirstChild(part.Name, true)
					replicaParts[part] = copy
				end
				if copy then
					copy.CFrame = part.CFrame
					copy.LocalTransparencyModifier = 0
				end
			end
		end
	end
	
	ThirdPerson = vape.Categories.Render:CreateModule({
		Name = 'ThirdPerson',
		Function = function(callback)
			if callback then
				rivals.ThirdPerson = true
				local params = RaycastParams.new()
				params.FilterType = Enum.RaycastFilterType.Exclude
	
				runService:BindToRenderStep('AtlanticThirdPerson', Enum.RenderPriority.Last.Value - 1, function()
					local camera = workspace.CurrentCamera
					local character = lplr.Character
					local offset = Vector3.new(OffsetX.Value, OffsetY.Value, OffsetZ.Value)
	
					if RayCheck.Enabled then
						params.FilterDescendantsInstances = {character, camera}
						local origin = camera.CFrame.Position
						local hit = workspace:Raycast(origin, camera.CFrame:VectorToWorldSpace(offset), params)
						if hit then
							offset = camera.CFrame:VectorToObjectSpace(hit.Position - origin)
							if offset.Magnitude > 0.2 then
								offset = offset.Unit * (offset.Magnitude - 0.2)
							end
						end
					end
	
					camera.CFrame *= CFrame.new(offset)
	
					if character then
						if ShowReplica.Enabled then
							updateReplica(character)
						else
							destroyReplica()
							-- the game hides your body in first person
							for _, part in character:GetDescendants() do
								if part:IsA('BasePart') or part:IsA('Decal') then
									part.LocalTransparencyModifier = 0
								end
							end
						end
					end
				end)
			else
				rivals.ThirdPerson = false
				runService:UnbindFromRenderStep('AtlanticThirdPerson')
				destroyReplica()
			end
		end,
		Tooltip = 'Moves the camera behind your character'
	})
	RayCheck = ThirdPerson:CreateToggle({
		Name = 'Ray check',
		Default = true,
		Tooltip = 'The camera stays in front of walls'
	})
	ShowReplica = ThirdPerson:CreateToggle({
		Name = 'Show replica',
		Tooltip = 'Draws a copy of your character instead of your own body'
	})
	OffsetX = ThirdPerson:CreateSlider({Name = 'X offset', Min = -15, Max = 15, Default = 0, Decimal = 10})
	OffsetY = ThirdPerson:CreateSlider({Name = 'Y offset', Min = -5, Max = 10, Default = 1, Decimal = 10})
	OffsetZ = ThirdPerson:CreateSlider({Name = 'Z offset', Min = 0, Max = 15, Default = 8, Decimal = 10})
	
end)

run(function()
	-- A list of the modules that have a key, with their state. It can be dragged anywhere.
	local KeybindList
	local OnlyEnabled
	local panel
	local rows = {}
	local lastSignature
	
	local function entries()
		local list = {}
		for name, module in vape.Modules do
			local keys = module.Bind and module.Bind.Keys
			if keys and #keys > 0 and name ~= 'KeybindList' and (module.Enabled or not OnlyEnabled.Enabled) then
				table.insert(list, {Name = name, Key = table.concat(keys, '+'), Enabled = module.Enabled})
			end
		end
		table.sort(list, function(first, second)
			return first.Name < second.Name
		end)
	
		return list
	end
	
	local function refresh()
		local list = entries()
		local parts = {}
		for _, entry in list do
			table.insert(parts, entry.Name .. entry.Key .. tostring(entry.Enabled))
		end
	
		local signature = table.concat(parts, ';')
		if signature == lastSignature then return end
		lastSignature = signature
	
		for _, row in rows do
			row:Destroy()
		end
		table.clear(rows)
	
		panel.Visible = #list > 0
		local accent = accentColor()
		for index, entry in list do
			local row = make('Frame', panel, {
				BackgroundTransparency = 1,
				LayoutOrder = index,
				Size = UDim2.new(1, 0, 0, 20)
			})
			make('TextLabel', row, {
				BackgroundTransparency = 1,
				FontFace = palette.Font,
				Position = UDim2.fromOffset(8, 0),
				Size = UDim2.new(1, -60, 1, 0),
				Text = entry.Name,
				TextColor3 = entry.Enabled and accent or dark,
				TextSize = 13,
				TextXAlignment = Enum.TextXAlignment.Left
			})
			make('TextLabel', row, {
				BackgroundTransparency = 1,
				FontFace = palette.Font,
				Position = UDim2.new(1, -52, 0, 0),
				Size = UDim2.fromOffset(44, 20),
				Text = '[' .. entry.Key .. ']',
				TextColor3 = dark,
				TextSize = 12,
				TextXAlignment = Enum.TextXAlignment.Right
			})
			table.insert(rows, row)
		end
	end
	
	KeybindList = vape.Categories.Render:CreateModule({
		Name = 'KeybindList',
		Function = function(callback)
			if callback then
				panel = make('Frame', vape.gui, {
					AutomaticSize = Enum.AutomaticSize.Y,
					BackgroundColor3 = face,
					BackgroundTransparency = 0.15,
					Position = UDim2.new(1, -250, 0, 80),
					Size = UDim2.fromOffset(230, 0),
					Visible = false
				})
				round(panel, UDim.new(0, 8))
				make('UIListLayout', panel, {SortOrder = Enum.SortOrder.LayoutOrder})
				make('UIPadding', panel, {PaddingBottom = UDim.new(0, 6), PaddingTop = UDim.new(0, 6)})
				KeybindList:Clean(panel)
	
				-- dragged by holding it
				local dragging, offset
				KeybindList:Clean(panel.InputBegan:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						dragging = true
						offset = panel.AbsolutePosition - Vector2.new(input.Position.X, input.Position.Y)
					end
				end))
				KeybindList:Clean(inputService.InputChanged:Connect(function(input)
					if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
						panel.Position = UDim2.fromOffset(input.Position.X + offset.X, input.Position.Y + offset.Y)
					end
				end))
				KeybindList:Clean(inputService.InputEnded:Connect(function(input)
					if input.UserInputType == Enum.UserInputType.MouseButton1 then
						dragging = false
					end
				end))
	
				lastSignature = nil
				local nextRefresh = 0
				KeybindList:Clean(runService.Heartbeat:Connect(function()
					if os.clock() > nextRefresh then
						nextRefresh = os.clock() + 0.25
						refresh()
					end
				end))
			else
				table.clear(rows)
			end
		end,
		Tooltip = 'Shows the modules that have a key and whether they are on'
	})
	OnlyEnabled = KeybindList:CreateToggle({
		Name = 'Only enabled',
		Function = function()
			lastSignature = nil
		end
	})
	
end)

run(function()
	-- Player information the base ESP of Atlantic does not have: finishable enemies, skeleton and head marker.
	
	-- low health --
	
	local LowHP
	local Threshold
	local HighlightColor
	local highlights = {}
	local highlightFolder = Instance.new('Folder')
	highlightFolder.Parent = vape.holder
	
	local function isLow(entity)
		if entity.MaxHealth <= 0 or not entity.Targetable then return false end
		if not entitylib.isVulnerable(entity) then return false end
	
		return (entity.Health / entity.MaxHealth) * 100 <= Threshold.Value
	end
	
	local function dropHighlight(entity)
		local highlight = highlights[entity]
		if highlight then
			highlights[entity] = nil
			highlight:Destroy()
		end
	end
	
	local function refreshHighlight(entity)
		if not LowHP.Enabled then return end
	
		if not isLow(entity) then
			dropHighlight(entity)
			return
		end
	
		if not highlights[entity] then
			local highlight = Instance.new('Highlight')
			highlight.Adornee = entity.Character
			highlight.DepthMode = Enum.HighlightDepthMode.AlwaysOnTop
			highlight.Parent = highlightFolder
			highlights[entity] = highlight
		end
	end
	
	LowHP = vape.Categories.Render:CreateModule({
		Name = 'LowHP',
		Function = function(callback)
			if callback then
				for _, entity in entitylib.List do
					refreshHighlight(entity)
				end
	
				LowHP:Clean(entitylib.Events.EntityAdded:Connect(refreshHighlight))
				LowHP:Clean(entitylib.Events.EntityUpdated:Connect(refreshHighlight))
				LowHP:Clean(entitylib.Events.EntityRemoved:Connect(dropHighlight))
				-- the pulse is what makes a finishable enemy stand out at a glance
				LowHP:Clean(runService.RenderStepped:Connect(function()
					local pulse = 0.5 + (math.sin(os.clock() * 7) * 0.5)
					local shade = Color3.fromHSV(HighlightColor.Hue, HighlightColor.Sat, HighlightColor.Value)
	
					for _, highlight in highlights do
						highlight.FillColor = shade
						highlight.OutlineColor = shade
						highlight.FillTransparency = 0.45 + (pulse * 0.4)
						highlight.OutlineTransparency = (1 - HighlightColor.Opacity) + (pulse * 0.5 * HighlightColor.Opacity)
					end
				end))
			else
				for _, highlight in highlights do
					highlight:Destroy()
				end
	
				table.clear(highlights)
			end
		end,
		Tooltip = 'Highlights enemies low enough to finish off'
	})
	Threshold = LowHP:CreateSlider({
		Name = 'Health',
		Min = 1,
		Max = 99,
		Default = 35,
		Suffix = '%'
	})
	HighlightColor = LowHP:CreateColorSlider({
		Name = 'Color',
		DefaultHue = 0
	})
	
	-- drawings of the players --
	
	local function project(position)
		local point, visible = workspace.CurrentCamera:WorldToViewportPoint(position)
		return Vector2.new(point.X, point.Y), visible and point.Z > 0
	end
	
	local function removeDrawing(drawing)
		pcall(function()
			drawing.Visible = false
			drawing:Remove()
		end)
	end
	
	-- skeleton --
	
	local Skeleton
	local SkeletonColor
	local SkeletonThickness
	local SkeletonTeammates
	local skeletons = {}
	
	local function dropSkeleton(entity)
		local lines = skeletons[entity]
		if lines then
			skeletons[entity] = nil
			for _, line in lines do
				removeDrawing(line)
			end
		end
	end
	
	local function addSkeleton(entity)
		if not entity.Player or (not SkeletonTeammates.Enabled and not entity.Targetable) then return end
		if vape.ThreadFix then
			setthreadidentity(8)
		end
	
		-- one line per joint of the rig
		local lines = {}
		for _, joint in entity.Character:GetDescendants() do
			if joint:IsA('Motor6D') and joint.Part0 and joint.Part1 then
				local line = Drawing.new('Line')
				line.Visible = false
				lines[joint] = line
			end
		end
		skeletons[entity] = lines
	end
	
	Skeleton = vape.Categories.Render:CreateModule({
		Name = 'Skeleton',
		Function = function(callback)
			if callback then
				for _, entity in entitylib.List do
					addSkeleton(entity)
				end
				Skeleton:Clean(entitylib.Events.EntityAdded:Connect(function(entity)
					-- the rig is complete a moment after the character
					task.wait(0.5)
					if Skeleton.Enabled and not skeletons[entity] then
						addSkeleton(entity)
					end
				end))
				Skeleton:Clean(entitylib.Events.EntityRemoved:Connect(dropSkeleton))
				Skeleton:Clean(runService.RenderStepped:Connect(function()
					local color = Color3.fromHSV(SkeletonColor.Hue, SkeletonColor.Sat, SkeletonColor.Value)
					for entity, lines in skeletons do
						for joint, line in lines do
							local first, second = joint.Part0, joint.Part1
							if not (first and second and first.Parent and second.Parent) then
								line.Visible = false
								continue
							end
	
							local from, fromVisible = project(first.Position)
							local to, toVisible = project(second.Position)
							line.Visible = fromVisible and toVisible
							line.From = from
							line.To = to
							line.Color = entitylib.getEntityColor(entity) or color
							line.Thickness = SkeletonThickness.Value
							line.Transparency = SkeletonColor.Opacity
						end
					end
				end))
			else
				for entity in skeletons do
					dropSkeleton(entity)
				end
			end
		end,
		Tooltip = 'Draws the joints of every player'
	})
	SkeletonColor = Skeleton:CreateColorSlider({
		Name = 'Color',
		DefaultHue = 0.03
	})
	SkeletonThickness = Skeleton:CreateSlider({
		Name = 'Thickness',
		Min = 1,
		Max = 6,
		Default = 1
	})
	SkeletonTeammates = Skeleton:CreateToggle({
		Name = 'Teammates',
		Function = function()
			if Skeleton.Enabled then
				Skeleton:Toggle()
				Skeleton:Toggle()
			end
		end
	})
	
	-- head marker --
	
	local HeadMarker
	local MarkerShape
	local MarkerSize
	local MarkerColor
	local MarkerFilled
	local MarkerOutline
	local MarkerOutlineColor
	local markers = {}
	
	local function dropMarker(entity)
		local marker = markers[entity]
		if marker then
			markers[entity] = nil
			removeDrawing(marker.Shape)
			removeDrawing(marker.Outline)
		end
	end
	
	local function newShape(kind)
		local drawing = Drawing.new(kind == 'Circle' and 'Circle' or kind == 'Square' and 'Square' or 'Quad')
		drawing.Visible = false
	
		return drawing
	end
	
	local function addMarker(entity)
		if not entity.Player or not entity.Targetable then return end
		if vape.ThreadFix then
			setthreadidentity(8)
		end
	
		markers[entity] = {Kind = MarkerShape.Value, Shape = newShape(MarkerShape.Value), Outline = newShape(MarkerShape.Value)}
	end
	
	-- every shape is placed by its center and its half size
	local function placeShape(drawing, kind, center, size, filled, thickness)
		drawing.Filled = filled
		drawing.Thickness = thickness
		if kind == 'Circle' then
			drawing.Position = center
			drawing.Radius = size
			drawing.NumSides = 24
		elseif kind == 'Square' then
			drawing.Size = Vector2.new(size * 2, size * 2)
			drawing.Position = center - Vector2.new(size, size)
		else
			drawing.PointA = center + Vector2.new(0, -size)
			drawing.PointB = center + Vector2.new(size, 0)
			drawing.PointC = center + Vector2.new(0, size)
			drawing.PointD = center + Vector2.new(-size, 0)
		end
	end
	
	HeadMarker = vape.Categories.Render:CreateModule({
		Name = 'HeadMarker',
		Function = function(callback)
			if callback then
				for _, entity in entitylib.List do
					addMarker(entity)
				end
				HeadMarker:Clean(entitylib.Events.EntityAdded:Connect(addMarker))
				HeadMarker:Clean(entitylib.Events.EntityRemoved:Connect(dropMarker))
				HeadMarker:Clean(runService.RenderStepped:Connect(function()
					local color = Color3.fromHSV(MarkerColor.Hue, MarkerColor.Sat, MarkerColor.Value)
					for entity, marker in markers do
						if marker.Kind ~= MarkerShape.Value then
							dropMarker(entity)
							addMarker(entity)
							continue
						end
	
						local point, visible = project(entity.Head.Position + Vector3.new(0, 0.1, 0))
						marker.Shape.Visible = visible
						marker.Outline.Visible = visible and MarkerOutline.Enabled
						if visible then
							-- the marker keeps the size of the head whatever the distance
							local distance = (workspace.CurrentCamera.CFrame.Position - entity.Head.Position).Magnitude
							local size = math.max(MarkerSize.Value * 20 / math.max(distance, 1), 2)
	
							placeShape(marker.Shape, marker.Kind, point, size, MarkerFilled.Enabled, 1)
							marker.Shape.Color = color
							marker.Shape.Transparency = MarkerColor.Opacity
							placeShape(marker.Outline, marker.Kind, point, size, false, 1)
							marker.Outline.Color = Color3.fromHSV(MarkerOutlineColor.Hue, MarkerOutlineColor.Sat, MarkerOutlineColor.Value)
						end
					end
				end))
			else
				for entity in markers do
					dropMarker(entity)
				end
			end
		end,
		Tooltip = 'A marker on the head of every enemy'
	})
	MarkerShape = HeadMarker:CreateDropdown({
		Name = 'Shape',
		List = {'Circle', 'Square', 'Diamond'}
	})
	MarkerSize = HeadMarker:CreateSlider({
		Name = 'Size',
		Min = 1,
		Max = 20,
		Default = 6
	})
	MarkerColor = HeadMarker:CreateColorSlider({
		Name = 'Color',
		DefaultHue = 0
	})
	MarkerFilled = HeadMarker:CreateToggle({
		Name = 'Filled',
		Default = true
	})
	MarkerOutline = HeadMarker:CreateToggle({
		Name = 'Outline',
		Function = function(callback)
			MarkerOutlineColor.Object.Visible = callback
		end
	})
	MarkerOutlineColor = HeadMarker:CreateColorSlider({
		Name = 'Outline color',
		DefaultValue = 0,
		Darker = true,
		Visible = false
	})
	
end)

run(function()
	-- What the weapon does on screen: animations, bobbing, shake, muzzle flash and the game's own tracers.
	local WeaponModifiers
	local ShootAnimation
	local SprintAnimation
	local EquipAnimation
	local ReloadAnimation
	local NoMotion
	local CameraShake
	local CameraSway
	local MuzzleFlash
	local GameTracers
	
	local springs = {
		_sliding_spring = 0,
		_sprinting_spring = 0,
		_bobbing_speed_spring = 0,
		_bobbing_value_spring = Vector2.zero,
		_landing_spring = 0,
		_jump_spring = 0,
		_tilt_spring = Vector2.zero,
		_impulse_position_spring = Vector3.zero,
		_recoil_spring = Vector3.zero,
		_unrecoil_spring = Vector3.zero
	}
	local dummyTrack = {
		Play = function() end,
		Stop = function() end
	}
	local restores = {}
	local motionListener
	
	local function wanted(toggle)
		return WeaponModifiers.Enabled and toggle.Enabled
	end
	
	local function suppressed(animator, name)
		if SprintAnimation.Enabled and name == rawget(animator, '_sprint_animation') then
			return true
		end
		if EquipAnimation.Enabled and name == rawget(animator, '_equip_animation') then
			return true
		end
		if ShootAnimation.Enabled and (name:find('Shoot', 1, true) or name == 'QuickShot') then
			return true
		end
	
		return ReloadAnimation.Enabled and name:find('Reload', 1, true) ~= nil
	end
	
	-- the animation still "plays", on a track that does nothing
	local function animations(enable)
		if enable and not restores.Animations then
			local animator = rivals.module('ViewModelAnimator')
			local original = animator and rawget(animator, 'PlayAnimation')
			if not original then return end
	
			restores.Animations = rivals.patch(animator, 'PlayAnimation', function(self, name, ...)
				if type(name) == 'string' and rivals.own(rawget(self, 'ClientViewModel')) and suppressed(self, name) then
					local tracks = rawget(self, '_animation_tracks')
					local track = tracks and tracks[name]
					if track then
						tracks[name] = dummyTrack
						local success, err = pcall(original, self, name, ...)
						tracks[name] = track
						if not success then
							error(err, 0)
						end
						return
					end
				end
	
				return original(self, name, ...)
			end)
		elseif not enable and restores.Animations then
			restores.Animations()
			restores.Animations = nil
		end
	end
	
	local function motion(enable)
		if enable and not motionListener then
			motionListener = rivals.viewmodel(function(viewmodel)
				for name, value in springs do
					local spring = rawget(viewmodel, name)
					if spring then
						rawset(spring, 'Value', value)
					end
				end
			end)
		elseif not enable and motionListener then
			motionListener()
			motionListener = nil
	
			local viewmodel = rivals.Viewmodel
			if viewmodel then
				for name in springs do
					local spring = rawget(viewmodel, name)
					if spring then
						rawset(spring, 'Value', nil)
					end
				end
			end
		end
	end
	
	local function cameraShake(enable)
		if enable and not restores.Shake then
			local controller = rivals.module('CameraController')
			local metatable = controller and getmetatable(controller)
			local prototype = metatable and rawget(metatable, '__index')
			if type(prototype) ~= 'table' or not rawget(prototype, 'Shake') or not rawget(prototype, 'ShakeOnce') then return end
	
			local first = rivals.patch(prototype, 'Shake', function() end)
			local second = rivals.patch(prototype, 'ShakeOnce', function() end)
			restores.Shake = function()
				first()
				second()
			end
		elseif not enable and restores.Shake then
			restores.Shake()
			restores.Shake = nil
		end
	end
	
	-- the sway of the camera thinks you are in third person
	local function cameraSway(enable)
		if enable and not restores.Sway then
			local controller = rivals.module('CameraController')
			local fighter = rivals.module('ClientFighter')
			local metatable = fighter and getmetatable(fighter)
			local method
			for _, holder in {fighter, metatable and rawget(metatable, '__index')} do
				if type(holder) == 'table' and type(rawget(holder, 'GetCameraSway')) == 'function' then
					method = rawget(holder, 'GetCameraSway')
				end
			end
			if not (method and controller) then return end
	
			for _, upvalue in debug.getupvalues(method) do
				if type(upvalue) == 'table' then
					for key, value in upvalue do
						if value == controller then
							upvalue[key] = setmetatable({
								GetPublicState = function()
									return 'ThirdPerson'
								end
							}, {__index = value})
							restores.Sway = function()
								upvalue[key] = value
							end
							return
						end
					end
				end
			end
		elseif not enable and restores.Sway then
			restores.Sway()
			restores.Sway = nil
		end
	end
	
	local function muzzleFlash(enable)
		if enable and not restores.Muzzle then
			local class = rivals.module('ClientViewModel')
			local method = class and rawget(class, 'MuzzleFlash')
			local original = method and debug.getupvalue(method, 2)
			if not original then return end
	
			debug.setupvalue(method, 2, {PlayParticles = function() end})
			restores.Muzzle = function()
				debug.setupvalue(method, 2, original)
			end
		elseif not enable and restores.Muzzle then
			restores.Muzzle()
			restores.Muzzle = nil
		end
	end
	
	-- Gun._LocalTracers draws the tracers through a constant, which is sent to a function that does nothing
	local function gameTracers(enable)
		if enable and not restores.Tracers then
			local gun = rivals.module('Gun')
			local method = gun and rawget(gun, '_LocalTracers')
			if not method then return end
	
			for index, constant in debug.getconstants(method) do
				if constant == '_Tracers' then
					local removeDummy = rivals.patch(gun, '_Tracers\0Atlantic', function() end)
					debug.setconstant(method, index, '_Tracers\0Atlantic')
					restores.Tracers = function()
						debug.setconstant(method, index, '_Tracers')
						removeDummy()
					end
					return
				end
			end
		elseif not enable and restores.Tracers then
			restores.Tracers()
			restores.Tracers = nil
		end
	end
	
	local function sync()
		task.spawn(function()
			animations(WeaponModifiers.Enabled and (ShootAnimation.Enabled or SprintAnimation.Enabled or EquipAnimation.Enabled or ReloadAnimation.Enabled))
			motion(wanted(NoMotion))
			cameraShake(wanted(CameraShake))
			cameraSway(wanted(CameraSway))
			muzzleFlash(wanted(MuzzleFlash))
			gameTracers(wanted(GameTracers))
		end)
	end
	
	WeaponModifiers = vape.Categories.Render:CreateModule({
		Name = 'WeaponModifiers',
		Function = sync,
		Tooltip = 'Removes animations, bobbing, shake and effects of your weapon'
	})
	ShootAnimation = WeaponModifiers:CreateToggle({Name = 'Hide shoot animation', Function = sync})
	SprintAnimation = WeaponModifiers:CreateToggle({Name = 'Hide sprint animation', Function = sync})
	EquipAnimation = WeaponModifiers:CreateToggle({Name = 'Hide equip animation', Function = sync})
	ReloadAnimation = WeaponModifiers:CreateToggle({Name = 'Hide reload animation', Function = sync})
	NoMotion = WeaponModifiers:CreateToggle({Name = 'Remove weapon motion', Function = sync, Tooltip = 'No bobbing, recoil or sway of the weapon'})
	CameraShake = WeaponModifiers:CreateToggle({Name = 'Remove camera shake', Function = sync})
	CameraSway = WeaponModifiers:CreateToggle({Name = 'Remove camera sway', Function = sync})
	MuzzleFlash = WeaponModifiers:CreateToggle({Name = 'Hide muzzle flash', Function = sync})
	GameTracers = WeaponModifiers:CreateToggle({Name = 'Hide game tracers', Function = sync, Tooltip = 'The tracers of the game, not the ones of BulletTracers'})
	
end)

run(function()
	-- Arms and held weapon: chams, highlight, wireframe, and the position of the weapon on screen.
	local materials = {
		Original = false,
		Ghost = Enum.Material.ForceField,
		Flat = Enum.Material.Neon,
		Foil = Enum.Material.Foil,
		Custom = Enum.Material.SmoothPlastic,
		Reflective = Enum.Material.Glass
	}
	local materialNames = {'Original', 'Ghost', 'Flat', 'Foil', 'Custom', 'Reflective'}
	local rootNames = {
		Arms = {LeftArm = true, RightArm = true},
		Item = {ItemVisual = true}
	}
	local wireCache = {}
	local wireWarned
	
	local function rootsOf(model, group)
		local roots = {}
		for _, child in model:GetChildren() do
			if rootNames[group][child.Name] then
				table.insert(roots, child)
			end
		end
	
		return roots
	end
	
	local function partsOf(root)
		local parts = root:IsA('BasePart') and {root} or {}
		for _, object in root:GetDescendants() do
			if object:IsA('BasePart') then
				table.insert(parts, object)
			end
		end
	
		return parts
	end
	
	-- the edges of a mesh that make a sharp angle, as a thin mesh of their own
	local function wireContent(part, width)
		local key = part.MeshId..'|'..width
		if wireCache[key] ~= nil then
			return wireCache[key] or nil
		end
		wireCache[key] = false
	
		local service = cloneref(game:GetService('UGCValidationService'))
		local success, data = pcall(service.GetMeshDataBinaryString, service, part.MeshId)
		if not success then return end
	
		local created, mesh = pcall(service.CreateEditableMeshFromBinaryStringRobloxOnly, service, data)
		if not created or not mesh then return end
	
		local faces = {}
		for _, face in mesh:GetFaces() do
			local vertices = mesh:GetFaceVertices(face)
			if #vertices >= 3 then
				local positions = {}
				for index, vertex in vertices do
					positions[index] = mesh:GetPosition(vertex)
				end
	
				local normal = (positions[2] - positions[1]):Cross(positions[3] - positions[1])
				if normal.Magnitude >= 1e-6 then
					table.insert(faces, {Face = face, Count = #vertices, Positions = positions, Normal = normal.Unit})
				end
			end
		end
		for _, face in faces do
			mesh:RemoveFace(face.Face)
		end
		mesh:RemoveUnused()
	
		local function name(vector)
			return ('%.3f,%.3f,%.3f'):format(vector.X, vector.Y, vector.Z)
		end
	
		local edges, list = {}, {}
		for _, face in faces do
			for index = 1, face.Count do
				local a, b = face.Positions[index], face.Positions[index % face.Count + 1]
				local nameA, nameB = name(a), name(b)
				local id = nameA < nameB and nameA..'|'..nameB or nameB..'|'..nameA
				local edge = edges[id]
				if not edge then
					edge = {A = a, B = b, Normal = face.Normal}
					edges[id] = edge
					table.insert(list, edge)
				elseif not edge.Opposite then
					edge.Opposite = face.Normal
				end
			end
		end
	
		-- edges between two faces that are almost flat together are not drawn
		local limit, sharp = math.cos(math.rad(30)), {}
		for _, edge in list do
			if not edge.Opposite or edge.Normal:Dot(edge.Opposite) < limit then
				table.insert(sharp, edge)
			end
		end
		if #sharp == 0 then return end
		table.sort(sharp, function(a, b)
			return (a.Opposite and a.Normal:Dot(a.Opposite) or -1) < (b.Opposite and b.Normal:Dot(b.Opposite) or -1)
		end)
	
		-- a mesh part is scaled to its size, the line width has to follow
		local scale = 0
		for _, axis in {'X', 'Y', 'Z'} do
			scale += part.MeshSize[axis] / math.max(part.Size[axis], 1e-6)
		end
		local half = width * (scale / 3) * 0.5
	
		local color = Color3.new(1, 1, 1)
		for index = 1, math.min(#sharp, 10000) do
			local edge = sharp[index]
			local along = edge.B - edge.A
			if along.Magnitude >= 1e-6 then
				local side = edge.Normal:Cross(along.Unit)
				if side.Magnitude >= 1e-6 then
					side = side.Unit * half
					local push = edge.Normal * 0.001
					local drawn = pcall(function()
						local a, b = mesh:AddVertex(edge.A - side + push), mesh:AddVertex(edge.A + side + push)
						local c, d = mesh:AddVertex(edge.B + side + push), mesh:AddVertex(edge.B - side + push)
						for _ = 1, 4 do
							mesh:AddColor(color, 1)
						end
						mesh:AddTriangle(a, b, c)
						mesh:AddTriangle(a, c, d)
					end)
					if not drawn then break end
				end
			end
		end
	
		local content = Content.fromObject(mesh)
		wireCache[key] = content
		return content
	end
	
	local function makeVisuals(title, group, tooltip)
		local Module, Chams, ChamsColor, ChamsMaterial, ChamsStrip, Highlight, FillColor, OutlineColor, OnTop, Wireframe, WireColor, WireWidth
		local snapshots = setmetatable({}, {__mode = 'k'})
		local highlights = {}
		local wires = setmetatable({}, {__mode = 'k'})
		local cache = {Model = nil, Time = 0, Roots = {}, Parts = {}}
		local folder = Instance.new('Folder')
		folder.Parent = vape.holder
	
		local function snapshot(part)
			local saved = snapshots[part]
			if not saved then
				saved = {
					Material = part.Material,
					Color = part.Color,
					Reflectance = part.Reflectance,
					Transparency = part.Transparency,
					Texture = part:IsA('MeshPart') and part.TextureID or nil,
					Stashed = {}
				}
				snapshots[part] = saved
			end
	
			return saved
		end
	
		local function restoreChams()
			for part, saved in snapshots do
				if part.Parent then
					part.Material = saved.Material
					part.Color = saved.Color
					part.Reflectance = saved.Reflectance
					part.Transparency = saved.Transparency
					if saved.Texture then
						part.TextureID = saved.Texture
					end
					for _, entry in saved.Stashed do
						entry.Object.Parent = entry.Parent
						if entry.Texture then
							entry.Object.TextureId = entry.Texture
						end
					end
					table.clear(saved.Stashed)
				end
			end
			table.clear(snapshots)
		end
	
		local function restoreWires()
			for part, saved in wires do
				if part.Parent then
					if vape.ThreadFix then
						setthreadidentity(8)
					end
					pcall(function()
						part.MeshContent = saved.Content
						part.Color = saved.Color
					end)
				end
			end
			table.clear(wires)
		end
	
		local function clearHighlights()
			for _, highlight in highlights do
				highlight:Destroy()
			end
			table.clear(highlights)
		end
	
		local function applyChams(parts)
			local material = materials[ChamsMaterial.Value]
			local color = Color3.fromHSV(ChamsColor.Hue, ChamsColor.Sat, ChamsColor.Value)
			local transparency = 1 - ChamsColor.Opacity
	
			for _, part in parts do
				local saved = snapshot(part)
				-- parts the game keeps invisible stay that way
				if saved.Transparency < 1 then
					if material and part.Material ~= material then
						part.Material = material
					elseif not material and part.Material ~= saved.Material then
						part.Material = saved.Material
					end
					if part.Color ~= color then
						part.Color = color
					end
					if part.Transparency ~= transparency then
						part.Transparency = transparency
					end
				end
	
				if ChamsStrip.Enabled then
					if saved.Texture and part.TextureID ~= '' then
						part.TextureID = ''
					end
					for _, object in part:GetChildren() do
						if object:IsA('SurfaceAppearance') or object:IsA('Decal') or object:IsA('Texture') then
							table.insert(saved.Stashed, {Object = object, Parent = object.Parent})
							object.Parent = nil
						elseif object:IsA('SpecialMesh') and object.TextureId ~= '' then
							table.insert(saved.Stashed, {Object = object, Parent = object.Parent, Texture = object.TextureId})
							object.TextureId = ''
						end
					end
				end
			end
		end
	
		local function applyHighlights(roots)
			local present = {}
			for _, root in roots do
				present[root] = true
				local highlight = highlights[root]
				if not highlight then
					highlight = Instance.new('Highlight')
					highlight.Adornee = root
					highlight.Parent = folder
					highlights[root] = highlight
				end
	
				highlight.DepthMode = OnTop.Enabled and Enum.HighlightDepthMode.AlwaysOnTop or Enum.HighlightDepthMode.Occluded
				highlight.FillColor = Color3.fromHSV(FillColor.Hue, FillColor.Sat, FillColor.Value)
				highlight.FillTransparency = 1 - FillColor.Opacity
				highlight.OutlineColor = Color3.fromHSV(OutlineColor.Hue, OutlineColor.Sat, OutlineColor.Value)
				highlight.OutlineTransparency = 1 - OutlineColor.Opacity
			end
	
			for root, highlight in highlights do
				if not present[root] then
					highlights[root] = nil
					highlight:Destroy()
				end
			end
		end
	
		local function applyWireframe(parts)
			local color = Color3.fromHSV(WireColor.Hue, WireColor.Sat, WireColor.Value)
			for _, part in parts do
				if part:IsA('MeshPart') and part.MeshId ~= '' then
					local saved = wires[part]
					if not saved then
						saved = {Content = part.MeshContent, Color = part.Color, Width = false}
						wires[part] = saved
					end
	
					local width = WireWidth.Value / 1000
					if saved.Width ~= width then
						saved.Width = width
						task.spawn(function()
							local success, content = pcall(wireContent, part, width)
							if not success or not content then
								if not wireWarned then
									wireWarned = true
									vape:CreateNotification(title, 'Wireframe is not supported by your executor', 8, 'alert')
								end
								return
							end
	
							if wires[part] and saved.Width == width then
								if vape.ThreadFix then
									setthreadidentity(8)
								end
								pcall(function()
									part.MeshContent = content
								end)
							end
						end)
					end
					if part.Color ~= color and saved.Width then
						part.Color = color
					end
				end
			end
		end
	
		local function update(model)
			if cache.Model ~= model then
				restoreChams()
				restoreWires()
				clearHighlights()
				cache.Model = model
				cache.Time = 0
			end
	
			if os.clock() - cache.Time > 0.4 then
				cache.Time = os.clock()
				cache.Roots = rootsOf(model, group)
				table.clear(cache.Parts)
				for _, root in cache.Roots do
					for _, part in partsOf(root) do
						table.insert(cache.Parts, part)
					end
				end
			end
	
			if Chams.Enabled then
				applyChams(cache.Parts)
			end
			if Highlight.Enabled then
				applyHighlights(cache.Roots)
			end
			if Wireframe.Enabled then
				applyWireframe(cache.Parts)
			end
		end
	
		Module = vape.Categories.Render:CreateModule({
			Name = title,
			Function = function(callback)
				if callback then
					Module:Clean(rivals.viewmodel(function(_, model)
						if model then
							update(model)
						end
					end))
				else
					restoreChams()
					restoreWires()
					clearHighlights()
					cache.Model = nil
				end
			end,
			Tooltip = tooltip
		})
	
		Chams = Module:CreateToggle({
			Name = 'Chams',
			Function = function(callback)
				ChamsColor.Object.Visible = callback
				ChamsMaterial.Object.Visible = callback
				ChamsStrip.Object.Visible = callback
				if not callback then
					restoreChams()
				end
			end
		})
		ChamsColor = Module:CreateColorSlider({
			Name = 'Chams color',
			DefaultHue = 0.6,
			DefaultOpacity = 0.8,
			Darker = true,
			Visible = false
		})
		ChamsMaterial = Module:CreateDropdown({
			Name = 'Material',
			List = materialNames,
			Darker = true,
			Visible = false
		})
		ChamsStrip = Module:CreateToggle({
			Name = 'Strip textures',
			Darker = true,
			Visible = false,
			Function = function()
				restoreChams()
			end
		})
	
		Highlight = Module:CreateToggle({
			Name = 'Highlight',
			Function = function(callback)
				FillColor.Object.Visible = callback
				OutlineColor.Object.Visible = callback
				OnTop.Object.Visible = callback
				if not callback then
					clearHighlights()
				end
			end
		})
		FillColor = Module:CreateColorSlider({
			Name = 'Fill',
			DefaultOpacity = 0.5,
			Darker = true,
			Visible = false
		})
		OutlineColor = Module:CreateColorSlider({
			Name = 'Outline',
			Darker = true,
			Visible = false
		})
		OnTop = Module:CreateToggle({
			Name = 'Render above',
			Default = true,
			Darker = true,
			Visible = false
		})
	
		Wireframe = Module:CreateToggle({
			Name = 'Wireframe',
			Function = function(callback)
				WireColor.Object.Visible = callback
				WireWidth.Object.Visible = callback
				if not callback then
					restoreWires()
				end
			end,
			Tooltip = 'Only the sharp edges of the model'
		})
		WireColor = Module:CreateColorSlider({
			Name = 'Wireframe color',
			DefaultHue = 0.44,
			Darker = true,
			Visible = false
		})
		WireWidth = Module:CreateSlider({
			Name = 'Wireframe width',
			Min = 1,
			Max = 20,
			Default = 5,
			Darker = true,
			Visible = false,
			Tooltip = 'In thousandths of the model size',
			Function = function()
				restoreWires()
			end
		})
	end
	
	makeVisuals('ArmVisuals', 'Arms', 'Chams, highlight and wireframe on your arms')
	makeVisuals('ItemVisuals', 'Item', 'Chams, highlight and wireframe on the weapon in your hands')
	
	-- viewmodel position --
	
	local Viewmodel
	local OffsetX
	local OffsetY
	local OffsetZ
	local Pitch
	local Yaw
	local Roll
	
	Viewmodel = vape.Categories.Render:CreateModule({
		Name = 'ViewmodelPosition',
		Function = function(callback)
			if callback then
				Viewmodel:Clean(rivals.viewmodel(function(viewmodel)
					-- aiming brings the weapon back to the middle
					local aim = rawget(viewmodel, '_aim_spring')
					local scale = 1 - (aim and aim.p or 0)
	
					return CFrame.new(OffsetX.Value * scale, OffsetY.Value * scale, OffsetZ.Value * scale)
						* CFrame.fromOrientation(math.rad(Pitch.Value * scale), math.rad(Yaw.Value * scale), math.rad(Roll.Value * scale))
				end))
			end
		end,
		Tooltip = 'Moves and turns the weapon in your hands'
	})
	OffsetX = Viewmodel:CreateSlider({Name = 'X', Min = -7.5, Max = 7.5, Default = 0, Decimal = 10})
	OffsetY = Viewmodel:CreateSlider({Name = 'Y', Min = -7.5, Max = 7.5, Default = 0, Decimal = 10})
	OffsetZ = Viewmodel:CreateSlider({Name = 'Z', Min = -7.5, Max = 7.5, Default = 0, Decimal = 10})
	Pitch = Viewmodel:CreateSlider({Name = 'Pitch', Min = -180, Max = 180, Default = 0})
	Yaw = Viewmodel:CreateSlider({Name = 'Yaw', Min = -180, Max = 180, Default = 0})
	Roll = Viewmodel:CreateSlider({Name = 'Roll', Min = -180, Max = 180, Default = 0})
	
end)

run(function()
	-- Automation: queue, respawn, map votes, weapon bans, loadouts, drops, tripmines and the detection of hackers and moderators.
	local players = cloneref(game:GetService('Players'))
	local httpService = cloneref(game:GetService('HttpService'))
	
	local function waitList(getter)
		local value = rivals.waitFor(function()
			local list = getter()
			return type(list) == 'table' and next(list) and list
		end, 3)
	
		-- the wait may have cost the thread its permissions
		if vape.ThreadFix then
			setthreadidentity(8)
		end
	
		return value or {}
	end
	
	local weapons = waitList(function()
		local library = rivals.module('ItemLibrary')
		local list = {}
		for name in rawget(library or {}, 'Items') or {} do
			if name ~= 'MISSING_WEAPON' then
				table.insert(list, name)
			end
		end
		table.sort(list)
	
		return list
	end)
	local maps = waitList(function()
		local library = rivals.module('DuelLibrary')
		return library and rawget(library, 'MapOrder') and table.clone(rawget(library, 'MapOrder'))
	end)
	
	-- the duel the local player is in, and the player in it
	local function localDuel()
		local controller = rivals.module('DuelController')
		local objects = controller and rawget(controller, 'Objects')
		if type(objects) ~= 'table' then return end
	
		for _, duel in objects do
			local dueler
			local byPlayer = type(duel) == 'table' and rawget(duel, '_duelers_by_player')
			if type(byPlayer) == 'table' then
				dueler = byPlayer[lplr]
			end
			if not dueler and type(duel) == 'table' and type(rawget(duel, 'Duelers')) == 'table' then
				for _, candidate in rawget(duel, 'Duelers') do
					if type(candidate) == 'table' and rawget(candidate, 'Player') == lplr then
						dueler = candidate
						break
					end
				end
			end
			if dueler then
				return duel, dueler
			end
		end
	end
	
	local function teamOf(dueler)
		local success, value = pcall(function()
			return dueler:Get('TeamID')
		end)
		if success and value ~= nil then
			return value
		end
	
		local data = rawget(dueler, 'Data')
		return type(data) == 'table' and data.TeamID or nil
	end
	
	local function accountData(key)
		local controller = rivals.module('PlayerDataController')
		local success, value = pcall(function()
			local current = controller.CurrentData
			return current:Get(key)
		end)
	
		return success and value or nil
	end
	
	local function remote(path)
		return rivals.find(replicatedStorage, 'Remotes/' .. path)
	end
	
	-- queue --
	
	local AutoQueue
	local QueueList
	local pendingQueue = 0
	
	local function queueNames()
		local names = {}
		local constants = rivals.module('CONSTANTS')
		local library = rivals.module('DuelLibrary')
		local serverTime = rivals.find(replicatedStorage, 'Modules/ServerOsTime')
		serverTime = serverTime and rivals.require(serverTime)
	
		local success, now = pcall(function()
			return serverTime:Get()
		end)
		local queues = library and rawget(library, 'MatchmakingQueues') or {}
		for _, name in rawget(constants or {}, 'MatchmakingQueueOrder') or {} do
			local queue = queues[name]
			local release = queue and rawget(queue, 'TerminalsReleaseTime')
			-- a queue that is not released yet stays out of the list
			if queue and (not (success and release) or release <= now) then
				table.insert(names, name)
			end
		end
		for _, name in rawget(constants or {}, 'ArcadeModeOrder') or {} do
			table.insert(names, name)
		end
	
		return #names > 0 and names or {'None'}
	end
	
	local function matchmakingInterface()
		local gui = lplr:FindFirstChildOfClass('PlayerGui')
		local object = gui and gui:FindFirstChild('Matchmaking', true)
		return object and object:IsA('ModuleScript') and rivals.require(object) or nil
	end
	
	local function queueStep()
		if accountData('IsInDuel') then return end
	
		local name = QueueList.Value
		local controller = rivals.module('MatchmakingController')
		local interface = matchmakingInterface()
		local library = rivals.module('DuelLibrary')
		local arcade = library and rawget(library, 'ArcadeModes')
		arcade = arcade and arcade[name]
		local current = interface and rawget(interface, '_current_queue_name')
		if not controller then return end
	
		if arcade then
			if game.PlaceId == arcade.PlaceID or os.clock() < pendingQueue then return end
			if current ~= nil then
				pcall(controller.LeaveQueue, controller)
				return
			end
	
			pendingQueue = os.clock() + 5
			local arcadeController = rivals.module('ArcadeController')
			if arcadeController then
				pcall(arcadeController.ToArcadeServer, arcadeController, name)
			end
		elseif current ~= nil then
			if current ~= name then
				pcall(controller.LeaveQueue, controller)
			end
		elseif os.clock() > pendingQueue then
			pendingQueue = os.clock() + 1
			pcall(controller.QueueInto, controller, name)
		end
	end
	
	AutoQueue = vape.Categories.Utility:CreateModule({
		Name = 'AutoQueue',
		Function = function(callback)
			if callback then
				pendingQueue = 0
				task.spawn(function()
					while AutoQueue.Enabled do
						queueStep()
						task.wait(2)
					end
				end)
			end
		end,
		Tooltip = 'Joins the queue you pick again after every match'
	})
	QueueList = AutoQueue:CreateDropdown({
		Name = 'Queue',
		List = queueNames(),
		Function = function()
			pendingQueue = 0
		end
	})
	
	-- respawn --
	
	local AutoRespawn
	AutoRespawn = vape.Categories.Utility:CreateModule({
		Name = 'AutoRespawn',
		Function = function(callback)
			if callback then
				AutoRespawn:Clean(rivals.packet('RespawnNowAnimation', function(packet)
					if packet.Args[1] ~= lplr then return end
	
					local respawn = remote('Duels/RespawnNow')
					for _ = 1, 5 do
						respawn:FireServer()
						task.wait(0.1)
					end
				end))
			end
		end,
		Tooltip = 'Respawns by itself as soon as the game allows it'
	})
	
	-- votes and bans --
	
	local AutoMapVote
	local AutoWeaponBan
	local MapChoices
	local FirstBans
	local SecondBans
	local lastVote = {}
	
	local function choiceControls(list)
		local controls = {}
		for _, name in list do
			table.insert(controls, {name, 'Toggle'})
		end
	
		return controls
	end
	
	local function chosen(section, name)
		local control = section.Controls[name]
		return control and control.Enabled
	end
	
	local function voteStep()
		local duel, dueler = localDuel()
		local data = duel and rawget(duel, 'Data')
		if type(data) ~= 'table' then return end
	
		local kind, options = data.VoteOptionsType, data.VoteOptions
		if type(options) ~= 'table' or next(options) == nil then return end
	
		local team = teamOf(dueler)
		local limit = kind == 'Weapons' and 'MaxWeaponBansPerTeam' or kind == 'Maps' and 'MaxMapBansPerTeam'
		if not (team and limit) then return end
	
		local used = type(data.VoteBansRemaining) == 'table' and data.VoteBansRemaining[team] or 0
		local remaining = (data[limit] or 0) - used
		if remaining <= 0 then return end
	
		local section
		if kind == 'Weapons' and AutoWeaponBan.Enabled then
			section = ({FirstBans, SecondBans})[2 - remaining + 1]
		elseif kind == 'Maps' and AutoMapVote.Enabled then
			section = MapChoices
		end
		if not section then return end
	
		for _, option in options do
			local name = type(option) == 'table' and rawget(option, 'Name')
			if name and rawget(option, 'IsBanned') == nil and chosen(section, name) then
				local key = kind .. name .. remaining
				if lastVote[key] and os.clock() - lastVote[key] < 3 then return end
	
				lastVote[key] = os.clock()
				remote('Duels/Vote'):FireServer(name)
				return
			end
		end
	end
	
	local function votingLoop(module)
		module:Clean(function()
			table.clear(lastVote)
		end)
		task.spawn(function()
			while module.Enabled do
				pcall(voteStep)
				task.wait(0.5)
			end
		end)
	end
	
	AutoMapVote = vape.Categories.Utility:CreateModule({
		Name = 'AutoMapVote',
		Function = function(callback)
			if callback then
				votingLoop(AutoMapVote)
			end
		end,
		Tooltip = 'Votes for the first map you picked that is still allowed'
	})
	MapChoices = rivals.section(AutoMapVote, 'Maps to vote for', choiceControls(maps))
	
	AutoWeaponBan = vape.Categories.Utility:CreateModule({
		Name = 'AutoWeaponBan',
		Function = function(callback)
			if callback then
				votingLoop(AutoWeaponBan)
			end
		end,
		Tooltip = 'Bans the weapons you picked, a list for each ban of your team'
	})
	FirstBans = rivals.section(AutoWeaponBan, 'First ban choices', choiceControls(weapons))
	SecondBans = rivals.section(AutoWeaponBan, 'Second ban choices', choiceControls(weapons))
	
	-- loadouts --
	
	local AutoLoadout
	local PerMap
	local MapPick
	local Fallback
	local PriorityPick
	local slotDropdowns = {}
	local slots = {'Primary', 'Secondary', 'Melee', 'Utility'}
	local loadouts = {}
	local picking = false
	local loadoutFile = 'atlanticv5/profiles/rivals_loadouts.json'
	
	pcall(function()
		if isfile and isfile(loadoutFile) then
			loadouts = httpService:JSONDecode(readfile(loadoutFile))
		end
	end)
	
	local function saveLoadouts()
		pcall(function()
			makefolder('atlanticv5/profiles')
			writefile(loadoutFile, httpService:JSONEncode(loadouts))
		end)
	end
	
	local function weaponsOfClass(class)
		local library = rivals.module('ItemLibrary')
		local list = {'Unselected'}
		for name, item in rawget(library or {}, 'Items') or {} do
			if name ~= 'MISSING_WEAPON' and item.Class == class then
				table.insert(list, name)
			end
		end
		table.sort(list, function(first, second)
			return first == 'Unselected' or (second ~= 'Unselected' and first < second)
		end)
	
		return list
	end
	
	local function editedLoadout(create)
		local map = PerMap.on() and MapPick.Value or 'Default'
		local priority = Fallback.on() and PriorityPick.Value or '1'
		local byMap = loadouts[map]
		if not byMap and create then
			byMap = {}
			loadouts[map] = byMap
		end
		local entry = byMap and byMap[priority]
		if not entry and create then
			entry = {}
			byMap[priority] = entry
		end
	
		return entry
	end
	
	local function showSlots()
		local entry = editedLoadout(false)
		for index, dropdown in slotDropdowns do
			dropdown:SetValue(entry and entry[slots[index]] or 'Unselected')
		end
	end
	
	AutoLoadout = vape.Categories.Utility:CreateModule({
		Name = 'AutoLoadout',
		Function = function(callback)
			if not callback then return end
	
			-- the weapon page opens when you can pick, the loadout is sent once for each opening
			local wasOpen = false
			local pages = {}
			local gui = lplr:FindFirstChildOfClass('PlayerGui')
			local function track(object)
				if object.Name:sub(1, 11) == 'PickWeapons' and (object:IsA('GuiObject') or object:IsA('ScreenGui')) then
					pages[object] = true
					object.Destroying:Once(function()
						pages[object] = nil
					end)
				end
			end
			if gui then
				for _, object in gui:GetDescendants() do
					track(object)
				end
				AutoLoadout:Clean(gui.DescendantAdded:Connect(track))
			end
	
			task.spawn(function()
				while AutoLoadout.Enabled do
					local open = false
					for object in pages do
						if (object:IsA('GuiObject') and object.Visible) or (object:IsA('ScreenGui') and object.Enabled) then
							open = true
							break
						end
					end
	
					if open and not wasOpen and not picking then
						picking = true
						task.spawn(function()
							task.wait(0.3)
							pcall(function()
								local duel = localDuel()
								local map = duel and rawget(duel, 'Map')
								map = map and map.Name
								local byMap = PerMap.on() and map and loadouts[map] or loadouts.Default
								if not byMap then return end
	
								local choice = {}
								if not Fallback.on() then
									for index, slot in slots do
										choice[index] = (byMap['1'] or {})[slot]
									end
								else
									-- the first loadout has the last word on every slot
									for priority = 3, 1, -1 do
										for index, slot in slots do
											choice[index] = (byMap[tostring(priority)] or {})[slot] or choice[index]
										end
									end
								end
	
								if choice[1] and choice[2] and choice[3] and choice[4] then
									remote('Replication/Fighter/PickWeapons'):FireServer(choice)
								end
							end)
							picking = false
						end)
					end
					wasOpen = open
					task.wait(0.5)
				end
			end)
		end,
		Tooltip = 'Picks your weapons for you when the weapon page opens'
	})
	PerMap = rivals.section(AutoLoadout, 'Use map-specific loadouts', {
		{'Map', 'Dropdown', {List = {'Default', table.unpack(maps)}, Function = function()
			if PerMap then
				showSlots()
			end
		end}}
	})
	MapPick = PerMap.Controls.Map
	Fallback = rivals.section(AutoLoadout, 'Use fallback loadouts', {
		{'Priority', 'Dropdown', {List = {'1', '2', '3'}, Function = function()
			if Fallback then
				showSlots()
			end
		end}}
	})
	PriorityPick = Fallback.Controls.Priority
	for index, slot in slots do
		slotDropdowns[index] = AutoLoadout:CreateDropdown({
			Name = slot,
			List = weaponsOfClass(slot),
			Function = function(value)
				local entry = editedLoadout(true)
				local name = value ~= 'Unselected' and value or nil
				if entry[slot] ~= name then
					entry[slot] = name
					saveLoadouts()
				end
			end
		})
	end
	
	-- drops --
	
	local AutoPickup
	local PickupAmmo
	local PickupHealth
	local drops = {}
	
	local function dropKind(drop)
		if drop:FindFirstChild('AmmoBalanced') then
			return 'Ammo'
		elseif drop:FindFirstChild('Health') then
			return 'Health'
		end
	end
	
	local function touch(part, body)
		if firetouchinterest then
			firetouchinterest(part, body, 0)
			firetouchinterest(part, body, 1)
		end
	end
	
	AutoPickup = vape.Categories.Utility:CreateModule({
		Name = 'AutoPickup',
		Function = function(callback)
			if callback then
				local function add(object)
					if object.Name == '_drop' and object:IsA('BasePart') then
						drops[object] = true
						object.Destroying:Once(function()
							drops[object] = nil
						end)
					end
				end
	
				for _, object in workspace:GetChildren() do
					add(object)
				end
				AutoPickup:Clean(workspace.ChildAdded:Connect(add))
				AutoPickup:Clean(function()
					table.clear(drops)
				end)
	
				task.spawn(function()
					while AutoPickup.Enabled do
						local character = entitylib.character
						local body = character and character.RootPart
						if body and character.Health > 0 then
							for drop in drops do
								local kind = dropKind(drop)
								if kind == 'Health' and PickupHealth.Enabled and character.Health < character.MaxHealth then
									touch(drop, body)
								elseif kind == 'Ammo' and PickupAmmo.Enabled then
									touch(drop, body)
								end
							end
						end
						task.wait(0.2)
					end
				end)
			end
		end,
		Tooltip = 'Picks up the ammo and health drops around you'
	})
	PickupAmmo = AutoPickup:CreateToggle({Name = 'Ammo', Default = true})
	PickupHealth = AutoPickup:CreateToggle({Name = 'Health', Default = true, Tooltip = 'Only when you are hurt'})
	
	-- subspace tripmines --
	
	local Tripmines
	local TeamTrigger
	local collectionService = cloneref(game:GetService('CollectionService'))
	
	Tripmines = vape.Categories.Utility:CreateModule({
		Name = 'SubspaceTripmines',
		Function = function(callback)
			if callback then
				local hitboxes = {}
				local function add(mine)
					local hitbox = mine:WaitForChild('Hitbox', 3)
					if hitbox then
						hitboxes[hitbox] = {PlacedBy = mine:GetAttribute('PlacedByUserID')}
						hitbox.Destroying:Once(function()
							hitboxes[hitbox] = nil
						end)
					end
				end
	
				for _, mine in collectionService:GetTagged('SubspaceTripmine') do
					task.spawn(add, mine)
				end
				Tripmines:Clean(collectionService:GetInstanceAddedSignal('SubspaceTripmine'):Connect(add))
	
				task.spawn(function()
					while Tripmines.Enabled do
						local character = entitylib.character
						local body = character and character.RootPart
						if body and character.Health > 0 then
							for hitbox, data in hitboxes do
								local placer = data.PlacedBy and players:GetPlayerByUserId(data.PlacedBy)
								local friendly = placer == lplr
								if placer and not friendly then
									for _, entity in entitylib.List do
										if entity.Player == placer then
											friendly = not entitylib.isVulnerable(entity)
											break
										end
									end
								end
								-- yours and the ones of your team only go off when asked
								if not friendly or TeamTrigger.Enabled then
									touch(hitbox, body)
								end
							end
						end
						task.wait(0.15)
					end
				end)
			end
		end,
		Tooltip = 'Sets off the tripmines around you before they surprise you'
	})
	TeamTrigger = Tripmines:CreateToggle({
		Name = 'Team trigger',
		Tooltip = 'Also sets off the mines of your team'
	})
	
	-- detection --
	
	local HackerDetector
	local HackerNotify
	local speedTimers = {}
	local lastPositions = {}
	local flagged = {}
	
	HackerDetector = vape.Categories.Utility:CreateModule({
		Name = 'HackerDetector',
		Function = function(callback)
			if callback then
				HackerDetector:Clean(runService.Heartbeat:Connect(function(delta)
					for _, entity in entitylib.List do
						local root = entity.RootPart
						local player = entity.Player
						if player and root and entity.Health > 0 and not flagged[player] then
							local last = lastPositions[player]
							lastPositions[player] = root.Position
	
							if last and (root.Position - last).Magnitude / delta > 200 then
								speedTimers[player] = (speedTimers[player] or 0) + delta
								-- a respawn moves a player far for one frame, a hacker keeps moving
								if speedTimers[player] > 0.25 then
									flagged[player] = true
									if HackerNotify.Enabled then
										vape:CreateNotification('HackerDetector', player.DisplayName .. ' is hacking', 8, 'warning')
									end
								end
							else
								speedTimers[player] = 0
							end
						end
					end
				end))
				HackerDetector:Clean(function()
					table.clear(speedTimers)
					table.clear(lastPositions)
					table.clear(flagged)
				end)
			end
		end,
		Tooltip = 'Warns when a player moves faster than the game allows'
	})
	HackerNotify = HackerDetector:CreateToggle({Name = 'Notify', Default = true})
	
	local ModDetector
	local ModResponses
	local FriendResponses
	local moderatorGroup = 3461453
	local moderatorIds
	local evacuated = false
	
	local function fetchModerators()
		local send = request or http_request or (syn and syn.request)
		if not send then return {} end
	
		local ids = {}
		local success = pcall(function()
			local roles = httpService:JSONDecode(send({
				Url = 'https://groups.roblox.com/v1/groups/' .. moderatorGroup .. '/roles',
				Method = 'GET'
			}).Body).roles
	
			for _, role in roles do
				if role.rank >= 100 and role.memberCount > 0 then
					local cursor = ''
					repeat
						local page = httpService:JSONDecode(send({
							Url = 'https://groups.roblox.com/v1/groups/' .. moderatorGroup .. '/roles/' .. role.id .. '/users?limit=100&sortOrder=Asc' .. cursor,
							Method = 'GET'
						}).Body)
						for _, user in page.data do
							ids[user.userId] = true
						end
						cursor = page.nextPageCursor and '&cursor=' .. page.nextPageCursor or nil
					until not cursor
				end
			end
		end)
	
		return success and ids or {}
	end
	
	local function isModerator(player)
		local success, groups = pcall(function()
			return cloneref(game:GetService('GroupService')):GetGroupsAsync(player.UserId)
		end)
		if not success then return false end
	
		for _, group in groups do
			if group.Id == moderatorGroup and group.Rank >= 100 then
				return true
			end
		end
	
		return false
	end
	
	local function friendsOf(userId)
		local ids = {}
		pcall(function()
			local pages = players:GetFriendsAsync(userId)
			while true do
				for _, friend in pages:GetCurrentPage() do
					ids[friend.Id] = true
				end
				if pages.IsFinished then break end
				pages:AdvanceToNextPageAsync()
			end
		end)
	
		return ids
	end
	
	local function respond(player, section, reason)
		if section.Controls.Notify.Enabled then
			vape:CreateNotification('ModDetector', player.DisplayName .. reason, 10, 'alert')
		end
	
		if evacuated then return end
		if section.Controls.Kick.Enabled then
			evacuated = true
			lplr:Kick(player.DisplayName .. reason)
		elseif section.Controls['To lobby'].Enabled then
			evacuated = true
			cloneref(game:GetService('ExperienceService')):LaunchExperience({placeId = 17625359962})
		end
	end
	
	local function responseControls()
		return {
			{'Notify', 'Toggle', {Default = true}},
			{'Kick', 'Toggle', {}},
			{'To lobby', 'Toggle', {}}
		}
	end
	
	ModDetector = vape.Categories.Utility:CreateModule({
		Name = 'ModDetector',
		Function = function(callback)
			if not callback then return end
	
			evacuated = false
			local checked = {}
			local function classify(player)
				if player == lplr or checked[player] then return end
	
				checked[player] = true
				task.spawn(function()
					if isModerator(player) then
						respond(player, ModResponses, ' is a moderator')
						return
					end
	
					-- the friends of moderators need the list of the moderators
					if FriendResponses.Controls.Notify.Enabled or FriendResponses.Controls.Kick.Enabled or FriendResponses.Controls['To lobby'].Enabled then
						moderatorIds = moderatorIds or fetchModerators()
						for id in friendsOf(player.UserId) do
							if moderatorIds[id] then
								respond(player, FriendResponses, ' is friends with a moderator')
								return
							end
						end
					end
				end)
			end
	
			for _, player in players:GetPlayers() do
				classify(player)
			end
			ModDetector:Clean(players.PlayerAdded:Connect(classify))
			ModDetector:Clean(players.PlayerRemoving:Connect(function(player)
				checked[player] = nil
			end))
		end,
		Tooltip = 'Warns, leaves or goes back to the lobby when a moderator, or a friend of one, is in the match'
	})
	ModResponses = rivals.section(ModDetector, 'Moderator responses', responseControls())
	FriendResponses = rivals.section(ModDetector, 'Mod friend responses', responseControls())
	
end)

run(function()
	-- Lighting service and atmosphere: every option is its own toggle, the ones that stay off are left to the game.
	local lighting = cloneref(game:GetService('Lighting'))
	
	local WorldLighting
	local start
	local sections = {}
	
	local function shade(red, green, blue)
		return rivals.colorDefault(Color3.fromRGB(red, green, blue))
	end
	
	local function colorControl(name, red, green, blue)
		local properties = shade(red, green, blue)
		properties.Name = name
	
		return {name, 'ColorSlider', properties}
	end
	
	WorldLighting = vape.Categories.World:CreateModule({
		Name = 'WorldLighting',
		Function = function(callback)
			if callback then
				start()
			end
		end,
		Tooltip = 'Time of day, brightness, shadows, ambient colors, fog and atmosphere'
	})
	
	sections.Time = rivals.section(WorldLighting, 'Clock time', {
		{'Hour', 'Slider', {Min = 0, Max = 24, Default = 12, Decimal = 10}}
	})
	sections.Latitude = rivals.section(WorldLighting, 'Latitude', {
		{'Degrees', 'Slider', {Min = -90, Max = 90, Default = 41, Decimal = 10}}
	})
	sections.Brightness = rivals.section(WorldLighting, 'Brightness', {
		{'Amount', 'Slider', {Min = 0, Max = 10, Default = 2, Decimal = 10}}
	})
	sections.Exposure = rivals.section(WorldLighting, 'Exposure', {
		{'Compensation', 'Slider', {Min = -5, Max = 5, Default = 0, Decimal = 10}}
	})
	sections.Softness = rivals.section(WorldLighting, 'Shadow softness', {
		{'Amount', 'Slider', {Min = 0, Max = 1, Default = 0.5, Decimal = 100}}
	})
	sections.Style = rivals.section(WorldLighting, 'Lighting style', {
		{'Style', 'Dropdown', {List = {'Soft', 'Realistic'}}}
	})
	sections.ShadowColor = rivals.section(WorldLighting, 'Shadow color', {
		colorControl('Color', 179, 179, 184)
	})
	sections.Ambient = rivals.section(WorldLighting, 'Ambient colors', {
		colorControl('Indoor', 59, 203, 255),
		colorControl('Outdoor', 1, 102, 139)
	})
	sections.Shift = rivals.section(WorldLighting, 'Color shift', {
		colorControl('Top', 100, 160, 255),
		colorControl('Bottom', 20, 40, 90)
	})
	sections.Diffuse = rivals.section(WorldLighting, 'Environment diffuse', {
		{'Scale', 'Slider', {Min = 0, Max = 1, Default = 0, Decimal = 100}}
	})
	sections.Specular = rivals.section(WorldLighting, 'Environment specular', {
		{'Scale', 'Slider', {Min = 0, Max = 1, Default = 0, Decimal = 100}}
	})
	sections.Fog = rivals.section(WorldLighting, 'Fog', {
		colorControl('Color', 192, 192, 192),
		{'Start', 'Slider', {Min = 0, Max = 5000, Default = 0}},
		{'End', 'Slider', {Min = 0, Max = 100000, Default = 100000}}
	})
	local GlobalShadows = WorldLighting:CreateToggle({
		Name = 'Disable global shadows'
	})
	local Quality = WorldLighting:CreateToggle({
		Name = 'Prioritize lighting quality'
	})
	sections.Atmosphere = rivals.section(WorldLighting, 'Atmosphere', {
		{'Density', 'Slider', {Min = 0, Max = 1, Default = 0.4, Decimal = 100}},
		{'Offset', 'Slider', {Min = 0, Max = 1, Default = 0, Decimal = 100}},
		{'Glare', 'Slider', {Min = 0, Max = 10, Default = 0, Decimal = 10}},
		{'Haze', 'Slider', {Min = 0, Max = 10, Default = 0, Decimal = 10}},
		colorControl('Color', 200, 170, 108),
		colorControl('Decay', 92, 60, 14)
	})
	
	local function lightingProperties()
		local wanted = {}
	
		if sections.Time.on() then
			wanted.ClockTime = sections.Time.value('Hour')
		end
		if sections.Latitude.on() then
			wanted.GeographicLatitude = sections.Latitude.value('Degrees')
		end
		if sections.Brightness.on() then
			wanted.Brightness = sections.Brightness.value('Amount')
		end
		if sections.Exposure.on() then
			wanted.ExposureCompensation = sections.Exposure.value('Compensation')
		end
		if sections.Softness.on() then
			wanted.ShadowSoftness = sections.Softness.value('Amount')
		end
		if sections.Style.on() then
			wanted.LightingStyle = Enum.LightingStyle[sections.Style.value('Style')]
		end
		if sections.ShadowColor.on() then
			wanted.ShadowColor = sections.ShadowColor.color('Color')
		end
		if sections.Ambient.on() then
			wanted.Ambient = sections.Ambient.color('Indoor')
			wanted.OutdoorAmbient = sections.Ambient.color('Outdoor')
		end
		if sections.Shift.on() then
			wanted.ColorShift_Top = sections.Shift.color('Top')
			wanted.ColorShift_Bottom = sections.Shift.color('Bottom')
		end
		if sections.Diffuse.on() then
			wanted.EnvironmentDiffuseScale = sections.Diffuse.value('Scale')
		end
		if sections.Specular.on() then
			wanted.EnvironmentSpecularScale = sections.Specular.value('Scale')
		end
		if sections.Fog.on() then
			wanted.FogColor = sections.Fog.color('Color')
			wanted.FogStart = sections.Fog.value('Start')
			wanted.FogEnd = sections.Fog.value('End')
		end
		if GlobalShadows.Enabled then
			wanted.GlobalShadows = false
		end
		if Quality.Enabled then
			wanted.PrioritizeLightingQuality = true
		end
	
		return wanted
	end
	
	-- the game may have its own atmosphere, it is edited then, otherwise one is made while the option is on
	local made
	
	local function getAtmosphere()
		local existing = lighting:FindFirstChildOfClass('Atmosphere')
		if existing and existing ~= made then
			if made then
				made:Destroy()
				made = nil
			end
	
			return existing
		end
	
		if sections.Atmosphere.on() then
			if not made then
				made = Instance.new('Atmosphere')
				made.Parent = lighting
			end
	
			return made
		end
	
		if made then
			made:Destroy()
			made = nil
		end
	end
	
	local function atmosphereProperties()
		local section = sections.Atmosphere
		if not section.on() then
			return {}
		end
	
		return {
			Density = section.value('Density'),
			Offset = section.value('Offset'),
			Glare = section.value('Glare'),
			Haze = section.value('Haze'),
			Color = section.color('Color'),
			Decay = section.color('Decay')
		}
	end
	
	-- started with the module, the overrides stop with it
	function start()
		rivals.override(WorldLighting, function()
			return lighting
		end, lightingProperties)
		rivals.override(WorldLighting, getAtmosphere, atmosphereProperties)
		WorldLighting:Clean(function()
			if made then
				made:Destroy()
				made = nil
			end
		end)
	end
	
end)

run(function()
	-- Post processing effects: each one is an effect of its own placed in Lighting while its option is on.
	local lighting = cloneref(game:GetService('Lighting'))
	local heartbeat = cloneref(game:GetService('RunService')).Heartbeat
	
	local PostProcessing
	local sections = {}
	
	PostProcessing = vape.Categories.World:CreateModule({
		Name = 'PostProcessing',
		Function = function(callback)
			if callback then
				PostProcessing:Clean(rivals.postProcessing())
			end
		end,
		Tooltip = 'Bloom, color correction, tonemapper, depth of field, motion blur and sun rays'
	})
	
	sections.Bloom = rivals.section(PostProcessing, 'Bloom', {
		{'Intensity', 'Slider', {Min = 0, Max = 5, Default = 0.4, Decimal = 100}},
		{'Size', 'Slider', {Min = 0, Max = 56, Default = 24}},
		{'Threshold', 'Slider', {Min = 0, Max = 5, Default = 0.95, Decimal = 100}}
	})
	sections.Correction = rivals.section(PostProcessing, 'Color correction', {
		{'Saturation', 'Slider', {Min = -1, Max = 3, Default = 0, Decimal = 100}},
		{'Brightness', 'Slider', {Min = -1, Max = 1, Default = 0, Decimal = 100}},
		{'Contrast', 'Slider', {Min = -1, Max = 3, Default = 0, Decimal = 100}},
		{'Tint', 'ColorSlider', rivals.colorDefault(Color3.new(1, 1, 1))}
	})
	sections.Grading = rivals.section(PostProcessing, 'Color grading', {
		{'Tonemapper', 'Dropdown', {List = {'Default', 'Retro'}}}
	})
	sections.Depth = rivals.section(PostProcessing, 'Depth of field', {
		{'Far intensity', 'Slider', {Min = 0, Max = 1, Default = 0.75, Decimal = 100}},
		{'Near intensity', 'Slider', {Min = 0, Max = 1, Default = 0.75, Decimal = 100}},
		{'Focus distance', 'Slider', {Min = 0, Max = 500, Default = 20, Decimal = 10}},
		{'In focus radius', 'Slider', {Min = 0, Max = 500, Default = 10, Decimal = 10}}
	})
	sections.Blur = rivals.section(PostProcessing, 'Motion blur', {
		{'Intensity', 'Slider', {Min = 1, Max = 56, Default = 10}},
		{'Sensitivity', 'Slider', {Min = 0.1, Max = 5, Default = 1, Decimal = 10}}
	})
	sections.Rays = rivals.section(PostProcessing, 'Sun rays', {
		{'Intensity', 'Slider', {Min = 0, Max = 1, Default = 0.25, Decimal = 100}},
		{'Spread', 'Slider', {Min = 0, Max = 1, Default = 1, Decimal = 100}}
	})
	
	-- what each effect needs: its class and how it follows the options
	local effects = {
		Bloom = {'BloomEffect', function(effect, section)
			effect.Intensity = section.value('Intensity')
			effect.Size = section.value('Size')
			effect.Threshold = section.value('Threshold')
		end},
		Correction = {'ColorCorrectionEffect', function(effect, section)
			effect.Saturation = section.value('Saturation')
			effect.Brightness = section.value('Brightness')
			effect.Contrast = section.value('Contrast')
			effect.TintColor = section.color('Tint')
		end},
		Grading = {'ColorGradingEffect', function(effect, section)
			effect.TonemapperPreset = Enum.TonemapperPreset[section.value('Tonemapper')]
		end},
		Depth = {'DepthOfFieldEffect', function(effect, section)
			effect.FarIntensity = section.value('Far intensity')
			effect.NearIntensity = section.value('Near intensity')
			effect.FocusDistance = section.value('Focus distance')
			effect.InFocusRadius = section.value('In focus radius')
		end},
		Rays = {'SunRaysEffect', function(effect, section)
			effect.Intensity = section.value('Intensity')
			effect.Spread = section.value('Spread')
		end}
	}
	
	local lastLook
	local smoothed = 0
	
	-- the roblox blur is not a motion blur, it gets stronger as the camera turns
	local function motionBlur(effect, section, delta)
		local camera = workspace.CurrentCamera
		local look = camera.CFrame.LookVector
		local turn = lastLook and math.deg(math.acos(math.clamp(look:Dot(lastLook), -1, 1))) / math.max(delta, 1 / 240) or 0
		lastLook = look
	
		local target = math.min(turn * section.value('Sensitivity') / 30, 1) * section.value('Intensity')
		smoothed += (target - smoothed) * math.min(delta * 12, 1)
		effect.Size = smoothed
	end
	
	function rivals.postProcessing()
		local made = {}
		local blur
	
		local connection = heartbeat:Connect(function(delta)
			for key, definition in effects do
				local section = sections[key]
				local effect = made[key]
	
				if section.on() then
					if not effect then
						effect = Instance.new(definition[1])
						effect.Name = 'Atlantic' .. key
						effect.Parent = lighting
						made[key] = effect
					end
					definition[2](effect, section)
				elseif effect then
					effect:Destroy()
					made[key] = nil
				end
			end
	
			if sections.Blur.on() then
				if not blur then
					blur = Instance.new('BlurEffect')
					blur.Name = 'AtlanticMotionBlur'
					blur.Size = 0
					blur.Parent = lighting
				end
				motionBlur(blur, sections.Blur, delta)
			elseif blur then
				blur:Destroy()
				blur = nil
			end
		end)
	
		return function()
			connection:Disconnect()
			for _, effect in made do
				effect:Destroy()
			end
			if blur then
				blur:Destroy()
			end
	
			table.clear(made)
			lastLook = nil
			smoothed = 0
		end
	end
	
end)

run(function()
	-- Sky changer: 72 skybox presets, with the sun and the moon.
	local skyboxes = {
		GreenHaze = {
			SkyboxUp = 'rbxassetid://160193458',
			SkyboxBk = 'rbxassetid://160193404',
			SkyboxFt = 'rbxassetid://160193461',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://160193469',
			SkyboxRt = 'rbxassetid://160193463',
			SkyboxDn = 'rbxassetid://160193466',
		},
		Space2 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://11844053742',
			MoonTextureId = 'rbxassetid://11844121592',
			SkyboxBk = 'rbxassetid://11844076072',
			SkyboxDn = 'rbxassetid://11844069700',
			SkyboxFt = 'rbxassetid://11844067209',
			SunAngularSize = 11,
			SkyboxLf = 'rbxassetid://11844063543',
			SkyboxRt = 'rbxassetid://11844058446',
			MoonAngularSize = 20,
		},
		PinkMountains = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://160188588',
			SkyboxFt = 'rbxassetid://160188609',
			SkyboxLf = 'rbxassetid://160188589',
			SkyboxDn = 'rbxassetid://160188614',
			SunAngularSize = 21,
			SkyboxBk = 'rbxassetid://160188495',
			SkyboxRt = 'rbxassetid://160188597',
			MoonAngularSize = 0,
		},
		Valentines = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://11427771954',
			SkyboxFt = 'rbxassetid://11427769401',
			SkyboxLf = 'rbxassetid://11427769401',
			SkyboxDn = 'rbxassetid://11427770685',
			SunAngularSize = 21,
			SkyboxBk = 'rbxassetid://11427769401',
			SkyboxRt = 'rbxassetid://11427769401',
			MoonAngularSize = 0,
		},
		PinkArt = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://79190209626172',
			SkyboxFt = 'rbxassetid://104560113223878',
			SkyboxLf = 'rbxassetid://80395333901607',
			SkyboxDn = 'rbxassetid://78865378050055',
			SunAngularSize = 21,
			SkyboxBk = 'rbxassetid://71607054149497',
			SkyboxRt = 'rbxassetid://87570388049514',
			MoonAngularSize = 0,
		},
		PurplePlanet = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://16262366016',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://16262360469',
			SkyboxLf = 'rbxassetid://16262362003',
			SkyboxDn = 'rbxassetid://16262358026',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxBk = 'rbxassetid://16262356578',
			SkyboxRt = 'rbxassetid://16262363873',
			MoonAngularSize = 0,
		},
		Blizzard = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://16653228333',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://16653221738',
			SkyboxFt = 'rbxassetid://16653224051',
			SkyboxDn = 'rbxassetid://16653222701',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://16653225849',
			SkyboxRt = 'rbxassetid://16653227200',
			MoonAngularSize = 0,
		},
		Winter = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://155674931',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://155657655',
			SkyboxFt = 'rbxassetid://155657609',
			SkyboxLf = 'rbxassetid://155657671',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxDn = 'rbxassetid://155674246',
			SkyboxRt = 'rbxassetid://155657619',
			MoonAngularSize = 11,
		},
		FlamingSunset = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://415688354',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://415688378',
			SkyboxFt = 'rbxassetid://415688242',
			SkyboxDn = 'rbxassetid://415688193',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://415688310',
			SkyboxRt = 'rbxassetid://415688274',
			MoonAngularSize = 0,
		},
		Mountains = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://15359412677',
			SkyboxLf = 'rbxassetid://15359411633',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://15359411132',
			SkyboxBk = 'rbxassetid://15359410490',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://15359412131',
			SkyboxRt = 'rbxassetid://15359417656',
			MoonAngularSize = 0,
		},
		FPSBoost = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://11457548274',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://11457548274',
			SkyboxLf = 'rbxassetid://11457548274',
			SkyboxDn = 'rbxassetid://11457548274',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxBk = 'rbxassetid://11457548274',
			SkyboxRt = 'rbxassetid://11457548274',
			MoonAngularSize = 0,
		},
		AestheticMountains = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://15470207755',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://15470202648',
			SkyboxBk = 'rbxassetid://15470198023',
			SkyboxFt = 'rbxassetid://15470200128',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 21,
			SkyboxDn = 'rbxassetid://15470151245',
			SkyboxRt = 'rbxassetid://15470204862',
			MoonAngularSize = 11,
		},
		BetterNight3 = {
			StarCount = 500,
			SkyboxUp = 'rbxassetid://2670644331',
			MoonTextureId = 'rbxassetid://1075087760',
			SkyboxLf = 'rbxassetid://2670643070',
			SkyboxBk = 'rbxassetid://2670643994',
			SkyboxFt = 'rbxassetid://2670643214',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 21,
			SkyboxDn = 'rbxassetid://2670643365',
			SkyboxRt = 'rbxassetid://2670644173',
			MoonAngularSize = 1.5,
		},
		Galaxy2 = {
			StarCount = 500,
			SkyboxUp = 'rbxassetid://14164405298',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://14164398493',
			SkyboxBk = 'rbxassetid://14164368678',
			SkyboxFt = 'rbxassetid://14164389230',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://14164386126',
			SkyboxRt = 'rbxassetid://14164402782',
			MoonAngularSize = 0,
		},
		Aesthetic3 = {
			StarCount = 500,
			SkyboxUp = 'rbxassetid://151165227',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://151165191',
			SkyboxBk = 'rbxassetid://151165214',
			SkyboxFt = 'rbxassetid://151165224',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://151165197',
			SkyboxRt = 'rbxassetid://151165206',
			MoonAngularSize = 0,
		},
		PurpleSpace = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://15983964246',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://15983967420',
			SkyboxBk = 'rbxassetid://15983968922',
			SkyboxFt = 'rbxassetid://5260817288',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://15983966825',
			SkyboxRt = 'rbxassetid://15983966246',
			MoonAngularSize = 0,
		},
		Pink = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://271077958',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://271042310',
			SkyboxBk = 'rbxassetid://271042516',
			SkyboxFt = 'rbxassetid://271042556',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://271077243',
			SkyboxRt = 'rbxassetid://271042467',
			MoonAngularSize = 0,
		},
		PurpleNight = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://5084576400',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://5260817288',
			SkyboxBk = 'rbxassetid://5260808177',
			SkyboxDn = 'rbxassetid://5260653793',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://5260800833',
			SkyboxRt = 'rbxassetid://5260800833',
			MoonAngularSize = 0,
		},
		Flame = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://6286790025',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://6286785801',
			SkyboxBk = 'rbxassetid://6286780109',
			SkyboxFt = 'rbxassetid://6286784186',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxDn = 'rbxassetid://6286782353',
			SkyboxRt = 'rbxassetid://6286788245',
			MoonAngularSize = 0,
		},
		Galaxy3 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://14543371676',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://14543257810',
			SkyboxBk = 'rbxassetid://14543264135',
			SkyboxDn = 'rbxassetid://14543358958',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://14543275895',
			SkyboxRt = 'rbxassetid://14543280890',
			MoonAngularSize = 0,
		},
		Storm = {
			SkyboxUp = 'rbxassetid://1618913654',
			MoonTextureId = 'rbxassetid://1075087760',
			SkyboxFt = 'rbxassetid://1618913244',
			SkyboxBk = 'rbxassetid://1618912481',
			SkyboxDn = 'rbxassetid://1618913943',
			SunTextureId = 'rbxassetid://1084351190',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://1618912849',
			SkyboxRt = 'rbxassetid://1618911568',
			MoonAngularSize = 0,
		},
		Milkyway = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://137817405681365',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://104400530594543',
			SkyboxBk = 'rbxassetid://129876530632297',
			SkyboxDn = 'rbxassetid://108406529909981',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://73372229972523',
			SkyboxRt = 'rbxassetid://87408857415924',
			MoonAngularSize = 0,
		},
		PurpleClouds = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://570557727',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://570557775',
			SkyboxLf = 'rbxassetid://570557620',
			SkyboxBk = 'rbxassetid://570557514',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://570557559',
			SkyboxRt = 'rbxassetid://570557672',
			MoonAngularSize = 0,
		},
		BlueClouds = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://591059642',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://591057861',
			SkyboxBk = 'rbxassetid://591058823',
			SkyboxFt = 'rbxassetid://591058104',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://591059876',
			SkyboxRt = 'rbxassetid://591057625',
			MoonAngularSize = 0,
		},
		BetterNight = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://15470303050',
			SkyboxFt = 'rbxassetid://15470294431',
			SkyboxBk = 'rbxassetid://15470289121',
			SkyboxDn = 'rbxassetid://15470291746',
			SkyboxLf = 'rbxassetid://15470297162',
			SkyboxRt = 'rbxassetid://15470299887',
		},
		Cloudy = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://4495867486',
			SkyboxFt = 'rbxassetid://4495865458',
			SkyboxBk = 'rbxassetid://4495864450',
			SkyboxDn = 'rbxassetid://4495864887',
			SkyboxLf = 'rbxassetid://4495866035',
			SkyboxRt = 'rbxassetid://4495866584',
		},
		NetherWorld = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://14365019327',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://14365018399',
			SkyboxLf = 'rbxassetid://14365018705',
			SkyboxDn = 'rbxassetid://14365023350',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxBk = 'rbxassetid://14365019002',
			SkyboxRt = 'rbxassetid://14365018143',
			MoonAngularSize = 0,
		},
		NewYork = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://11333967970',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://11333973069',
			SkyboxFt = 'rbxassetid://11333964303',
			SkyboxDn = 'rbxassetid://11333969768',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://11333971332',
			SkyboxRt = 'rbxassetid://11333982864',
			MoonAngularSize = 0,
		},
		Purple2 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://8107849791',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://8107841671',
			SkyboxFt = 'rbxassetid://8107841671',
			SkyboxDn = 'rbxassetid://6444884785',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 11,
			SkyboxLf = 'rbxassetid://8107841671',
			SkyboxRt = 'rbxassetid://8107841671',
			MoonAngularSize = 0,
		},
		FunnyStorm = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://6280942402',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://6280935347',
			SkyboxLf = 'rbxassetid://6280938749',
			SkyboxBk = 'rbxassetid://6280934001',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://6280936575',
			SkyboxRt = 'rbxassetid://6280940989',
			MoonAngularSize = 0,
		},
		Galaxy = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://159454288',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://159454293',
			SkyboxLf = 'rbxassetid://159454293',
			SkyboxDn = 'rbxassetid://159454296',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxBk = 'rbxassetid://159454299',
			SkyboxRt = 'rbxassetid://159454293',
			MoonAngularSize = 0,
		},
		BlueSpace = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://16876552681',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://16876548320',
			SkyboxBk = 'rbxassetid://16876541778',
			SkyboxFt = 'rbxassetid://16876546384',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxDn = 'rbxassetid://16876543880',
			SkyboxRt = 'rbxassetid://16876550345',
			MoonAngularSize = 0,
		},
		Purple3 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://433274285',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://433274131',
			SkyboxLf = 'rbxassetid://433274370',
			SkyboxDn = 'rbxassetid://433274194',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxBk = 'rbxassetid://433274085',
			SkyboxRt = 'rbxassetid://433274429',
			MoonAngularSize = 0,
		},
		Nebula2 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://16932810138',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://16932800523',
			SkyboxLf = 'rbxassetid://16932803722',
			SkyboxDn = 'rbxassetid://16932797813',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxBk = 'rbxassetid://16932794531',
			SkyboxRt = 'rbxassetid://16932806825',
			MoonAngularSize = 0,
		},
		Nebula = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://5260824661',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://5260800833',
			SkyboxDn = 'rbxassetid://5260653793',
			SkyboxBk = 'rbxassetid://5260808177',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxFt = 'rbxassetid://5260817288',
			SkyboxRt = 'rbxassetid://5260811073',
			MoonAngularSize = 0,
		},
		LunarNight = {
			StarCount = 0,
			SkyboxUp = 'rbxassetid://187712111',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://187713366',
			SkyboxFt = 'rbxassetid://187712836',
			SkyboxLf = 'rbxassetid://187713755',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://187712428',
			SkyboxRt = 'rbxassetid://187714525',
			MoonAngularSize = 0,
		},
		Purple = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://8539981085',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://8539982183',
			SkyboxFt = 'rbxassetid://8539981721',
			SkyboxLf = 'rbxassetid://8539981424',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://8539981943',
			SkyboxRt = 'rbxassetid://8539980766',
			MoonAngularSize = 0,
		},
		Hell = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://11730857150',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://11730840088',
			SkyboxFt = 'rbxassetid://11730849615',
			SkyboxLf = 'rbxassetid://11730852920',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://11730842997',
			SkyboxRt = 'rbxassetid://11730855491',
			MoonAngularSize = 11,
		},
		Nebula6 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://16694204069',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://16694197080',
			SkyboxDn = 'rbxassetid://16694190947',
			SkyboxBk = 'rbxassetid://16694187412',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://16694194795',
			SkyboxRt = 'rbxassetid://16694200892',
			MoonAngularSize = 11,
		},
		DarkishPink = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://570555929',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://570555840',
			SkyboxDn = 'rbxassetid://570555964',
			SkyboxBk = 'rbxassetid://570555736',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://570555800',
			SkyboxRt = 'rbxassetid://570555882',
			MoonAngularSize = 11,
		},
		RedNight = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://401664936',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://401664839',
			SkyboxFt = 'rbxassetid://401664960',
			SkyboxLf = 'rbxassetid://401664881',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://401664862',
			SkyboxRt = 'rbxassetid://401664901',
			MoonAngularSize = 0,
		},
		Space = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://166510114',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://166510057',
			SkyboxBk = 'rbxassetid://166509999',
			SkyboxFt = 'rbxassetid://166510116',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://166510092',
			SkyboxRt = 'rbxassetid://166510131',
			MoonAngularSize = 0,
		},
		OverPlanet = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://165052345',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://165052365',
			SkyboxDn = 'rbxassetid://165052286',
			SkyboxBk = 'rbxassetid://165052268',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://165052328',
			SkyboxRt = 'rbxassetid://165052306',
			MoonAngularSize = 11,
		},
		Orange = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://150939082',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://150939038',
			SkyboxBk = 'rbxassetid://150939022',
			SkyboxFt = 'rbxassetid://150939047',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://150939056',
			SkyboxRt = 'rbxassetid://150939063',
			MoonAngularSize = 0,
		},
		Pastel = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://2128462236',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://2128462480',
			SkyboxBk = 'rbxassetid://2128458653',
			SkyboxFt = 'rbxassetid://2128458653',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://2128462027',
			SkyboxRt = 'rbxassetid://2128462027',
			MoonAngularSize = 0,
		},
		Beach = {
			StarCount = 0,
			SkyboxUp = 'rbxassetid://173380790',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://173380627',
			SkyboxBk = 'rbxassetid://173380597',
			SkyboxFt = 'rbxassetid://173380642',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://173380671',
			SkyboxRt = 'rbxassetid://173380774',
			MoonAngularSize = 11,
		},
		FakeClouds = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://8496897504',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://8496896250',
			SkyboxBk = 'rbxassetid://8496892810',
			SkyboxFt = 'rbxassetid://8496892810',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://8496892810',
			SkyboxRt = 'rbxassetid://8496892810',
			MoonAngularSize = 0,
		},
		Aesthetic2 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://600835177',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://600830446',
			SkyboxFt = 'rbxassetid://600832720',
			SkyboxLf = 'rbxassetid://600886090',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://600831635',
			SkyboxRt = 'rbxassetid://600833862',
			MoonAngularSize = 0,
		},
		Nebula4 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://17103639457',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://17103622190',
			SkyboxBk = 'rbxassetid://17103618635',
			SkyboxFt = 'rbxassetid://17103624898',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://17103628153',
			SkyboxRt = 'rbxassetid://17103636666',
			MoonAngularSize = 0,
		},
		BluePlanet = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://16889004122',
			SkyboxLf = 'rbxassetid://16888998994',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://16888991855',
			SkyboxBk = 'rbxassetid://16888989874',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://16888995219',
			SkyboxRt = 'rbxassetid://16889000916',
			MoonAngularSize = 0,
		},
		Nebula5 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://17124369657',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://17124359797',
			SkyboxBk = 'rbxassetid://17124357467',
			SkyboxFt = 'rbxassetid://17124362093',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://17124365127',
			SkyboxRt = 'rbxassetid://17124367200',
			MoonAngularSize = 0,
		},
		LunarNight2 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://14365026442',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://14365026242',
			SkyboxLf = 'rbxassetid://14365025904',
			SkyboxBk = 'rbxassetid://14365026085',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 21,
			SkyboxFt = 'rbxassetid://14365025735',
			SkyboxRt = 'rbxassetid://14365025444',
			MoonAngularSize = 0,
		},
		Pinkie = {
			StarCount = 0,
			SkyboxUp = 'rbxassetid://11554996247',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxDn = 'rbxassetid://11555013415',
			SkyboxBk = 'rbxassetid://11555017034',
			SkyboxFt = 'rbxassetid://11555010145',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://11555006545',
			SkyboxRt = 'rbxassetid://11555000712',
			MoonAngularSize = 1.5,
		},
		PurpleMountains = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://17901365106',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://17901359687',
			SkyboxDn = 'rbxassetid://17901366771',
			SkyboxBk = 'rbxassetid://17901353811',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxFt = 'rbxassetid://17901356262',
			SkyboxRt = 'rbxassetid://17901362326',
			MoonAngularSize = 0,
		},
		DarkClouds = {
			StarCount = 0,
			SkyboxUp = 'rbxassetid://190477146',
			SkyboxDn = 'rbxassetid://190477222',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://190477185',
			SkyboxBk = 'rbxassetid://190477248',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxFt = 'rbxassetid://190477200',
			SkyboxRt = 'rbxassetid://190477166',
			MoonAngularSize = 1.5,
		},
		BetterNight2 = {
			StarCount = 3000,
			SkyboxBk = 'rbxassetid://248431616',
			SkyboxUp = 'rbxassetid://248431605',
			SkyboxDn = 'rbxassetid://248431677',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://248431686',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxFt = 'rbxassetid://248431598',
			SkyboxRt = 'rbxassetid://248431611',
			MoonAngularSize = 1.5,
		},
		DarkMountains = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://5098819127',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://5098814730',
			SkyboxFt = 'rbxassetid://5098815653',
			SkyboxDn = 'rbxassetid://5098815227',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://5098816155',
			SkyboxRt = 'rbxassetid://5098820352',
			MoonAngularSize = 0,
		},
		Nebula3 = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://17839226876',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxBk = 'rbxassetid://17839210699',
			SkyboxFt = 'rbxassetid://17839218166',
			SkyboxLf = 'rbxassetid://17839220800',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://17839215896',
			SkyboxRt = 'rbxassetid://17839223605',
			MoonAngularSize = 0,
		},
		BetterSky = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://591059642',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxLf = 'rbxassetid://591057861',
			SkyboxBk = 'rbxassetid://591058823',
			SkyboxFt = 'rbxassetid://591058104',
			SunTextureId = 'rbxassetid://6196665106',
			SunAngularSize = 0,
			SkyboxDn = 'rbxassetid://591059876',
			SkyboxRt = 'rbxassetid://591057625',
			MoonAngularSize = 0,
		},
		MagentaOrange = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://566616187',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://566616141',
			SkyboxBk = 'rbxassetid://566616113',
			SkyboxDn = 'rbxassetid://566616232',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://566616044',
			SkyboxRt = 'rbxassetid://566616082',
			MoonAngularSize = 0,
		},
		Aesthetic = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://1417494643',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://1417494253',
			SkyboxBk = 'rbxassetid://1417494030',
			SkyboxDn = 'rbxassetid://1417494146',
			SunTextureId = 'rbxassetid://8281961896',
			SunAngularSize = 0,
			SkyboxLf = 'rbxassetid://1417494402',
			SkyboxRt = 'rbxassetid://1417494499',
			MoonAngularSize = 0,
		},
		Alien = {
			StarCount = 0,
			SkyboxUp = 'rbxassetid://159248176',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://159248187',
			SkyboxBk = 'rbxassetid://159248188',
			SkyboxDn = 'rbxassetid://159248183',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://159248173',
			SkyboxRt = 'rbxassetid://159248192',
			MoonAngularSize = 0,
		},
		Lunar = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://179724054',
			MoonTextureId = 'rbxasset://sky/moon.jpg',
			SkyboxFt = 'rbxassetid://179724018',
			SkyboxBk = 'rbxassetid://179723991',
			SkyboxDn = 'rbxassetid://179724005',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://179724029',
			SkyboxRt = 'rbxassetid://179724037',
			MoonAngularSize = 0,
		},
		Retro = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://16642401907',
			MoonTextureId = 'rbxasset://sky/moon.jpg',
			SkyboxFt = 'rbxassetid://16642398372',
			SkyboxBk = 'rbxassetid://16642396302',
			SkyboxDn = 'rbxassetid://16642397027',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://16642399309',
			SkyboxRt = 'rbxassetid://16642400745',
			MoonAngularSize = 0,
		},
		Realistic = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://402560052',
			MoonTextureId = 'rbxasset://sky/moon.jpg',
			SkyboxFt = 'rbxassetid://402559953',
			SkyboxBk = 'rbxassetid://402559900',
			SkyboxDn = 'rbxassetid://402559927',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://402559983',
			SkyboxRt = 'rbxassetid://402560019',
			MoonAngularSize = 0,
		},
		Midnight = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://154185031',
			MoonTextureId = 'rbxasset://sky/moon.jpg',
			SkyboxFt = 'rbxassetid://154185021',
			SkyboxBk = 'rbxassetid://154185004',
			SkyboxDn = 'rbxassetid://154184960',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://154184943',
			SkyboxRt = 'rbxassetid://154184972',
			MoonAngularSize = 0,
		},
		Antartica = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://2118766003',
			MoonTextureId = 'rbxasset://sky/moon.jpg',
			SkyboxFt = 'rbxassetid://2118765204',
			SkyboxBk = 'rbxassetid://2118763079',
			SkyboxDn = 'rbxassetid://2118766919',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://2118764070',
			SkyboxRt = 'rbxassetid://2118761853',
		},
		Moon = {
			StarCount = 3000,
			SkyboxUp = 'rbxassetid://17489393055',
			MoonTextureId = 'rbxasset://sky/moon.jpg',
			SkyboxFt = 'rbxassetid://17489388310',
			SkyboxBk = 'rbxassetid://17489386489',
			SkyboxDn = 'rbxassetid://17489387417',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://17489389632',
			SkyboxRt = 'rbxassetid://17489391101',
		},
		NightMountains = {
			StarCount = 3000,
			MoonAngularSize = 11,
			SkyboxUp = 'rbxassetid://264907379',
			MoonTextureId = 'rbxasset://sky/moon.jpg',
			SkyboxFt = 'rbxassetid://264909420',
			SkyboxBk = 'rbxassetid://264908339',
			SkyboxDn = 'rbxassetid://264907909',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://264909758',
			SkyboxRt = 'rbxassetid://264908886',
		},
		Art = {
			StarCount = 3000,
			MoonAngularSize = 11,
			SkyboxUp = 'rbxassetid://9831769868',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://9831766232',
			SkyboxBk = 'rbxassetid://9831762777',
			SkyboxDn = 'rbxassetid://9831764283',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://9831768023',
			SkyboxRt = 'rbxassetid://9831768909',
		},
		Ame = {
			StarCount = 3000,
			MoonAngularSize = 11,
			SkyboxUp = 'rbxassetid://160186148',
			MoonTextureId = 'rbxassetid://6444320592',
			SkyboxFt = 'rbxassetid://160186027',
			SkyboxBk = 'rbxassetid://160185927',
			SkyboxDn = 'rbxassetid://160185945',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://160186075',
			SkyboxRt = 'rbxassetid://160186126',
		},
		Dawn = {
			StarCount = 3000,
			MoonAngularSize = 11,
			SkyboxUp = 'rbxassetid://250381047',
			SkyboxFt = 'rbxassetid://250380916',
			SkyboxBk = 'rbxassetid://250381017',
			SkyboxDn = 'rbxassetid://254156892',
			SunTextureId = 'rbxasset://sky/sun.jpg',
			SunAngularSize = 21,
			SkyboxLf = 'rbxassetid://250380953',
			SkyboxRt = 'rbxassetid://250380985',
		},
	}
	
	local SkyChanger
	local Preset
	local Stars
	local SunSize
	local MoonSize
	local sky
	local stashed = {}
	local names = {}
	
	for name in skyboxes do
		table.insert(names, name)
	end
	table.sort(names)
	
	-- the skies of the game are put aside while ours is shown
	local function stash(object)
		if object:IsA('Sky') and object ~= sky and not stashed[object] then
			stashed[object] = true
			object.Parent = nil
		end
	end
	
	local function apply()
		local data = skyboxes[Preset.Value]
		if not (sky and data) then return end
	
		sky.SkyboxUp = data.SkyboxUp or ''
		sky.SkyboxDn = data.SkyboxDn or data.SkyboxUp or ''
		sky.SkyboxFt = data.SkyboxFt or ''
		sky.SkyboxBk = data.SkyboxBk or ''
		sky.SkyboxLf = data.SkyboxLf or ''
		sky.SkyboxRt = data.SkyboxRt or ''
		sky.StarCount = Stars.Enabled and data.StarCount or 0
		sky.SunTextureId = data.SunTextureId or 'rbxasset://sky/sun.jpg'
		sky.MoonTextureId = data.MoonTextureId or 'rbxasset://sky/moon.jpg'
		sky.SunAngularSize = SunSize.Value >= 0 and SunSize.Value or data.SunAngularSize or 21
		sky.MoonAngularSize = MoonSize.Value >= 0 and MoonSize.Value or data.MoonAngularSize or 11
	end
	
	SkyChanger = vape.Categories.World:CreateModule({
		Name = 'SkyChanger',
		Function = function(callback)
			local lighting = cloneref(game:GetService('Lighting'))
	
			if callback then
				sky = Instance.new('Sky')
				sky.Name = 'AtlanticSky'
				for _, object in lighting:GetChildren() do
					stash(object)
				end
				sky.Parent = lighting
				SkyChanger:Clean(lighting.ChildAdded:Connect(stash))
				apply()
			else
				if sky then
					sky:Destroy()
					sky = nil
				end
				for object in stashed do
					object.Parent = lighting
				end
				table.clear(stashed)
			end
		end,
		Tooltip = 'Replaces the sky with one of ' .. #names .. ' skyboxes'
	})
	Preset = SkyChanger:CreateDropdown({
		Name = 'Skybox',
		List = names,
		Function = apply
	})
	Stars = SkyChanger:CreateToggle({
		Name = 'Stars',
		Default = true,
		Function = apply
	})
	SunSize = SkyChanger:CreateSlider({
		Name = 'Sun size',
		Min = -1,
		Max = 60,
		Default = -1,
		Function = apply,
		Tooltip = '-1 keeps the size of the skybox'
	})
	MoonSize = SkyChanger:CreateSlider({
		Name = 'Moon size',
		Min = -1,
		Max = 60,
		Default = -1,
		Function = apply,
		Tooltip = '-1 keeps the size of the skybox'
	})
	
end)

run(function()
	-- Weather: snow, rain or blizzard around the camera, with lightning and an ambient sound.
	local lighting = cloneref(game:GetService('Lighting'))
	local debris = cloneref(game:GetService('Debris'))
	
	local Weather
	local Preset
	local Intensity
	local Rate
	local Height
	local Speed
	local Glow
	local Size
	local Spread
	local Color
	local WindStrength
	local WindAngle
	local sections = {}
	
	-- rate, speed, size, texture and orientation of each weather, the sliders scale them
	local presets = {
		Snow = {Rate = 120, Speed = 9, Size = 0.28, Transparency = 0.15, Orientation = Enum.ParticleOrientation.FacingCamera},
		Rain = {Rate = 380, Speed = 85, Size = 1.6, Transparency = 0.45, Orientation = Enum.ParticleOrientation.VelocityParallel},
		Blizzard = {Rate = 420, Speed = 28, Size = 0.3, Transparency = 0.1, Orientation = Enum.ParticleOrientation.FacingCamera}
	}
	local texture = 'rbxasset://textures/particles/sparkles_main.dds'
	
	Weather = vape.Categories.World:CreateModule({
		Name = 'WorldWeather',
		Function = function(callback)
			if callback then
				Weather:Clean(rivals.weather())
			end
		end,
		Tooltip = 'Snow, rain or blizzard around you, with lightning and an ambient sound'
	})
	Preset = Weather:CreateDropdown({
		Name = 'Weather',
		List = {'Snow', 'Rain', 'Blizzard'}
	})
	Intensity = Weather:CreateSlider({Name = 'Intensity', Min = 0, Max = 2, Default = 1, Decimal = 100})
	Rate = Weather:CreateSlider({Name = 'Rate', Min = 0, Max = 3, Default = 1, Decimal = 100})
	Height = Weather:CreateSlider({Name = 'Height', Min = 10, Max = 100, Default = 45})
	Speed = Weather:CreateSlider({Name = 'Speed', Min = 0.5, Max = 3, Default = 1, Decimal = 100})
	Glow = Weather:CreateSlider({Name = 'Glow', Min = 0, Max = 1, Default = 0.6, Decimal = 100})
	Size = Weather:CreateSlider({Name = 'Size', Min = 0.5, Max = 2, Default = 1, Decimal = 100})
	Spread = Weather:CreateSlider({Name = 'Spread', Min = 0, Max = 3, Default = 1, Decimal = 100})
	Color = Weather:CreateColorSlider({
		Name = 'Color',
		DefaultSat = 0,
		DefaultValue = 1
	})
	WindStrength = Weather:CreateSlider({Name = 'Wind strength', Min = 0, Max = 20, Default = 0})
	WindAngle = Weather:CreateSlider({Name = 'Wind angle', Min = 0, Max = 360, Default = 0})
	
	sections.Ambience = rivals.section(Weather, 'Ambient sound', {
		{'Sound', 'TextBox', {Placeholder = 'id, link or file'}},
		{'Volume', 'Slider', {Min = 0, Max = 5, Default = 1, Decimal = 10}}
	})
	sections.Lightning = rivals.section(Weather, 'Lightning', {
		{'Color', 'ColorSlider', rivals.colorDefault(Color3.fromRGB(214, 230, 255))},
		{'Interval', 'Slider', {Min = 0.2, Max = 10, Default = 2, Decimal = 10}},
		{'Distance', 'Slider', {Min = 10, Max = 200, Default = 80}},
		{'Height', 'Slider', {Min = 50, Max = 400, Default = 220}},
		{'Thickness', 'Slider', {Min = 0.5, Max = 12, Default = 4, Decimal = 10}},
		{'Jaggedness', 'Slider', {Min = 0, Max = 20, Default = 7}},
		{'Branches', 'Slider', {Min = 0, Max = 24, Default = 12}},
		{'Flash', 'Slider', {Min = 0, Max = 20, Default = 8}}
	})
	sections.Sparks = rivals.section(Weather, 'Lightning sparks', {
		{'Color', 'ColorSlider', rivals.colorDefault(Color3.fromRGB(238, 246, 255))},
		{'Count', 'Slider', {Min = 0, Max = 100, Default = 18}},
		{'Thickness', 'Slider', {Min = 0.2, Max = 6, Default = 2.2, Decimal = 10}},
		{'Distance', 'Slider', {Min = 1, Max = 80, Default = 22}},
		{'Speed', 'Slider', {Min = 1, Max = 80, Default = 22}}
	})
	sections.Explosion = rivals.section(Weather, 'Lightning explosion', {
		{'Color', 'ColorSlider', rivals.colorDefault(Color3.fromRGB(150, 200, 255))},
		{'Size', 'Slider', {Min = 0.1, Max = 3, Default = 0.45, Decimal = 100}},
		{'Bolts', 'Slider', {Min = 0, Max = 40, Default = 14}}
	})
	sections.Thunder = rivals.section(Weather, 'Lightning sound', {
		{'Sound', 'TextBox', {Placeholder = 'id, link or file'}},
		{'Volume', 'Slider', {Min = 0, Max = 5, Default = 1, Decimal = 10}},
		{'Delay', 'Toggle', {Default = true, Tooltip = 'The thunder comes after the flash, like in real life'}}
	})
	
	-- an id, a link or a file of the workspace, links are downloaded once
	local assets = {}
	
	local function soundAsset(text)
		text = (text or ''):gsub('^%s+', ''):gsub('%s+$', '')
		if text == '' then return end
		if assets[text] ~= nil then
			return assets[text] or nil
		end
	
		if text:match('^%d+$') then
			assets[text] = 'rbxassetid://' .. text
		elseif text:match('^rbxasset') then
			assets[text] = text
		elseif text:match('^https?://') then
			assets[text] = false
			task.spawn(function()
				local success, result = pcall(function()
					local sum = 0
					for index = 1, #text do
						sum = (sum * 31 + text:byte(index)) % 1000003
					end
					pcall(makefolder, 'atlanticv5/sounds')
	
					local path = 'atlanticv5/sounds/' .. sum .. '.ogg'
					if not isfile(path) then
						writefile(path, game:HttpGet(text))
					end
	
					return getcustomasset(path)
				end)
				assets[text] = success and result or false
			end)
			return
		elseif isfile and isfile(text) then
			assets[text] = getcustomasset(text)
		else
			assets[text] = false
		end
	
		return assets[text] or nil
	end
	
	local function ground(camera, x, z, params)
		local position = camera.CFrame.Position
		local top = Vector3.new(x, position.Y + sections.Lightning.value('Height'), z)
		local hit = workspace:Raycast(top, Vector3.new(0, -(sections.Lightning.value('Height') + 600), 0), params)
	
		return top, hit and hit.Position or Vector3.new(x, position.Y - 5, z)
	end
	
	local function segment(folder, from, to, thickness, color)
		local length = (to - from).Magnitude
		local part = Instance.new('Part')
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Material = Enum.Material.Neon
		part.Color = color
		part.Size = Vector3.new(thickness, thickness, math.max(length, 0.05))
		part.CFrame = CFrame.lookAt(from, to) * CFrame.new(0, 0, -length / 2)
		part.Parent = folder
	
		return part
	end
	
	-- a path between two points that wanders off by the jaggedness
	local function path(from, to, pieces, jaggedness)
		local points = {from}
		for index = 1, pieces - 1 do
			local base = from:Lerp(to, index / pieces)
			table.insert(points, base + Vector3.new(math.random() - 0.5, 0, math.random() - 0.5) * jaggedness * 0.5)
		end
		table.insert(points, to)
	
		return points
	end
	
	local function draw(folder, points, thickness, color)
		for index = 1, #points - 1 do
			segment(folder, points[index], points[index + 1], thickness, color)
		end
	end
	
	local function flash(strength)
		local effect = Instance.new('ColorCorrectionEffect')
		effect.Name = 'AtlanticFlash'
		effect.Brightness = strength * 0.04
		effect.Parent = lighting
	
		tweenService:Create(effect, TweenInfo.new(0.45), {Brightness = 0}):Play()
		debris:AddItem(effect, 0.6)
	end
	
	local function sparks(position)
		local section = sections.Sparks
		local count = section.value('Count')
		if not section.on() or count <= 0 then return end
	
		local part = Instance.new('Part')
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.Transparency = 1
		part.Size = Vector3.one
		part.Position = position
		part.Parent = workspace.CurrentCamera
	
		local emitter = Instance.new('ParticleEmitter')
		emitter.Texture = texture
		emitter.Color = ColorSequence.new(section.color('Color'))
		emitter.LightEmission = 1
		emitter.Rate = 0
		emitter.Speed = NumberRange.new(section.value('Speed') * 0.5, section.value('Speed'))
		emitter.Lifetime = NumberRange.new(section.value('Distance') / section.value('Speed') * 0.5, section.value('Distance') / section.value('Speed'))
		emitter.Size = NumberSequence.new(section.value('Thickness') * 0.15)
		emitter.Transparency = NumberSequence.new({NumberSequenceKeypoint.new(0, 0), NumberSequenceKeypoint.new(1, 1)})
		emitter.Acceleration = Vector3.new(0, -35, 0)
		emitter.SpreadAngle = Vector2.new(180, 180)
		emitter.Parent = part
		emitter:Emit(count)
	
		debris:AddItem(part, 3)
	end
	
	local function explosion(position)
		local section = sections.Explosion
		if not section.on() then return end
	
		local color = section.color('Color')
		local final = section.value('Size') * 20
		local ball = Instance.new('Part')
		ball.Shape = Enum.PartType.Ball
		ball.Anchored = true
		ball.CanCollide = false
		ball.CanQuery = false
		ball.CastShadow = false
		ball.Material = Enum.Material.Neon
		ball.Color = color
		ball.Transparency = 0.3
		ball.Size = Vector3.one
		ball.Position = position
		ball.Parent = workspace.CurrentCamera
	
		tweenService:Create(ball, TweenInfo.new(0.4, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
			Size = Vector3.one * final,
			Transparency = 1
		}):Play()
		debris:AddItem(ball, 0.5)
	
		local folder = Instance.new('Folder')
		folder.Parent = workspace.CurrentCamera
		for _ = 1, section.value('Bolts') do
			local direction = Vector3.new(math.random() - 0.5, math.random() * 0.8, math.random() - 0.5).Unit
			draw(folder, path(position, position + direction * final * (0.6 + math.random() * 0.8), 4, 2), 0.15, color)
		end
		debris:AddItem(folder, 0.3)
	end
	
	local function thunder(distance)
		local section = sections.Thunder
		if not section.on() then return end
	
		local asset = soundAsset(section.value('Sound'))
		if not asset then return end
	
		task.delay(section.Controls.Delay.Enabled and distance / 340 or 0, function()
			local sound = Instance.new('Sound')
			sound.SoundId = asset
			sound.Volume = section.value('Volume') * math.max(0.2, 1 - distance / 600)
			sound.PlaybackSpeed = 0.85 + math.random() * 0.25
			sound.Parent = soundService
			sound:Play()
			debris:AddItem(sound, 15)
		end)
	end
	
	local function strike(params)
		local section = sections.Lightning
		local camera = workspace.CurrentCamera
		local angle = math.random() * math.pi * 2
		local distance = 10 + math.random() * (section.value('Distance') - 10)
		local origin = camera.CFrame.Position
		local top, bottom = ground(camera, origin.X + math.cos(angle) * distance, origin.Z + math.sin(angle) * distance, params)
	
		local color = section.color('Color')
		local thickness = section.value('Thickness') * 0.15
		local folder = Instance.new('Folder')
		folder.Name = 'AtlanticLightning'
		folder.Parent = camera
	
		local points = path(top, bottom, 14, section.value('Jaggedness') * 2)
		draw(folder, points, thickness, color)
		for _ = 1, section.value('Branches') do
			local start = points[math.random(2, #points - 2)]
			local direction = Vector3.new(math.random() - 0.5, -math.random() * 0.6 - 0.1, math.random() - 0.5).Unit
			draw(folder, path(start, start + direction * (8 + math.random() * 22), 5, section.value('Jaggedness')), thickness * 0.5, color)
		end
	
		for _, part in folder:GetChildren() do
			tweenService:Create(part, TweenInfo.new(0.4), {Transparency = 1}):Play()
		end
		debris:AddItem(folder, 0.6)
	
		flash(section.value('Flash'))
		sparks(bottom)
		explosion(bottom)
		thunder(distance)
	end
	
	function rivals.weather()
		local camera = workspace.CurrentCamera
		local emitterPart = Instance.new('Part')
		emitterPart.Name = 'AtlanticWeather'
		emitterPart.Anchored = true
		emitterPart.CanCollide = false
		emitterPart.CanQuery = false
		emitterPart.CanTouch = false
		emitterPart.Transparency = 1
		emitterPart.Size = Vector3.new(70, 1, 70)
		emitterPart.Parent = camera
	
		local emitter = Instance.new('ParticleEmitter')
		emitter.Texture = texture
		emitter.EmissionDirection = Enum.NormalId.Bottom
		emitter.Shape = Enum.ParticleEmitterShape.Box
		emitter.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
		emitter.Rotation = NumberRange.new(0, 360)
		emitter.Parent = emitterPart
	
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		local nextStrike = 0
		local ambience
		local ambienceText
	
		local connection = runService.RenderStepped:Connect(function()
			camera = workspace.CurrentCamera
			if emitterPart.Parent ~= camera then
				emitterPart.Parent = camera
			end
	
			local base = presets[Preset.Value]
			local speed = base.Speed * Speed.Value
			local wind = math.rad(WindAngle.Value)
			emitterPart.Position = camera.CFrame.Position + Vector3.new(0, Height.Value, 0)
	
			emitter.Orientation = base.Orientation
			emitter.Rate = base.Rate * Rate.Value * Intensity.Value
			emitter.Speed = NumberRange.new(speed * 0.8, speed)
			emitter.Lifetime = NumberRange.new(Height.Value / speed * 1.1, Height.Value / speed * 1.4)
			emitter.Size = NumberSequence.new(base.Size * Size.Value)
			emitter.Transparency = NumberSequence.new(base.Transparency)
			emitter.LightEmission = Glow.Value
			emitter.Color = ColorSequence.new(Color3.fromHSV(Color.Hue, Color.Sat, Color.Value))
			emitter.SpreadAngle = Vector2.new(Spread.Value * 8, Spread.Value * 8)
			emitter.Acceleration = Vector3.new(math.cos(wind), 0, math.sin(wind)) * WindStrength.Value * (Preset.Value == 'Blizzard' and 2.5 or 1)
	
			params.FilterDescendantsInstances = {camera, lplr.Character}
			if sections.Lightning.on() and os.clock() > nextStrike then
				nextStrike = os.clock() + sections.Lightning.value('Interval') * (0.5 + math.random())
				task.spawn(strike, params)
			end
	
			-- the ambient sound follows its option and its text
			local wantedText = sections.Ambience.on() and sections.Ambience.value('Sound') or nil
			if wantedText ~= ambienceText then
				ambienceText = wantedText
				if ambience then
					ambience:Destroy()
					ambience = nil
				end
			end
			if wantedText and not ambience then
				local asset = soundAsset(wantedText)
				if asset then
					ambience = Instance.new('Sound')
					ambience.Name = 'AtlanticAmbience'
					ambience.SoundId = asset
					ambience.Looped = true
					ambience.Parent = soundService
					ambience:Play()
				end
			end
			if ambience then
				ambience.Volume = sections.Ambience.value('Volume')
			end
		end)
	
		return function()
			connection:Disconnect()
			emitterPart:Destroy()
			if ambience then
				ambience:Destroy()
			end
		end
	end
	
end)

run(function()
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
	
end)

run(function()
	-- Identity spoofing: the presented platform, then what the game and the other players see of you (and what you see of them).
	local players = cloneref(game:GetService('Players'))
	
	local LocalSpoofer
	local OtherSpoofer
	local DeviceSpoof
	local PlatformList
	local localFields = {}
	local otherFields = {}
	local engineStop
	
	-- fields --
	
	local function read(fields, name)
		local section = fields and fields[name]
		if not (section and section.on()) then return end
	
		local control = section.Controls.Value
		if control then
			return control.Value
		end
	
		return true
	end
	
	local function number(fields, name)
		local value = read(fields, name)
		return value and tonumber(value) or nil
	end
	
	local function text(fields, name)
		local value = read(fields, name)
		return type(value) == 'string' and value ~= '' and value or nil
	end
	
	local function addText(module, fields, name, label, default)
		fields[name] = rivals.section(module, label, {{'Value', 'TextBox', {Default = default}}})
	end
	
	local function addChoice(module, fields, name, label, list)
		fields[name] = rivals.section(module, label, {{'Value', 'Dropdown', {List = list}}})
	end
	
	local function addFlag(module, fields, name, label)
		fields[name] = rivals.section(module, label, {})
	end
	
	local function buildFields(module, fields, own)
		addText(module, fields, 'Name', 'Name', own and 'Atlantic' or '')
		addText(module, fields, 'DisplayName', 'Display name', own and 'Atlantic' or '')
		addText(module, fields, 'Avatar', 'Avatar (user id)', '20349956')
		if own then
			addChoice(module, fields, 'Ping', 'Ping', {'Low', 'Medium', 'High'})
			addText(module, fields, 'Keys', 'Keys', '999')
			addText(module, fields, 'EventCurrency', 'Event currency', '9999')
		end
		addText(module, fields, 'Winstreak', 'Win streak', '999')
		addText(module, fields, 'Level', 'Level', '999')
		addText(module, fields, 'CasualWins', 'Casual wins', '99999')
		addText(module, fields, 'RankedWins', 'Ranked wins', '9999')
		addText(module, fields, 'CasualWinPercent', 'Casual win rate (%)', '100')
		addText(module, fields, 'RankedWinPercent', 'Ranked win rate (%)', '100')
		addText(module, fields, 'RankedElo', 'Ranked ELO', '3600')
		addText(module, fields, 'LeaderboardRank', 'Leaderboard rank', own and '1' or '200')
		addText(module, fields, 'FavoriteMap', 'Favorite map', 'Arena')
		addText(module, fields, 'NametagStatus', 'Nametag status', 'Prime')
		addFlag(module, fields, 'Influencer', 'Influencer')
		addFlag(module, fields, 'RobloxEmployee', 'Roblox employee')
		addFlag(module, fields, 'StaffRank', 'Staff rank')
	end
	
	local function scopeOf(player)
		if player == lplr then
			return LocalSpoofer.Enabled and localFields or nil
		end
	
		return OtherSpoofer.Enabled and otherFields or nil
	end
	
	local function playerOf(key)
		for _, player in players:GetPlayers() do
			if player == key or tostring(player.UserId) == tostring(key) or player.Name == key then
				return player
			end
		end
	end
	
	-- the engine --
	
	local function startEngine()
		local cleanups = {}
		local saved = setmetatable({}, {__mode = 'k'})
		local touched = {}
		local connections = {}
		local hooks = {}
		local lastSignature
		local avatars = {}
		local alive = true
	
		local function clean(callback)
			table.insert(cleanups, callback)
		end
	
		-- attributes and values of the players: set again whenever the game writes them
		local function hold(instance, kind, name, value)
			local store = saved[instance]
			if not store then
				store = {}
				saved[instance] = store
			end
	
			local key = kind .. name
			local entry = store[key]
			local function get()
				if kind == 'attribute' then
					return instance:GetAttribute(name)
				end
	
				return instance.Value
			end
			local function set(newValue)
				if kind == 'attribute' then
					instance:SetAttribute(name, newValue)
				else
					instance.Value = newValue
				end
			end
	
			if value == nil then
				if entry then
					store[key] = nil
					pcall(set, entry.Original)
				end
				return
			end
	
			if not entry then
				entry = {Original = get(), Set = set}
				store[key] = entry
			end
			if get() ~= value then
				pcall(set, value)
			end
		end
	
		local function applyPlayers()
			for _, player in players:GetPlayers() do
				local fields = scopeOf(player)
				local flag = function(name)
					return fields and fields[name] and fields[name].on() and true or nil
				end
	
				hold(player, 'attribute', 'StatisticDuelsWinStreak', number(fields, 'Winstreak'))
				hold(player, 'attribute', 'Level', number(fields, 'Level'))
				hold(player, 'attribute', 'DisplayELO', number(fields, 'RankedElo'))
				hold(player, 'attribute', 'PlayerStatus', text(fields, 'NametagStatus'))
				hold(player, 'attribute', 'IsInfluencer', flag('Influencer'))
				hold(player, 'attribute', 'IsRobloxEmployee', flag('RobloxEmployee'))
				hold(player, 'attribute', 'GroupRank', flag('StaffRank') and 255 or nil)
	
				local leaderstats = player:FindFirstChild('CustomLeaderstats')
				local elo = leaderstats and leaderstats:FindFirstChild('Current ELO')
				if elo then
					hold(elo, 'value', '', number(fields, 'RankedElo'))
				end
			end
		end
	
		-- names and pictures on the screens of the game --
		local function replace(content, from, to)
			if from == '' or from == to or not content:find(from, 1, true) then
				return content
			end
	
			return (content:gsub(from:gsub('%p', '%%%0'), (to:gsub('%%', '%%%%'))))
		end
	
		local function spoofText(content)
			for _, player in players:GetPlayers() do
				local fields = scopeOf(player)
				local display, name = text(fields, 'DisplayName'), text(fields, 'Name')
				if display then
					content = replace(content, player.DisplayName, display)
				end
				if name then
					content = replace(content, player.Name, name)
				end
			end
	
			return content
		end
	
		local function spoofImage(image)
			for _, player in players:GetPlayers() do
				local avatar = number(scopeOf(player), 'Avatar')
				if avatar then
					image = replace(image, tostring(player.UserId), tostring(math.floor(avatar)))
				end
			end
	
			return image
		end
	
		local function propertyOf(object)
			if object:IsA('TextLabel') or object:IsA('TextButton') then
				return 'Text', spoofText
			elseif object:IsA('ImageLabel') or object:IsA('ImageButton') then
				return 'Image', spoofImage
			end
		end
	
		-- what was written is remembered, to give it back
		local function fix(object)
			local property, spoof = propertyOf(object)
			if not property then return end
	
			local current = object[property]
			local changed = spoof(current)
			if changed ~= current then
				touched[object] = {Property = property, Original = current, Applied = changed}
				object[property] = changed
			end
		end
	
		local function watch(object)
			local property = propertyOf(object)
			if not property then return end
	
			fix(object)
			table.insert(connections, object:GetPropertyChangedSignal(property):Connect(function()
				fix(object)
			end))
		end
	
		local function watchTree(root)
			watch(root)
			for _, object in root:GetDescendants() do
				watch(object)
			end
			table.insert(connections, root.DescendantAdded:Connect(watch))
		end
	
		local function rescan()
			for object, entry in touched do
				if object.Parent and object[entry.Property] == entry.Applied then
					object[entry.Property] = entry.Original
				end
			end
	
			table.clear(touched)
			if not alive then return end
	
			for _, object in (lplr:FindFirstChildOfClass('PlayerGui') or lplr):GetDescendants() do
				fix(object)
			end
			for _, player in players:GetPlayers() do
				if player.Character then
					for _, object in player.Character:GetDescendants() do
						fix(object)
					end
				end
			end
		end
	
		local function signature()
			local parts = {}
			for _, player in players:GetPlayers() do
				local fields = scopeOf(player)
				table.insert(parts, table.concat({
					player.Name,
					tostring(text(fields, 'Name')),
					tostring(text(fields, 'DisplayName')),
					tostring(number(fields, 'Avatar'))
				}, '|'))
			end
	
			return table.concat(parts, ';')
		end
	
		task.spawn(function()
			local gui = lplr:WaitForChild('PlayerGui', 20)
			if gui and alive then
				watchTree(gui)
			end
		end)
		for _, player in players:GetPlayers() do
			if player.Character then
				watchTree(player.Character)
			end
		end
		table.insert(connections, players.PlayerAdded:Connect(function(player)
			table.insert(connections, player.CharacterAdded:Connect(watchTree))
		end))
		for _, player in players:GetPlayers() do
			table.insert(connections, player.CharacterAdded:Connect(watchTree))
		end
	
		-- the look of the characters, only on this screen --
		local function applyAvatars()
			for _, player in players:GetPlayers() do
				local wanted = number(scopeOf(player), 'Avatar')
				local record = avatars[player] or {}
				avatars[player] = record
	
				local character = player.Character
				if character and (record.Wanted ~= wanted or (wanted and record.Character ~= character)) and not record.Busy then
					record.Wanted, record.Character, record.Busy = wanted, character, true
					task.spawn(function()
						pcall(function()
							local description = players:GetHumanoidDescriptionFromUserId(wanted and math.floor(wanted) or player.UserId)
							local humanoid = character:FindFirstChildOfClass('Humanoid')
							if humanoid and humanoid:IsDescendantOf(workspace) then
								humanoid:ApplyDescriptionReset(description)
							end
						end)
						record.Busy = false
					end)
				end
			end
		end
	
		-- data of the account: keys, event currency and the ELO of the season --
		local dataHook
		local dataSignature = {}
	
		local function seasons(inner)
			local library = rivals.module('SeasonLibrary')
			local original = inner.Seasons
			local season = library and rawget(library, 'CurrentSeason')
			local elo = number(localFields, 'RankedElo')
			if type(original) ~= 'table' or not season or not LocalSpoofer.Enabled or not elo then
				return original
			end
	
			local seasonName, eloName = rawget(season, 'Name'), rawget(library, 'UNIVERSAL_ELO_NAME')
			local copy = table.clone(original)
			local current = table.clone(copy[seasonName] or {})
			local performances = table.clone(current.RankedPerformances or {})
			local performance = table.clone(performances[eloName] or {})
			performance.CurrentELO = elo
			performances[eloName] = performance
			current.RankedPerformances = performances
			copy[seasonName] = current
	
			return copy
		end
	
		local function spoofedData(inner, key)
			if not LocalSpoofer.Enabled then return end
	
			if key == 'WeaponKeys' then
				return number(localFields, 'Keys')
			elseif key == 'EventCurrency' then
				return number(localFields, 'EventCurrency')
			elseif key == 'Seasons' then
				return seasons(inner)
			end
		end
	
		local function fireChanged(current, key)
			local events = rawget(current, '_value_changed_events')
			local event = events and events[key]
			local metatable = event and getmetatable(event)
			local prototype = metatable and rawget(metatable, '__index')
			local fire = type(prototype) == 'table' and rawget(prototype, 'Fire')
			if fire then
				coroutine.wrap(fire)(event)
			end
		end
	
		local function ensureData()
			local controller = rivals.module('PlayerDataController')
			local success, current = pcall(function()
				return controller and controller.CurrentData
			end)
			if not (success and current) then return end
	
			local data = rawget(current, 'Data')
			if type(data) == 'table' and not (dataHook and data == dataHook.Proxy) then
				local inner = data
				local proxy = setmetatable({}, {
					__index = function(_, key)
						local value = spoofedData(inner, key)
						if value ~= nil then
							return value
						end
	
						return inner[key]
					end,
					__newindex = function(_, key, value)
						inner[key] = value
					end
				})
	
				rawset(current, 'Data', proxy)
				dataHook = {Current = current, Proxy = proxy, Inner = inner}
			end
	
			if dataHook then
				for _, key in {'WeaponKeys', 'EventCurrency', 'Seasons'} do
					local value = spoofedData(dataHook.Inner, key)
					local now = value ~= nil and (type(value) == 'table' and 'table' .. tostring(number(localFields, 'RankedElo')) or tostring(value)) or false
					if dataSignature[key] ~= now then
						dataSignature[key] = now
						fireChanged(dataHook.Current, key)
					end
				end
			end
		end
		clean(function()
			if dataHook and rawget(dataHook.Current, 'Data') == dataHook.Proxy then
				rawset(dataHook.Current, 'Data', dataHook.Inner)
				for _, key in {'WeaponKeys', 'EventCurrency', 'Seasons'} do
					fireChanged(dataHook.Current, key)
				end
			end
			dataHook = nil
		end)
	
		-- the profile of a player is asked from the server, the answer is changed on the way --
		task.spawn(function()
			local scripts = rivals.scripts()
			local object = scripts and scripts:FindFirstChild('ViewProfile', true)
			local class = object and object:IsA('ModuleScript') and rivals.require(object)
			local holder = class and getmetatable(class)
			holder = holder and rawget(holder, '__index') or class
			local fetch = type(holder) == 'table' and rawget(holder, 'Fetch')
			if not fetch then return end
	
			for index, upvalue in debug.getupvalues(fetch) do
				if typeof(upvalue) == 'Instance' and upvalue:IsA('ReplicatedStorage') then
					local dummy = setmetatable({}, {
						__index = function()
							return {
								Misc = {
									RequestProfile = {
										InvokeServer = function(_, player)
											local remote = replicatedStorage.Remotes.Misc.RequestProfile
											local success, data = pcall(remote.InvokeServer, remote, player)
											if not (success and type(data) == 'table') then
												return success and data or nil
											end
	
											local fields = scopeOf(player)
											if not fields then return data end
	
											if table.isfrozen(data) then
												data = table.clone(data)
											end
											local percent = function(name)
												local value = number(fields, name)
												return value and value / 100
											end
											data.Level = number(fields, 'Level') or data.Level
											data.CasualWins = number(fields, 'CasualWins') or data.CasualWins
											data.RankedWins = number(fields, 'RankedWins') or data.RankedWins
											data.CasualWinPercent = percent('CasualWinPercent') or data.CasualWinPercent
											data.RankedWinPercent = percent('RankedWinPercent') or data.RankedWinPercent
											data.RankedCurrentELO = number(fields, 'RankedElo') or data.RankedCurrentELO
											data.FavoriteMap = text(fields, 'FavoriteMap') or data.FavoriteMap
	
											return data
										end
									}
								}
							}
						end
					})
	
					debug.setupvalue(fetch, index, dummy)
					clean(function()
						debug.setupvalue(fetch, index, upvalue)
					end)
					return
				end
			end
		end)
	
		-- the ping of the connection --
		task.spawn(function()
			local utility = rivals.module('Utility')
			local metatable = utility and getmetatable(utility)
			local prototype = metatable and rawget(metatable, '__index')
			local method = type(prototype) == 'table' and rawget(prototype, 'GetLocalConnectionPing')
			if not method then return end
	
			local ranges = {Low = {150, 160}, Medium = {60, 75}, High = {17, 25}}
			for index, upvalue in debug.getupvalues(method) do
				if typeof(upvalue) == 'Instance' and upvalue:IsA('Players') then
					debug.setupvalue(method, index, {
						LocalPlayer = {
							GetNetworkPing = function()
								local range = LocalSpoofer.Enabled and ranges[read(localFields, 'Ping') or '']
								if range then
									return math.random(range[1], range[2]) / 1000
								end
	
								return lplr:GetNetworkPing()
							end
						}
					})
					clean(function()
						debug.setupvalue(method, index, upvalue)
					end)
					return
				end
			end
		end)
	
		-- the rank on the highest ELO leaderboard --
		task.spawn(function()
			local controller = rivals.module('LeaderboardController')
			local library = rivals.module('SeasonLibrary')
			local ranking = library and rawget(library, 'GetHighestELOLeaderboardRanking')
			local metatable = controller and getmetatable(controller)
			local prototype = metatable and rawget(metatable, '__index')
			local original = type(prototype) == 'table' and rawget(prototype, 'GetRankingByUserID')
			if not (ranking and original) then return end
	
			local fake = 'GetRankingByUserID\0atlantic'
			for index, constant in debug.getconstants(ranking) do
				if constant == 'GetRankingByUserID' then
					debug.setconstant(ranking, index, fake)
					local restoreFake = rivals.patch(controller, fake, function(self, board, key, ...)
						if board == 'Highest ELO' and key ~= nil then
							local target = playerOf(key)
							local rank = target and number(scopeOf(target), 'LeaderboardRank')
							if rank then
								return rank
							end
						end
	
						return original(self, board, key, ...)
					end)
					clean(function()
						debug.setconstant(ranking, index, constant)
						restoreFake()
					end)
					break
				end
			end
	
			-- the own entry of the board follows the options too
			local serials = rawget(controller, 'LeaderboardSerials')
			if type(serials) == 'table' then
				local proxy = setmetatable({}, {
					__index = function(_, board)
						local entries = rawget(serials, board)
						local rank, elo = number(localFields, 'LeaderboardRank'), number(localFields, 'RankedElo')
						if board ~= 'Highest ELO' or type(entries) ~= 'table' or not LocalSpoofer.Enabled or not rank then
							return entries
						end
	
						local list, key = table.clone(entries.Players or {}), tostring(lplr.UserId)
						for index = #list, 1, -1 do
							if type(list[index]) == 'table' and rawget(list[index], 'key') == key then
								table.remove(list, index)
							end
						end
						table.insert(list, math.clamp(rank, 1, #list + 1), {key = key, value = elo or 0})
	
						local copy = table.clone(entries)
						copy.Players = list
						return copy
					end,
					__newindex = function(_, board, value)
						rawset(serials, board, value)
					end
				})
				local restoreSerials = rivals.patch(controller, 'LeaderboardSerials', proxy)
				clean(restoreSerials)
			end
		end)
	
		-- the loop that keeps everything in place
		local nextLoop = 0
		table.insert(connections, runService.Heartbeat:Connect(function()
			if os.clock() < nextLoop then return end
			nextLoop = os.clock() + 0.25
	
			applyPlayers()
			ensureData()
			applyAvatars()
	
			local current = signature()
			if current ~= lastSignature then
				lastSignature = current
				rescan()
			end
		end))
	
		return function()
			alive = false
			for _, connection in connections do
				connection:Disconnect()
			end
			for _, callback in cleanups do
				pcall(callback)
			end
			for instance, store in saved do
				for _, entry in store do
					pcall(entry.Set, entry.Original)
				end
			end
	
			-- the texts of the screens come back
			lastSignature = nil
			pcall(rescan)
			for player in avatars do
				avatars[player] = {Wanted = false}
				task.spawn(function()
					pcall(function()
						local humanoid = player.Character and player.Character:FindFirstChildOfClass('Humanoid')
						if humanoid then
							humanoid:ApplyDescriptionReset(players:GetHumanoidDescriptionFromUserId(player.UserId))
						end
					end)
				end)
			end
		end
	end
	
	local function refresh()
		local wanted = LocalSpoofer.Enabled or OtherSpoofer.Enabled
		if wanted and not engineStop then
			engineStop = startEngine()
		elseif not wanted and engineStop then
			local stop = engineStop
			engineStop = nil
			stop()
		end
	end
	
	LocalSpoofer = vape.Categories.Misc:CreateModule({
		Name = 'LocalSpoofer',
		Function = refresh,
		Tooltip = 'Changes how the game and the other players see you (name, level, ELO, rank, ping, keys...)'
	})
	buildFields(LocalSpoofer, localFields, true)
	
	OtherSpoofer = vape.Categories.Misc:CreateModule({
		Name = 'PlayerSpoofer',
		Function = refresh,
		Tooltip = 'Changes how every other player appears to you (name, level, ELO, rank...)'
	})
	buildFields(OtherSpoofer, otherFields, false)
	
	vape:Clean(function()
		if engineStop then
			local stop = engineStop
			engineStop = nil
			stop()
		end
	end)
	
	-- presented platform --
	
	local platforms = {Desktop = 'MouseKeyboard', Mobile = 'Touch', Console = 'Gamepad', VR = 'VR'}
	local replicateRestore
	
	local function replicateControls(enable)
		local fighter = rivals.module('FighterController')
		local controls = rivals.module('ControlsController')
		local metatable = fighter and getmetatable(fighter)
		local prototype = metatable and rawget(metatable, '__index')
		local replicate = type(prototype) == 'table' and rawget(prototype, '_ReplicateControls')
		if not (replicate and controls) then return end
	
		if enable and not replicateRestore then
			for index, upvalue in debug.getupvalues(replicate) do
				if upvalue == controls then
					debug.setupvalue(replicate, index, setmetatable({}, {
						__index = function(_, key)
							if key == 'CurrentControls' then
								return platforms[PlatformList.Value]
							end
	
							return controls[key]
						end
					}))
					replicateRestore = function()
						debug.setupvalue(replicate, index, controls)
					end
					break
				end
			end
		elseif not enable and replicateRestore then
			replicateRestore()
			replicateRestore = nil
		end
	
		-- the server hears about it right away
		pcall(replicate, fighter)
	end
	
	DeviceSpoof = vape.Categories.Misc:CreateModule({
		Name = 'DeviceSpoof',
		Function = function(callback)
			task.spawn(replicateControls, callback)
		end,
		Tooltip = 'The platform the game thinks you play on'
	})
	PlatformList = DeviceSpoof:CreateDropdown({
		Name = 'Presented platform',
		List = {'Desktop', 'Mobile', 'Console', 'VR'},
		Function = function()
			if DeviceSpoof.Enabled then
				task.spawn(replicateControls, true)
			end
		end
	})
	
end)