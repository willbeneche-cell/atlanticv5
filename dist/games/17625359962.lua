-- Rivals: only Combat, Blatant, Render and Misc (skin changer, ported from the ascida.py example).
local vape = shared.vape
local cloneref = cloneref or function(obj)
	return obj
end
local lplr = cloneref(game:GetService('Players')).LocalPlayer

if vape.ThreadFix then
	setthreadidentity(8)
end

-- menu --

local blatantKept = {
	Spider = true,
	SpinBot = true,
	HitBoxes = true,
	MouseTP = true,
	Speed = true,
	Fly = true,
	HighJump = true
}
local removed = {
	Combat = {AutoClicker = true, Reach = true},
	Render = {Search = true, Waypoints = true, Health = true, Fullbright = true}
}

local unwanted = {}
for name, module in vape.Modules do
	local keep = module.Category == 'Blatant' and blatantKept[name]
	if module.Category == 'Combat' or module.Category == 'Render' then
		keep = not removed[module.Category][name]
	end

	if not keep then
		table.insert(unwanted, name)
	end
end

for _, name in unwanted do
	vape:Remove(name)
end

for _, name in {'Utility', 'World', 'Inventory'} do
	vape:Remove(name)
end

for _, name in {'Combat', 'Blatant', 'Render'} do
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

-- skin changer --

