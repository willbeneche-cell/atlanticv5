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
