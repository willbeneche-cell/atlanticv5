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