-- names used by the game, "Default" means no change
local skinLists = {
	["Assault Rifle"] = {"Default", "AK-47", "AUG", "Tommy Gun", "Boneclaw Rifle", "Gingerbread AUG", "AKEY-47", "100K Visits", "10 Billion Visits", "Phoenix Rifle"},
	["Bow"] = {"Default", "Compound Bow", "Raven Bow", "Dream Bow", "Bat Bow", "Frostbite Bow", "Beloved Bow", "Balloon Bow", "Glorious Bow", "Key Bow", "Arch Bow"},
	["Burst Rifle"] = {"Default", "Electro Burst", "Aqua Burst", "FAMAS", "Spectral Burst", "Pine Burst"},
	["Crossbow"] = {"Default", "Pixel Crossbow", "Harpoon Crossbow", "Violin Crossbow", "Crossbone", "Frostbite Crossbow", "Arch Crossbow", "Glorious Crossbow"},
	["Distortion"] = {"Default", "Plasma Distortion", "Magma Distortion", "Cyber Distortion", "Expirement D15", "Sleighstortion"},
	["Energy Rifle"] = {"Default", "Hacker Rifle", "Hydro Rifle", "Void Rifle", "Soul Rifle", "New Years Energy Rifle"},
	["Flamethrower"] = {"Default", "Pixel Flamethrower", "Lamethrower", "Glitterthrower", "Jack O' Thrower", "Snowblower", "Keythrower", "Rainbowthrower"},
	["Grenade Launcher"] = {"Default", "Swashbuckler", "Uranium Launcher", "Gearnade Launcher", "Skull Grenade Launcher", "Snowball Launcher"},
	["Gunblade"] = {"Default", "Hyper Gunblade", "Crude Gunblade", "Gunsaw", "Boneblade", "Elf's Gunblade"},
	["Minigun"] = {"Default", "Lasergun 3000", "Pixel Minigun", "Fighter Jet", "Pumpkin Minigun", "Wrapped Minigun"},
	["Paintball Gun"] = {"Default", "Slime Gun", "Boba Gun", "Ketchup Gun", "Brain Gun", "Snowball Gun"},
	["RPG"] = {"Default", "Nuke Launcher", "Spaceship Launcher", "Squid Launcher", "Pumpkin Launcher", "Firework Launcher"},
	["Shotgun"] = {"Default", "Balloon Shotgun", "Hyper Shotgun", "Cactus Shotgun", "Broomstick", "Wrapped Shotgun"},
	["Sniper"] = {"Default", "Pixel Sniper", "Hyper Sniper", "Event Horizon", "Eyething Sniper", "Gingerbread Sniper", "Keyper", "Glorious Sniper"},
	["Daggers"] = {"Default", "Aces", "Paper Planes", "Shurikens", "Bat Daggers", "Cookies", "Crystal Daggers", "Keynais"},
	["Energy Pistols"] = {"Default", "Void Pistols", "Hydro Pistols", "Soul Pistols", "New Years Energy Pistols"},
	["Exogun"] = {"Default", "Singularity", "Raygun", "Repulsor", "Exogourd", "Midnight Festive Exogun"},
	["Flare Gun"] = {"Default", "Firework Gun", "Dynamite Gun", "Banana Flare", "Vexed Flare Gun", "Wrapped Flare Gun"},
	["Handgun"] = {"Default", "Blaster", "Hand Gun", "Gumball Handgun", "Pumpkin Handgun", "Gingerbread Handgun"},
	["Revolver"] = {"Default", "Desert Eagle", "Sheriff", "Peppergun", "Boneclaw Revolver", "Peppermint Sheriff"},
	["Shorty"] = {"Default", "Not So Shorty", "Lovely Shorty", "Balloon Shorty", "Demon Shorty", "Wrapped Shorty"},
	["Slingshot"] = {"Default", "Stick", "Goal Post", "Harp", "Boneshot", "Reindeer Slingshot", "Lucky Horseshoe"},
	["Spray"] = {"Default", "Lovely Spray", "Nail Gun", "Bottle Spray", "Boneclaw Spray", "Pine Spray", "Key Spray"},
	["Uzi"] = {"Default", "Water Uzi", "Electro Uzi", "Money Gun", "Demon Uzi", "Pine Uzi"},
	["Warper"] = {"Default", "Glitter Warper", "Arcane Warper", "Hotel Bell", "Experiment W4", "Frost Warper"},
	["Battle Axe"] = {"Default", "The Shred", "Ban Axe", "Cerulean Axe", "Mimic Axe", "Nordic Axe"},
	["Chainsaw"] = {"Default", "Blobsaw", "Handsaws", "Mega Drill", "Buzzsaw", "Festive Buzzsaw"},
	["Fists"] = {"Default", "Boxing Gloves", "Brass Knuckles", "Fists Of Hurt", "Pumpkin Claws", "Festive Fists"},
	["Katana"] = {"Default", "Saber", "Lightning Bolt", "Stellar Katana", "Evil Trident", "New Years Katana", "Keytana", "Arch Katana", "Crystal Katana", "Pixel Katana", "Glorious Katana"},
	["Knife"] = {"Default", "Chancla", "Karambit", "Balisong", "Machete", "Candy Cane", "Keylisong", "Keyrambit", "Caladbolg"},
	["Riot Shield"] = {"Default", "Door", "Energy Shield", "Masterpiece", "Tombstone Shield", "Sled"},
	["Scythe"] = {"Default", "Scythe of Death", "Anchor", "Sakura Scythe", "Bat Scythe", "Cryo Scythe", "Crystal Scythe", "Keythe", "Bug Net", "Arch Scythe"},
	["Trowel"] = {"Default", "Plastic Shovel", "Garden Shovel", "Paintbrush", "Pumpkin Carver", "Snow Shovel"},
	["Flashbang"] = {"Default", "Disco Ball", "Camera", "Lightbulb", "Skullbang", "Shining Star"},
	["Freeze Ray"] = {"Default", "Temporal Ray", "Bubble Ray", "Gum Ray", "Spider Ray", "Wrapped Freeze Ray"},
	["Grenade"] = {"Default", "Whoopee Cushion", "Water Balloon", "Dynamite", "Soul Grenade", "Jingle Grenade"},
	["Jump Pad"] = {"Default", "Trampoline", "Bounce House", "Shady Chicken Sandwich", "Spider Web", "Jolly Man"},
	["Medkit"] = {"Default", "Sandwich", "Laptop", "Medkitty", "Bucket of Candy", "Milk & Cookies", "Box of Chocolates", "Briefcase"},
	["Molotov"] = {"Default", "Coffee", "Torch", "Lava Lamp", "Vexed Candle", "Hot Coals", "Arch Molotov"},
	["Satchel"] = {"Default", "Advanced Satchel", "Notebook Satchel", "Bag O' Money", "Potion Satchel", "Suspicious Gift"},
	["Smoke Grenade"] = {"Default", "Emoji Cloud", "Balance", "Hourglass", "Eyeball", "Snowglobe"},
	["Subspace Tripmine"] = {"Default", "Don't Press", "Spring", "DIY Tripmine", "Trick or Treat", "Dev In the Box", "Pot O Keys"},
	["War Horn"] = {"Default", "Trumpet", "Megaphone", "Air Horn", "Boneclaw Horn", "Mammoth Horn"},
	["Warpstone"] = {"Default", "Cyber Warpstone", "Teleport Disc", "Electropunk Warpstone", "Warpbone", "Warpstar"},
	["Permafrost"] = {"Default", "Snowman Permafrost", "Ice Permafrost", "Glorious Permafrost"}
}

