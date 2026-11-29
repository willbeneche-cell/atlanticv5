local PlayerModel
local Model
local Mode
local Scale
local Mesh
local Texture
local Hide
local Offsets = {}
local Rots = {}
local models = {}
local templates = {}
-- free creator store models without scripts
local brainrots = {
	['Tung Tung Sahur'] = 138151705692565,
	['Tralalero Tralala'] = 83018340261801,
	['Bombardiro Crocodilo'] = 111138597903728,
	['Cappuccino Assassino'] = 80869891423748,
	['Brr Brr Patapim'] = 100538198930997,
	['Chimpanzini Bananini'] = 135653383055664,
	['Lirili Larila'] = 132142269279297,
	['IShowSpeed'] = 12940931799,
	['Mr Beast'] = 8943672912,
	['John Pork'] = 121024015071563,
	['Quandale Dingle'] = 9546574163,
	['GigaChad'] = 14588080330,
	['Skibidi Toilet'] = 17759547081,
	['Grimace'] = 14013198350,
	['Capybara'] = 14709196047,
	['Doge'] = 16355248838,
	['Among Us'] = 5663984750
}
local brainrotNames = {}
for name in brainrots do
	table.insert(brainrotNames, name)
end
table.sort(brainrotNames)
local height = 5
-- a model with more visible parts than this is too heavy to copy on every player
local maxParts = 40
local loading = false

local function adjustment()
	return CFrame.new(Offsets[1].Value, Offsets[2].Value, Offsets[3].Value) * CFrame.Angles(math.rad(Rots[1].Value), math.rad(Rots[2].Value), math.rad(Rots[3].Value))
end

-- keeps only what is visible from a downloaded model, nothing else can come along
local function buildTemplate(name)
	local success, objects = pcall(function()
		return game:GetObjects('rbxassetid://'..brainrots[name])
	end)
	if not success then return end

	local visible = {}
	for _, object in objects do
		local parts = object:GetDescendants()
		table.insert(parts, object)

		for _, part in parts do
			if part:IsA('BasePart') and part.Transparency < 1 then
				table.insert(visible, part)
			end
		end
	end

	local template
	if #visible > 0 and #visible <= maxParts then
		template = Instance.new('Model')

		for _, part in visible do
			part.Archivable = true
			local clone = part:Clone()

			for _, child in clone:GetDescendants() do
				if not (child:IsA('DataModelMesh') or child:IsA('SurfaceAppearance') or child:IsA('Decal') or child:IsA('Bone')) then
					child:Destroy()
				end
			end

			clone.Anchored = false
			clone.CanCollide = false
			clone.CanQuery = false
			clone.CanTouch = false
			clone.CastShadow = false
			clone.Massless = true
			clone.Parent = template
		end
	end

	for _, object in objects do
		object:Destroy()
	end

	return template
end

-- downloads happen once per model and one at a time, a failure is not retried
local function getTemplate(name)
	while loading do
		task.wait()
	end

	if templates[name] == nil then
		if not PlayerModel.Enabled then return end

		loading = true
		local success, template = pcall(buildTemplate, name)
		templates[name] = success and template or false
		loading = false

		if not templates[name] then
			notif('PlayerModel', 'Could not load '..name..' (unavailable or too heavy)', 8, 'alert')
		end

		task.wait(0.2)
	end

	return templates[name] or nil
end

local function place(root, entry)
	for _, weld in entry.Welds do
		weld.Enabled = false
	end

	if entry.Part then
		entry.Part.CFrame = root.CFrame * adjustment()
	else
		local model = entry.Object
		model:ScaleTo(entry.BaseScale * math.max(Scale.Value, 0.05))
		local box, size = model:GetBoundingBox()
		-- stand the model on the ground, the root is about 3 studs above the feet
		local target = root.CFrame * CFrame.new(0, size.Y / 2 - 3, 0) * adjustment()
		model:PivotTo(target * box:ToObjectSpace(model:GetPivot()))
	end

	for _, weld in entry.Welds do
		weld.Enabled = true
	end
end

local function weldTo(part, root, entry)
	local weld = Instance.new('WeldConstraint')
	weld.Part0 = part
	weld.Part1 = root
	weld.Enabled = false
	weld.Parent = part
	table.insert(entry.Welds, weld)
end

local function hideCharacter(character, entry)
	for _, obj in character:GetDescendants() do
		if (obj:IsA('BasePart') or obj:IsA('Decal')) and obj.Transparency < 1 then
			entry.Hidden[obj] = obj.Transparency
			obj.Transparency = 1
		end
	end
end

local function destroyEntry(entry)
	entry.Object:Destroy()

	for obj, transparency in entry.Hidden do
		obj.Transparency = transparency
	end
end

