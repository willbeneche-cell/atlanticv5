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