local weaponList = {}
for name in skinLists do
	table.insert(weaponList, name)
end
table.sort(weaponList)

local effectFolders = {
	'Misc/MuzzleFlashes', 'Misc/SmokeClouds', 'Misc/BurningEffects',
	'Misc/MolotovExplosionEffects', 'Misc/FlamethrowerFlames',
	'Misc/FlamethrowerAirblasts', 'Misc/DeflectHitEffects',
	'Misc/DeflectActiveEffects', 'Misc/BlipEffects',
	'Misc/ChainsawParticles', 'Misc/WarHornEffects',
	'Projectiles', 'Throwables'
}

local SkinChanger
local Weapon
local Skin
local Skins
local undo = {}
local generation = 0

local function find(parent, path)
	for _, part in path:split('/') do
		parent = parent and parent:FindFirstChild(part)
	end

	return parent
end

local function rename(obj, name)
	local old = obj.Name
	obj.Name = name
	table.insert(undo, function()
		obj.Name = old
	end)
end

local function swapNames(a, b)
	local nameA, nameB = a.Name, b.Name
	rename(a, nameB)
	rename(b, nameA)
end

local function moveContents(a, b)
	local childrenA, childrenB = a:GetChildren(), b:GetChildren()
	local primaryA = a:IsA('Model') and a.PrimaryPart
	local primaryB = b:IsA('Model') and b.PrimaryPart

	for _, child in childrenA do
		child.Parent = b
	end
	for _, child in childrenB do
		child.Parent = a
	end

	if a:IsA('Model') and b:IsA('Model') then
		a.PrimaryPart = primaryB
		b.PrimaryPart = primaryA
	end
end

local function swapContents(a, b)
	if #a:GetChildren() == 0 or #b:GetChildren() == 0 then
		return false
	end

	moveContents(a, b)
	table.insert(undo, function()
		moveContents(a, b)
	end)

	return true
end

-- skins and weapons are all described by a table holding an Image
local function isDefinition(value)
	return type(value) == 'table' and rawget(value, 'Image') ~= nil
end

local function sameKind(a, b)
	return (rawget(a, 'Animations') ~= nil) == (rawget(b, 'Animations') ~= nil)
end

local function setEntries(tbl, first, firstValue, second, secondValue)
	local frozen = table.isfrozen(tbl)
	if frozen then
		setreadonly(tbl, false)
	end

	rawset(tbl, first, firstValue)
	rawset(tbl, second, secondValue)

	if frozen then
		setreadonly(tbl, true)
	end
end

local function describe(value)
	if type(value) ~= 'table' then
		return type(value)
	end

	return 'table(Image='..tostring(rawget(value, 'Image') ~= nil)..', Animations='..tostring(rawget(value, 'Animations') ~= nil)..')'
end

local function swapDefinitions(pairsList)
	local counts = {}
	local seen = {}

	for _, tbl in getgc(true) do
		if type(tbl) ~= 'table' then continue end

		for weapon, skin in pairsList do
			local a, b = rawget(tbl, weapon), rawget(tbl, skin)

			-- diagnostic: a few examples of where each name is found
			for _, name in {weapon, skin} do
				local value = rawget(tbl, name)
				if value ~= nil then
					seen[name] = (seen[name] or 0) + 1
					if seen[name] <= 3 then
						print('[Skin Changer] "'..name..'" found as '..describe(value))
					end
				end
			end

			if a ~= b and isDefinition(a) and isDefinition(b) and sameKind(a, b) then
				local success = pcall(setEntries, tbl, weapon, b, skin, a)
				if success then
					counts[weapon] = (counts[weapon] or 0) + 1
					table.insert(undo, function()
						setEntries(tbl, weapon, a, skin, b)
					end)
				end
			end
		end
	end

	for weapon, skin in pairsList do
		print('[Skin Changer] tables with "'..weapon..'": '..(seen[weapon] or 0)..', with "'..skin..'": '..(seen[skin] or 0)..', swapped: '..(counts[weapon] or 0))
	end

	return counts
end