local function addMesh(entity)
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	local custom = Model.Value == 'Custom mesh'
	local template
	if not custom then
		local name = Model.Value
		if name == 'Random' then
			name = brainrotNames[math.random(#brainrotNames)]
		end

		-- downloading yields, the module or the entity may be gone afterwards
		template = getTemplate(name)
		if not template then return end
	end

	local root = entity.RootPart
	if not PlayerModel.Enabled or not root or not root.Parent or models[root] then return end

	local entry = {
		Hidden = {},
		Welds = {}
	}

	if custom then
		local part = Instance.new('Part')
		part.Size = Vector3.new(3, 3, 3)
		part.CanCollide = false
		part.CanQuery = false
		part.Massless = true
		local meshd = Instance.new('SpecialMesh')
		meshd.MeshId = Mesh.Value
		meshd.TextureId = Texture.Value
		meshd.Scale = Vector3.one * Scale.Value
		meshd.Parent = part
		entry.Object = part
		entry.Part = part
		weldTo(part, root, entry)
	else
		local model = template:Clone()
		local _, size = model:GetBoundingBox()
		entry.Object = model
		entry.BaseScale = height / math.max(size.Y, 0.1)
		for _, part in model:GetChildren() do
			weldTo(part, root, entry)
		end
	end

	-- brainrots replace the player, a custom mesh only does when asked
	if not custom or Hide.Enabled then
		hideCharacter(entity.Character, entry)
	end

	models[root] = entry
	place(root, entry)
	entry.Object.Parent = workspace
	-- place again once the welds are in the world so they hold
	place(root, entry)
end

local function removeMesh(entity)
	if models[entity.RootPart] then
		destroyEntry(models[entity.RootPart])
		models[entity.RootPart] = nil
	end
end

local function placeAll()
	for root, entry in models do
		place(root, entry)
	end
end

local function restart()
	if PlayerModel.Enabled then
		PlayerModel:Toggle()
		PlayerModel:Toggle()
	end
end

PlayerModel = vape.Categories.Render:CreateModule({
	Name = 'PlayerModel',
	Function = function(callback)
		if callback then
			if Mode.Value ~= 'Others' then
				PlayerModel:Clean(entitylib.Events.LocalAdded:Connect(addMesh))
				PlayerModel:Clean(entitylib.Events.LocalRemoved:Connect(removeMesh))
				if entitylib.isAlive then
					task.spawn(addMesh, entitylib.character)
				end
			end

			if Mode.Value ~= 'Local' then
				PlayerModel:Clean(entitylib.Events.EntityAdded:Connect(addMesh))
				PlayerModel:Clean(entitylib.Events.EntityRemoved:Connect(removeMesh))
				for _, ent in entitylib.List do
					task.spawn(addMesh, ent)
				end
			end
		else
			for _, entry in models do
				destroyEntry(entry)
			end
			table.clear(models)
		end
	end,
	Tooltip = 'Turns players into brainrots or a custom mesh'
})
local modelList = table.clone(brainrotNames)
table.insert(modelList, 1, 'Random')
table.insert(modelList, 'Custom mesh')
Model = PlayerModel:CreateDropdown({
	Name = 'Model',
	List = modelList,
	Function = restart
})
Mode = PlayerModel:CreateDropdown({
	Name = 'Mode',
	List = {'Others', 'All', 'Local'},
	Function = restart
})
Scale = PlayerModel:CreateSlider({
	Name = 'Scale',
	Min = 0,
	Max = 2,
	Default = 1,
	Decimal = 100,
	Function = function(val)
		for root, entry in models do
			if entry.Part then
				entry.Part.Mesh.Scale = Vector3.one * val
			else
				place(root, entry)
			end
		end
	end
})
for _, name in {'Offset X', 'Offset Y', 'Offset Z'} do
	table.insert(Offsets, PlayerModel:CreateSlider({
		Name = name,
		Min = -2,
		Max = 2,
		Default = 0,
		Decimal = 10,
		Function = placeAll
	}))
end
for _, name in {'Rotation X', 'Rotation Y', 'Rotation Z'} do
	table.insert(Rots, PlayerModel:CreateSlider({
		Name = name,
		Min = 0,
		Max = 360,
		Function = placeAll
	}))
end
Hide = PlayerModel:CreateToggle({
	Name = 'Hide entity',
	Function = restart,
	Tooltip = 'Hide players behind a custom mesh, brainrots always do'
})
Mesh = PlayerModel:CreateTextBox({
	Name = 'Mesh',
	Placeholder = 'mesh id',
	Function = function()
		for _, entry in models do
			if entry.Part then
				entry.Part.Mesh.MeshId = Mesh.Value
			end
		end
	end
})
Texture = PlayerModel:CreateTextBox({
	Name = 'Texture',
	Placeholder = 'texture id',
	Function = function()
		for _, entry in models do
			if entry.Part then
				entry.Part.Mesh.TextureId = Texture.Value
			end
		end
	end
})
