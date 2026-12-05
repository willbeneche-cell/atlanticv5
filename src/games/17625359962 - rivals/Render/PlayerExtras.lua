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