local function swapModels(assets, weapon, skin)
	local viewModels = assets:FindFirstChild('ViewModels') or lplr.PlayerScripts:FindFirstChild('ViewModels')
	local weapons = viewModels and viewModels:FindFirstChild('Weapons')
	local weaponModel = weapons and weapons:FindFirstChild(weapon)
	if not weaponModel then
		print('[Skin Changer] no model for "'..weapon..'" (ViewModels: '..tostring(viewModels ~= nil)..', Weapons: '..tostring(weapons ~= nil)..')')
		return 0
	end

	local skinModel
	for _, folder in viewModels:GetChildren() do
		if folder ~= weapons and folder.Name ~= 'WIP' and folder.Name ~= 'Unobtainable' then
			skinModel = folder:FindFirstChild(skin)
			if skinModel then break end
		end
	end
	skinModel = skinModel or weapons:FindFirstChild(skin)
	if not skinModel or skinModel == weaponModel then
		print('[Skin Changer] no model named "'..skin..'" under '..viewModels:GetFullName())
		return 0
	end

	local codeRoot = find(lplr.PlayerScripts, 'Modules/ViewModels')
	local codeFolder = codeRoot and (codeRoot:FindFirstChild('Base'..weapon) or codeRoot:FindFirstChild(weapon))
	if codeFolder then
		local baseCode = codeFolder:FindFirstChild(weapon) or codeFolder:FindFirstChild('Default')
		local skinCode = codeFolder:FindFirstChild(skin)
		if baseCode and skinCode then
			swapNames(baseCode, skinCode)
		end
	end

	if not swapContents(weaponModel, skinModel) then
		print('[Skin Changer] one of the two models is empty: '..weaponModel:GetFullName()..' / '..skinModel:GetFullName())
		return 0
	end
	print('[Skin Changer] swapped contents of '..weaponModel:GetFullName()..' and '..skinModel:GetFullName())
	local moved = 1

	for _, path in effectFolders do
		local folder = find(assets, path)
		if not folder then continue end

		local weaponEffect = folder:FindFirstChild(weapon)
		local skinEffect = folder:FindFirstChild(skin)
		if weaponEffect and skinEffect then
			swapNames(weaponEffect, skinEffect)
			moved += 1
		elseif skinEffect then
			rename(skinEffect, weapon)
			moved += 1
		elseif weaponEffect and folder:FindFirstChild('Default') then
			rename(weaponEffect, skin)
			moved += 1
		end
	end

	return moved
end

local function restore()
	generation += 1

	for index = #undo, 1, -1 do
		pcall(undo[index])
	end
	table.clear(undo)
end

local function apply()
	restore()
	local current = generation
	local pairsList = {}

	for _, entry in Skins.ListEnabled do
		local weapon, skin = entry:match('^%s*(.-)%s*:%s*(.-)%s*$')
		if weapon and weapon ~= '' and skin ~= '' and weapon ~= skin then
			-- wraps saved by an older version are ignored
			if skinLists[weapon] then
				pairsList[weapon] = skin
			end
		else
			vape:CreateNotification('Skin Changer', 'Use "Weapon: Skin" (got "'..entry..'")', 8, 'alert')
		end
	end

	if not next(pairsList) then
		vape:CreateNotification('Skin Changer', 'Pick a skin, then press Apply', 8)
		return
	end

	local playerScripts = lplr:WaitForChild('PlayerScripts', 20)
	local assets = playerScripts and playerScripts:WaitForChild('Assets', 20)
	-- another apply or a disable may have happened while waiting
	if current ~= generation or not SkinChanger.Enabled then return end

	local counts = getgc and swapDefinitions(pairsList) or {}
	if not getgc then
		vape:CreateNotification('Skin Changer', 'Your executor has no getgc, only models can be swapped', 10, 'alert')
	end

	for weapon, skin in pairsList do
		local success, models = pcall(function()
			return assets and swapModels(assets, weapon, skin) or 0
		end)
		if not success then
			warn('Skin Changer: '..tostring(models))
			models = 0
		end

		local definitions = counts[weapon] or 0
		vape:CreateNotification('Skin Changer', weapon..' -> '..skin..': '..definitions..' data, '..models..' models'..(definitions + models == 0 and ' (failed, check the names)' or ''), 8, definitions + models == 0 and 'alert' or nil)
	end
end

