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

for name in vape.Legit.Modules do
	table.insert(unwanted, name)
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

-- the legit window is empty now, hide its button in the search bar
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

-- "None" is left out: it has no data to swap with
local wrapList = {
	"Gold", "Diamond", "Midas Touch", "Community Wrap", "Blush Wrapping", "Brain", "Crystalliz",
	"Damascus", "Black Damascus", ".exe wrap", "Groove", "Hollow Wrap", "Hesper", "Hyperdrive",
	"Gingerbread", "Neon Lights", "Hologram Arena", "Sunset", "Pink Lemonade", "Lovely Leopard",
	"Dawn", "Spectral", "Danger", "Termination", "Moonstone", "Starfall", "Black Glass",
	"Rift Wrap", "Starblaze", "Maganite", "Watermelon", "Reptile", "Water", "OranGG", "A5", "Cheese",
	"Nova", "Supernova", "Glass", "Mesh", "Meat Wrap", "Black Dark Wrap", "Cardinal", "Pixel Camo",
	"Nauseite", "Sensite", "Urban Camo", "Frosted", "Slime Wrap", "Carpet Wrap", "Cross Wrap",
	"Mainframe Wrap", "Honeycomb Wrap", "Black Opal Wrap", "Patriot", "PB&J Wrap", "Digital Camo",
	"Street Camo", "Ocean Camo", "Circuit", "Clouds", "Woven", "Ladybug"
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
local OwnedWrap
local NewWrap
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

-- skins, wraps and weapons are all described by a table holding an Image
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
		print('[Skin Changer] no model for "'..weapon..'" (ViewModels: '..tostring(viewModels ~= nil)..', Weapons: '..tostring(weapons ~= nil)..'), normal for a wrap')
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
			pairsList[weapon] = skin
		else
			vape:CreateNotification('Skin Changer', 'Use "Weapon: Skin" (got "'..entry..'")', 8, 'alert')
		end
	end

	if not next(pairsList) then
		vape:CreateNotification('Skin Changer', 'Pick a skin or a wrap, then press Apply', 8)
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
	Tooltip = 'Client side skins and wraps, only you can see them'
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
OwnedWrap = SkinChanger:CreateDropdown({
	Name = 'Your wrap',
	List = wrapList,
	Tooltip = 'The wrap you have equipped'
})
NewWrap = SkinChanger:CreateDropdown({
	Name = 'New wrap',
	List = wrapList
})
SkinChanger:CreateButton({
	Name = 'Apply wrap',
	Function = function()
		if OwnedWrap.Value == NewWrap.Value then
			vape:CreateNotification('Skin Changer', 'Pick two different wraps', 6, 'alert')
			return
		end

		save(OwnedWrap.Value, NewWrap.Value)
	end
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
