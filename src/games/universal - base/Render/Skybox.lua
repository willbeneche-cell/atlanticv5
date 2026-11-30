local Skybox
local Sky
local Spin
local templates = {}
local current
local hidden = {}
-- free creator store models without scripts, only their Sky object is kept
local skies = {
	['Galaxy'] = 9016402918,
	['Purple Night'] = 5359993882,
	['Sunset'] = 5186800496,
	['Aurora'] = 16207186843,
	['Synthwave'] = 566617222,
	['Anime'] = 6799834843
}

local function getTemplate(name)
	if templates[name] == nil then
		local success, objects = pcall(function()
			return game:GetObjects('rbxassetid://'..skies[name])
		end)
		local found

		for _, object in success and objects or {} do
			local sky = object:IsA('Sky') and object or object:FindFirstChildWhichIsA('Sky', true)
			if sky and not found then
				found = sky:Clone()
			end
			object:Destroy()
		end

		templates[name] = found or false
	end

	return templates[name] or nil
end

local function remove()
	if current then
		current:Destroy()
		current = nil
	end
end

local function apply()
	local name = Sky.Value
	local template = getTemplate(name)
	-- downloading yields, the choice may have changed meanwhile
	if not Skybox.Enabled or Sky.Value ~= name then return end
	if not template then
		notif('Skybox', 'Could not load '..name, 8, 'alert')
		return
	end

	remove()
	for _, obj in lightingService:GetChildren() do
		if obj:IsA('Sky') then
			table.insert(hidden, obj)
			obj.Parent = nil
		end
	end

	current = template:Clone()
	current.Parent = lightingService
end

Skybox = vape.Categories.Render:CreateModule({
	Name = 'Skybox',
	Function = function(callback)
		if callback then
			Skybox:Clean(runService.RenderStepped:Connect(function()
				if current and Spin.Value > 0 then
					current.SkyboxOrientation = Vector3.new(0, (os.clock() * Spin.Value) % 360, 0)
				end
			end))
			apply()
		else
			remove()
			for _, obj in hidden do
				obj.Parent = lightingService
			end
			table.clear(hidden)
		end
	end,
	Tooltip = 'Replaces the sky, only you see it'
})
Sky = Skybox:CreateDropdown({
	Name = 'Sky',
	List = {'Galaxy', 'Purple Night', 'Sunset', 'Aurora', 'Synthwave', 'Anime'},
	Function = function()
		if Skybox.Enabled then
			task.spawn(apply)
		end
	end
})
Spin = Skybox:CreateSlider({
	Name = 'Rotation speed',
	Min = 0,
	Max = 20,
	Default = 2
})