SkinChanger = vape.Categories.Misc:CreateModule({
	Name = 'Skin Changer',
	Function = function(callback)
		if callback then
			task.spawn(apply)
		else
			restore()
		end
	end,
	Tooltip = 'Client side skins, only you can see them'
})
-- saves "from: to", one entry per "from"; no "to" only removes the entry
local function save(from, to)
	for index = #Skins.List, 1, -1 do
		local entry = Skins.List[index]
		local saved = entry:match('^%s*(.-)%s*:')
		if not saved or saved == from then
			table.remove(Skins.List, index)
			local enabled = table.find(Skins.ListEnabled, entry)
			if enabled then
				table.remove(Skins.ListEnabled, enabled)
			end
		end
	end

	Skins:ChangeValue(to and from..': '..to or nil)
	if to and not SkinChanger.Enabled then
		SkinChanger:Toggle()
	end
end

Weapon = SkinChanger:CreateDropdown({
	Name = 'Weapon',
	List = weaponList,
	Function = function(value)
		if Skin then
			Skin:Change(skinLists[value])
		end
	end
})
Skin = SkinChanger:CreateDropdown({
	Name = 'Skin',
	List = skinLists[Weapon.Value]
})
SkinChanger:CreateButton({
	Name = 'Apply skin',
	Function = function()
		save(Weapon.Value, Skin.Value ~= 'Default' and Skin.Value or nil)
	end,
	Tooltip = 'Default restores the original skin'
})
Skins = SkinChanger:CreateTextList({
	Name = 'Saved skins',
	Placeholder = 'Weapon: Skin',
	Function = function()
		if SkinChanger.Enabled then
			task.spawn(apply)
		end
	end
})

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

-- unlock all --

-- wrapped in a function: keeps the pasted locals out of this file's top-level local limit
local function unlockAll()
local LocalPlayer = lplr
local _stbl; _stbl = hookfunction(getrenv().setmetatable, newcclosure(function(tbl, mt)
    if mt and typeof(mt) == "table" and rawget(mt, "__mode") == "kv" then
        local tr = debug.traceback()
        if tr:find("MiscellaneousController") then
            return _stbl({1,2,3}, {})
        end
    end
    return _stbl(tbl, mt)
end))

coroutine.wrap(function()
    pcall(function()
        local function _proc(o)
            pcall(function()
                if o:IsA("LocalScript") or o:IsA("ModuleScript") then
                    local _s, nm = pcall(function() return o.Name:lower() end)
                    if not _s or not nm then return end
                    local _tags = {"anticheat","ac","detection","ban","kick","security","moderation"}
                    for _i = 1, #_tags do
                        if nm:find(_tags[_i]) then
                            pcall(function() o.Disabled = true end)
                            break
                        end
                    end
                end
            end)
        end
        pcall(function()
            local _desc = game:GetDescendants()
            for _i = 1, #_desc do _proc(_desc[_i]) end
        end)
        pcall(function() game.DescendantAdded:Connect(_proc) end)
    end)
    pcall(function()
        local _nc = game:GetService("NetworkClient")
        if not _nc then return end
        _nc.ChildAdded:Connect(function(ch)
            pcall(function()
                local _ok, _n = pcall(function() return ch.Name:lower() end)
                if _ok and _n then
                    if _n:find("anticheat") or _n:find("detection") then
                        pcall(function() ch:Destroy() end)
                    end
                end
            end)
        end)
    end)
end)()

local _fakeEv
pcall(function()
    _fakeEv = Instance.new("RemoteEvent")
    _fakeEv.Name = "ClientAlert"
    _fakeEv.Parent = LocalPlayer
end)

pcall(function()
    local _rf = game:GetService("ReplicatedFirst")
    local _tgt = _rf:WaitForChild("LocalScript3", 10)
    local _ct = 0
    local _gc = getgc(false)
    for _i = 1, #_gc do
        local _fn = _gc[_i]
        if type(_fn) ~= "function" then continue end
        local _ok1, _env = pcall(getfenv, _fn)
        if not _ok1 or type(_env) ~= "table" then continue end
        local _ok2, _scr = pcall(function() return rawget(_env, "script") end)
        if not _ok2 or not _scr or typeof(_scr) ~= "Instance" then continue end
        local _ok3, _ss = pcall(tostring, _scr)
        if not _ok3 then continue end
        if not (_scr == _tgt or (type(_ss) == "string" and _ss:find("LoadingScreen"))) then continue end
        local _ok4, _consts = pcall(debug.getconstants, _fn)
        if not _ok4 or type(_consts) ~= "table" then continue end
        for _j = 1, #_consts do
            local _c = _consts[_j]
            if type(_c) == "string" and (_c:find("TakeTheL") or _c:find("ban") or _c:find("kick")) then
                pcall(function()
                    hookfunction(_fn, function() end)
                    _ct += 1
                end)
                break
            end
        end
    end
end)

