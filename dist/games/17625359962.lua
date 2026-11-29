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

-- swaps two instances: each one takes the other's name and place
local function exchange(a, b)
	local parentA, parentB = a.Parent, b.Parent
	swapNames(a, b)
	a.Parent, b.Parent = parentB, parentA
	table.insert(undo, function()
		a.Parent, b.Parent = parentA, parentB
	end)
end

-- skins, wraps and weapons are all described by a table holding an Image
local function isDefinition(value)
	return type(value) == 'table' and rawget(value, 'Image') ~= nil
end

local function sameKind(a, b)
	return (rawget(a, 'Animations') ~= nil) == (rawget(b, 'Animations') ~= nil)
		and (rawget(a, 'Rarity') ~= nil) == (rawget(b, 'Rarity') ~= nil)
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

local function swapDefinitions(pairsList)
	local counts = {}

	for _, tbl in getgc(true) do
		if type(tbl) ~= 'table' then continue end

		for weapon, skin in pairsList do
			local a, b = rawget(tbl, weapon), rawget(tbl, skin)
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

	return counts
end

local function swapModels(assets, weapon, skin)
	local viewModels = assets:FindFirstChild('ViewModels') or lplr.PlayerScripts:FindFirstChild('ViewModels')
	local weapons = viewModels and viewModels:FindFirstChild('Weapons')
	local weaponModel = weapons and weapons:FindFirstChild(weapon)
	if not weaponModel then return 0 end

	local skinModel
	for _, folder in viewModels:GetChildren() do
		if folder ~= weapons and folder.Name ~= 'WIP' and folder.Name ~= 'Unobtainable' then
			skinModel = folder:FindFirstChild(skin)
			if skinModel then break end
		end
	end
	skinModel = skinModel or weapons:FindFirstChild(skin)
	if not skinModel or skinModel == weaponModel then return 0 end

	local codeRoot = find(lplr.PlayerScripts, 'Modules/ViewModels')
	local codeFolder = codeRoot and (codeRoot:FindFirstChild('Base'..weapon) or codeRoot:FindFirstChild(weapon))
	if codeFolder then
		local baseCode = codeFolder:FindFirstChild(weapon) or codeFolder:FindFirstChild('Default')
		local skinCode = codeFolder:FindFirstChild(skin)
		if baseCode and skinCode then
			swapNames(baseCode, skinCode)
		end
	end

	exchange(weaponModel, skinModel)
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
		vape:CreateNotification('Skin Changer', 'Fill in Weapon and Skin, then press Apply skin', 8)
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
Weapon = SkinChanger:CreateTextBox({
	Name = 'Weapon',
	Placeholder = 'Weapon name'
})
Skin = SkinChanger:CreateTextBox({
	Name = 'Skin',
	Placeholder = 'Skin name'
})
SkinChanger:CreateButton({
	Name = 'Apply skin',
	Function = function()
		local weapon = Weapon.Value:match('^%s*(.-)%s*$')
		local skin = Skin.Value:match('^%s*(.-)%s*$')
		if weapon == '' or skin == '' then
			vape:CreateNotification('Skin Changer', 'Fill in both Weapon and Skin first', 6, 'alert')
			return
		end

		-- one saved skin per weapon, drop the previous one and any broken entry
		for index = #Skins.List, 1, -1 do
			local entry = Skins.List[index]
			local saved = entry:match('^%s*(.-)%s*:')
			if not saved or saved == weapon then
				table.remove(Skins.List, index)
				local enabled = table.find(Skins.ListEnabled, entry)
				if enabled then
					table.remove(Skins.ListEnabled, enabled)
				end
			end
		end

		Skins:ChangeValue(weapon..': '..skin)
		if not SkinChanger.Enabled then
			SkinChanger:Toggle()
		end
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
