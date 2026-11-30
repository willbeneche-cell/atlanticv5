local ViewmodelChams
local Material
local Color
local originals = {}
-- your arms and weapon are right in front of the camera, other players are not
local range = 10

-- only your own first person arms and weapon, which games keep under the camera
local function viewmodelRoots()
	local folder = workspace:FindFirstChild('ViewModels')
	local firstPerson = folder and folder:FindFirstChild('FirstPerson')

	return {gameCamera, firstPerson}
end

local function isOwnViewmodel(part)
	if (part.Position - gameCamera.CFrame.Position).Magnitude > range then return false end

	for _, player in playersService:GetPlayers() do
		if player ~= lplr and player.Character and part:IsDescendantOf(player.Character) then
			return false
		end
	end

	return true
end

local function paint(part)
	local original = originals[part]
	if not original then
		if part.Transparency >= 1 or part.Name == 'ChinaHat' or part:GetAttribute('AtlanticEffect') then return end

		original = {
			Material = part.Material,
			Color = part.Color,
			Transparency = part.Transparency,
			Texture = part:IsA('MeshPart') and part.TextureID or nil,
			Surface = part:FindFirstChildOfClass('SurfaceAppearance')
		}
		originals[part] = original

		-- textures would hide the new material and colour
		if original.Surface then
			original.Surface.Parent = nil
		end
		if original.Texture then
			part.TextureID = ''
		end
	end

	part.Material = Enum.Material[Material.Value]
	part.Color = Color3.fromHSV(Color.Hue, Color.Sat, Color.Value)
	part.Transparency = math.max(original.Transparency, 1 - Color.Opacity)
end

local function repaint()
	for part in originals do
		paint(part)
	end
end

local function restorePart(part)
	local original = originals[part]
	originals[part] = nil

	pcall(function()
		part.Material = original.Material
		part.Color = original.Color
		part.Transparency = original.Transparency
		if original.Texture then
			part.TextureID = original.Texture
		end
		if original.Surface then
			original.Surface.Parent = part
		end
	end)
end

local function restore()
	for part in originals do
		restorePart(part)
	end
	table.clear(originals)
end

ViewmodelChams = vape.Categories.Render:CreateModule({
	Name = 'ViewmodelChams',
	Function = function(callback)
		if callback then
			repeat
				for part in originals do
					if not part.Parent then
						originals[part] = nil
					elseif not isOwnViewmodel(part) then
						restorePart(part)
					end
				end

				for _, root in viewmodelRoots() do
					for _, obj in root:GetDescendants() do
						if obj:IsA('BasePart') and isOwnViewmodel(obj) then
							paint(obj)
						end
					end
				end

				task.wait(0.25)
			until not ViewmodelChams.Enabled
		else
			restore()
		end
	end,
	Tooltip = 'Neon, glass or rainbow arms and weapon, only you see it'
})
Material = ViewmodelChams:CreateDropdown({
	Name = 'Material',
	List = {'ForceField', 'Neon', 'Glass'},
	Function = repaint
})
Color = ViewmodelChams:CreateColorSlider({
	Name = 'Color',
	Function = repaint
})