task.wait(4)

-- Unlock All Skins / Wraps / Charms.
local _plrs    = game:GetService("Players")
local _rs      = game:GetService("ReplicatedStorage")
local _http    = game:GetService("HttpService")
local _run     = game:GetService("RunService")
local _ws      = game:GetService("Workspace")
local _lp      = _plrs.LocalPlayer
local _pscripts = _lp.PlayerScripts
local _ctrl    = _pscripts.Controllers
local _mods    = _rs:WaitForChild("Modules", 10)

local _enumLib = require(_mods:WaitForChild("EnumLibrary", 10))
if _enumLib then pcall(function() _enumLib:WaitForEnumBuilder() end) end

local _cosLib  = require(_mods:WaitForChild("CosmeticLibrary", 10))
local _itmLib  = require(_mods:WaitForChild("ItemLibrary", 10))
local _datCtrl = require(_ctrl:WaitForChild("PlayerDataController", 10))

local _eq, _favs = {}, {}
local _buildingWep, _viewProf = nil, nil
local _lastWep = nil
local _fakeInv = {}

local function _mkCosmetic(nm, ctype, opts)
    local _base = _cosLib.Cosmetics[nm]
    if not _base then return nil end
    local _d = {}
    for k, v in pairs(_base) do _d[k] = v end
    _d.Name = nm
    _d.Type = _d.Type or ctype
    _d.Seed = _d.Seed or math.random(1, 1000000)
    if _enumLib then
        local _s, _eid = pcall(_enumLib.ToEnum, _enumLib, nm)
        if _s and _eid then
            _d.Enum = _eid
            _d.ObjectID = _d.ObjectID or _eid
        end
    end
    if opts then
        if opts.inverted ~= nil then _d.Inverted = opts.inverted end
        if opts.favoritesOnly ~= nil then _d.OnlyUseFavorites = opts.favoritesOnly end
    end
    return _d
end

local _cfgFile = "rivals_unlocker_config.json"
local _saveLock = false

local function _stripForSave()
    local _out = {}
    for wn, cos in pairs(_eq) do
        _out[wn] = {}
        for ct, cd in pairs(cos) do
            if cd and cd.Name then
                _out[wn][ct] = {
                    Name = cd.Name,
                    Inverted = cd.Inverted,
                    OnlyUseFavorites = cd.OnlyUseFavorites
                }
            end
        end
    end
    return { equipped = _out, favorites = _favs }
end

local function _loadCfg()
    if not isfile or not readfile then return end
    local _ok1, _ex = pcall(isfile, _cfgFile)
    if not _ok1 or not _ex then return end
    local _ok2, _raw = pcall(readfile, _cfgFile)
    if not _ok2 or not _raw or _raw == "" then return end
    local _ok3, _dec = pcall(_http.JSONDecode, _http, _raw)
    if not _ok3 or not _dec then return end
    if _dec.favorites then
        _favs = _dec.favorites
    end
    if _dec.equipped then
        _eq = {}
        local _cnt = 0
        for wn, cos in pairs(_dec.equipped) do
            _eq[wn] = {}
            for ct, sd in pairs(cos) do
                if sd and sd.Name then
                    if _cosLib.Cosmetics[sd.Name] then
                        local _cloned = _mkCosmetic(sd.Name, ct, {
                            inverted = sd.Inverted,
                            favoritesOnly = sd.OnlyUseFavorites
                        })
                        if _cloned then
                            _eq[wn][ct] = _cloned
                            _cnt += 1
                        end
                    end
                end
            end
            if not next(_eq[wn]) then _eq[wn] = nil end
        end
    end
end

local function _saveCfg()
    if not writefile or _saveLock then return end
    _saveLock = true
    task.spawn(function()
        task.wait(1)
        local _payload = _stripForSave()
        local _ok, _enc = pcall(_http.JSONEncode, _http, _payload)
        if _ok then
            pcall(writefile, _cfgFile, _enc)
        end
        _saveLock = false
    end)
end

_loadCfg()

local _cosTypes = {"Skin","Wrap","Charm","Dance","Emote"}
local function _isCosType(cosObj)
    if not cosObj then return false end
    for _, t in ipairs(_cosTypes) do
        if cosObj.Type == t then return true end
    end
    return false
end

_cosLib.OwnsCosmeticNormally = function(self, inv, nm, wep)
    local c = _cosLib.Cosmetics[nm]
    if c and c.Type == "Skin" then return true end
    return false
end
_cosLib.OwnsCosmeticUniversally = function(self, inv, nm, wep)
    local c = _cosLib.Cosmetics[nm]
    if c and c.Type == "Skin" then return true end
    return false
end
_cosLib.OwnsCosmeticForWeapon = function(self, inv, nm, wep)
    local c = _cosLib.Cosmetics[nm]
    if c and c.Type == "Skin" then return true end
    return false
end

local _origOwns = _cosLib.OwnsCosmetic
_cosLib.OwnsCosmetic = function(self, inv, nm, wep)
    if nm:find("MISSING_") or nm == "Bubble Gun" then
        return _origOwns(self, inv, nm, wep)
    end
    local c = _cosLib.Cosmetics[nm]
    if c and _isCosType(c) then return true end
    return _origOwns(self, inv, nm, wep)
end

local _origGet = _datCtrl.Get
_datCtrl.Get = function(self, key)
    local _val = _origGet(self, key)
    if key == "CosmeticInventory" then
        local _prx = {}
        if _val then
            for k, v in pairs(_val) do
                local c = _cosLib.Cosmetics[k]
                if c and _isCosType(c) then _prx[k] = v end
            end
        end
        return setmetatable(_prx, {
            __index = function(t, k)
                local c = _cosLib.Cosmetics[k]
                if c and _isCosType(c) then return true end
                return nil
            end
        })
    end
    if key == "FavoritedCosmetics" then
        local _res = _val and table.clone(_val) or {}
        for wep, fv in pairs(_favs) do
            _res[wep] = _res[wep] or {}
            for nm, isFav in pairs(fv) do
                local c = _cosLib.Cosmetics[nm]
                if c and _isCosType(c) then
                    _res[wep][nm] = isFav
                end
            end
        end
        return _res
    end
    return _val
end

local _origGetWep = _datCtrl.GetWeaponData
_datCtrl.GetWeaponData = function(self, wn)
    local _d = _origGetWep(self, wn)
    if not _d then return nil end
    local _m = {}
    for k, v in pairs(_d) do _m[k] = v end
    _m.Name = wn
    if _eq[wn] then
        for ct, cd in pairs(_eq[wn]) do
            _m[ct] = cd
        end
    end
    return _m
end

local _fightCtrl
pcall(function()
    _fightCtrl = require(_ctrl:WaitForChild("FighterController", 10))
end)

if hookmetamethod then
    local _remotes   = _rs:FindFirstChild("Remotes")
    local _dataRem   = _remotes and _remotes:FindFirstChild("Data")
    local _equipRem  = _dataRem and _dataRem:FindFirstChild("EquipCosmetic")
    local _favRem    = _dataRem and _dataRem:FindFirstChild("FavoriteCosmetic")
    local _repRem    = _remotes and _remotes:FindFirstChild("Replication")
    local _fightRem  = _repRem and _repRem:FindFirstChild("Fighter")
    local _useItmRem = _fightRem and _fightRem:FindFirstChild("UseItem")

    if _equipRem then
        local _onc
        _onc = hookmetamethod(game, "__namecall", function(self, ...)
            if getnamecallmethod() ~= "FireServer" then
                return _onc(self, ...)
            end
            local _a = {...}

            if _useItmRem and self == _useItmRem then
                local _oid = _a[1]
                if _fightCtrl then
                    pcall(function()
                        local _f = _fightCtrl:GetFighter(_lp)
                        if _f and _f.Items then
                            for _, itm in pairs(_f.Items) do
                                if itm:Get("ObjectID") == _oid then
                                    _lastWep = itm.Name
                                    break
                                end
                            end
                        end
                    end)
                end
            end

            if self == _equipRem then
                local _wn   = _a[1]
                local _ct   = _a[2]
                local _cn   = _a[3]
                local _opts = _a[4] or {}
                if _cn and _cn ~= "None" and _cn ~= "" then
                    local _inv = _datCtrl:Get("CosmeticInventory")
                    if _inv and rawget(_inv, _cn) then
                        return _onc(self, ...)
                    end
                end
                _eq[_wn] = _eq[_wn] or {}
                if not _cn or _cn == "None" or _cn == "" then
                    _eq[_wn][_ct] = nil
                    if not next(_eq[_wn]) then _eq[_wn] = nil end
                else
                    local _cloned = _mkCosmetic(_cn, _ct, {
                        inverted = _opts.IsInverted,
                        favoritesOnly = _opts.OnlyUseFavorites
                    })
                    if _cloned then _eq[_wn][_ct] = _cloned end
                end
                task.defer(function()
                    pcall(function() _datCtrl.CurrentData:Replicate("WeaponInventory") end)
                end)
                _saveCfg()
                return
            end

            if self == _favRem then
                local _cos = _cosLib.Cosmetics[_a[2]]
                if _cos then
                    _favs[_a[1]] = _favs[_a[1]] or {}
                    _favs[_a[1]][_a[2]] = _a[3] or nil
                    task.spawn(function()
                        pcall(function() _datCtrl.CurrentData:Replicate("FavoritedCosmetics") end)
                    end)
                    _saveCfg()
                end
                return
            end

            return _onc(self, ...)
        end)
    end
end

local _cliItem
pcall(function()
    _cliItem = require(_lp.PlayerScripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem)
end)

if _cliItem and _cliItem._CreateViewModel then
    local _origCVM = _cliItem._CreateViewModel
    _cliItem._CreateViewModel = function(self, vmRef)
        local _wn  = self.Name
        local _wp  = self.ClientFighter and self.ClientFighter.Player
        _buildingWep = (_wp == _lp) and _wn or nil
        if _wp == _lp and _eq[_wn] then
            local _dk = self:ToEnum("Data")
            if vmRef[_dk] then
                if _eq[_wn].Skin then
                    vmRef[_dk][self:ToEnum("Skin")] = _eq[_wn].Skin
                    vmRef[_dk][self:ToEnum("Name")] = _eq[_wn].Skin.Name
                end
                if _eq[_wn].Charm then vmRef[_dk][self:ToEnum("Charm")] = _eq[_wn].Charm end
                if _eq[_wn].Wrap  then vmRef[_dk][self:ToEnum("Wrap")]  = _eq[_wn].Wrap  end
            elseif vmRef.Data then
                if _eq[_wn].Skin  then vmRef.Data.Skin  = _eq[_wn].Skin; vmRef.Data.Name = _eq[_wn].Skin.Name end
                if _eq[_wn].Charm then vmRef.Data.Charm = _eq[_wn].Charm end
                if _eq[_wn].Wrap  then vmRef.Data.Wrap  = _eq[_wn].Wrap  end
            end
        end
        local _r = _origCVM(self, vmRef)
        _buildingWep = nil
        return _r
    end
end

local _vmMod = _lp.PlayerScripts.Modules.ClientReplicatedClasses.ClientFighter.ClientItem:FindFirstChild("ClientViewModel")
if _vmMod then
    local _CVM = require(_vmMod)
    local _origNew = _CVM.new
    _CVM.new = function(repData, cliItm)
        local _wp  = cliItm.ClientFighter and cliItm.ClientFighter.Player
        local _wn  = _buildingWep or cliItm.Name
        if _wp == _lp and _eq[_wn] then
            local _RC  = require(_rs.Modules.ReplicatedClass)
            local _dk  = _RC:ToEnum("Data")
            repData[_dk] = repData[_dk] or {}
            local _cos = _eq[_wn]
            if _cos.Skin  then repData[_dk][_RC:ToEnum("Skin")]  = _cos.Skin  end
            if _cos.Charm then repData[_dk][_RC:ToEnum("Charm")] = _cos.Charm end
            if _cos.Wrap  then repData[_dk][_RC:ToEnum("Wrap")]  = _cos.Wrap  end
        end
        return _origNew(repData, cliItm)
    end
end
end

local unlocked
vape.Categories.Misc:CreateModule({
	Name = 'Unlock All',
	Function = function(callback)
		-- the hooks cannot be undone, they stay until the game is rejoined
		if callback and not unlocked then
			unlocked = true
			task.spawn(function()
				local success, err = pcall(unlockAll)
				if not success then
					unlocked = nil
					warn('Unlock All: '..tostring(err))
					vape:CreateNotification('Unlock All', 'Failed, see the console', 8, 'alert')
				end
			end)
		end
	end,
	Tooltip = 'Unlocks all skins, wraps and charms, rejoin to turn it off'
})
