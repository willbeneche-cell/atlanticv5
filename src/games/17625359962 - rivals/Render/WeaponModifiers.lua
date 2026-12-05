-- What the weapon does on screen: animations, bobbing, shake, muzzle flash and the game's own tracers.
local WeaponModifiers
local ShootAnimation
local SprintAnimation
local EquipAnimation
local ReloadAnimation
local NoMotion
local CameraShake
local CameraSway
local MuzzleFlash
local GameTracers

local springs = {
	_sliding_spring = 0,
	_sprinting_spring = 0,
	_bobbing_speed_spring = 0,
	_bobbing_value_spring = Vector2.zero,
	_landing_spring = 0,
	_jump_spring = 0,
	_tilt_spring = Vector2.zero,
	_impulse_position_spring = Vector3.zero,
	_recoil_spring = Vector3.zero,
	_unrecoil_spring = Vector3.zero
}
local dummyTrack = {
	Play = function() end,
	Stop = function() end
}
local restores = {}
local motionListener

local function wanted(toggle)
	return WeaponModifiers.Enabled and toggle.Enabled
end

local function suppressed(animator, name)
	if SprintAnimation.Enabled and name == rawget(animator, '_sprint_animation') then
		return true
	end
	if EquipAnimation.Enabled and name == rawget(animator, '_equip_animation') then
		return true
	end
	if ShootAnimation.Enabled and (name:find('Shoot', 1, true) or name == 'QuickShot') then
		return true
	end

	return ReloadAnimation.Enabled and name:find('Reload', 1, true) ~= nil
end

-- the animation still "plays", on a track that does nothing
local function animations(enable)
	if enable and not restores.Animations then
		local animator = rivals.module('ViewModelAnimator')
		local original = animator and rawget(animator, 'PlayAnimation')
		if not original then return end

		restores.Animations = rivals.patch(animator, 'PlayAnimation', function(self, name, ...)
			if type(name) == 'string' and rivals.own(rawget(self, 'ClientViewModel')) and suppressed(self, name) then
				local tracks = rawget(self, '_animation_tracks')
				local track = tracks and tracks[name]
				if track then
					tracks[name] = dummyTrack
					local success, err = pcall(original, self, name, ...)
					tracks[name] = track
					if not success then
						error(err, 0)
					end
					return
				end
			end

			return original(self, name, ...)
		end)
	elseif not enable and restores.Animations then
		restores.Animations()
		restores.Animations = nil
	end
end

local function motion(enable)
	if enable and not motionListener then
		motionListener = rivals.viewmodel(function(viewmodel)
			for name, value in springs do
				local spring = rawget(viewmodel, name)
				if spring then
					rawset(spring, 'Value', value)
				end
			end
		end)
	elseif not enable and motionListener then
		motionListener()
		motionListener = nil

		local viewmodel = rivals.Viewmodel
		if viewmodel then
			for name in springs do
				local spring = rawget(viewmodel, name)
				if spring then
					rawset(spring, 'Value', nil)
				end
			end
		end
	end
end

local function cameraShake(enable)
	if enable and not restores.Shake then
		local controller = rivals.module('CameraController')
		local metatable = controller and getmetatable(controller)
		local prototype = metatable and rawget(metatable, '__index')
		if type(prototype) ~= 'table' or not rawget(prototype, 'Shake') or not rawget(prototype, 'ShakeOnce') then return end

		local first = rivals.patch(prototype, 'Shake', function() end)
		local second = rivals.patch(prototype, 'ShakeOnce', function() end)
		restores.Shake = function()
			first()
			second()
		end
	elseif not enable and restores.Shake then
		restores.Shake()
		restores.Shake = nil
	end
end

-- the sway of the camera thinks you are in third person
local function cameraSway(enable)
	if enable and not restores.Sway then
		local controller = rivals.module('CameraController')
		local fighter = rivals.module('ClientFighter')
		local metatable = fighter and getmetatable(fighter)
		local method
		for _, holder in {fighter, metatable and rawget(metatable, '__index')} do
			if type(holder) == 'table' and type(rawget(holder, 'GetCameraSway')) == 'function' then
				method = rawget(holder, 'GetCameraSway')
			end
		end
		if not (method and controller) then return end

		for _, upvalue in debug.getupvalues(method) do
			if type(upvalue) == 'table' then
				for key, value in upvalue do
					if value == controller then
						upvalue[key] = setmetatable({
							GetPublicState = function()
								return 'ThirdPerson'
							end
						}, {__index = value})
						restores.Sway = function()
							upvalue[key] = value
						end
						return
					end
				end
			end
		end
	elseif not enable and restores.Sway then
		restores.Sway()
		restores.Sway = nil
	end
end

local function muzzleFlash(enable)
	if enable and not restores.Muzzle then
		local class = rivals.module('ClientViewModel')
		local method = class and rawget(class, 'MuzzleFlash')
		local original = method and debug.getupvalue(method, 2)
		if not original then return end

		debug.setupvalue(method, 2, {PlayParticles = function() end})
		restores.Muzzle = function()
			debug.setupvalue(method, 2, original)
		end
	elseif not enable and restores.Muzzle then
		restores.Muzzle()
		restores.Muzzle = nil
	end
end

-- Gun._LocalTracers draws the tracers through a constant, which is sent to a function that does nothing
local function gameTracers(enable)
	if enable and not restores.Tracers then
		local gun = rivals.module('Gun')
		local method = gun and rawget(gun, '_LocalTracers')
		if not method then return end

		for index, constant in debug.getconstants(method) do
			if constant == '_Tracers' then
				local removeDummy = rivals.patch(gun, '_Tracers\0Atlantic', function() end)
				debug.setconstant(method, index, '_Tracers\0Atlantic')
				restores.Tracers = function()
					debug.setconstant(method, index, '_Tracers')
					removeDummy()
				end
				return
			end
		end
	elseif not enable and restores.Tracers then
		restores.Tracers()
		restores.Tracers = nil
	end
end

local function sync()
	task.spawn(function()
		animations(WeaponModifiers.Enabled and (ShootAnimation.Enabled or SprintAnimation.Enabled or EquipAnimation.Enabled or ReloadAnimation.Enabled))
		motion(wanted(NoMotion))
		cameraShake(wanted(CameraShake))
		cameraSway(wanted(CameraSway))
		muzzleFlash(wanted(MuzzleFlash))
		gameTracers(wanted(GameTracers))
	end)
end

WeaponModifiers = vape.Categories.Render:CreateModule({
	Name = 'WeaponModifiers',
	Function = sync,
	Tooltip = 'Removes animations, bobbing, shake and effects of your weapon'
})
ShootAnimation = WeaponModifiers:CreateToggle({Name = 'Hide shoot animation', Function = sync})
SprintAnimation = WeaponModifiers:CreateToggle({Name = 'Hide sprint animation', Function = sync})
EquipAnimation = WeaponModifiers:CreateToggle({Name = 'Hide equip animation', Function = sync})
ReloadAnimation = WeaponModifiers:CreateToggle({Name = 'Hide reload animation', Function = sync})
NoMotion = WeaponModifiers:CreateToggle({Name = 'Remove weapon motion', Function = sync, Tooltip = 'No bobbing, recoil or sway of the weapon'})
CameraShake = WeaponModifiers:CreateToggle({Name = 'Remove camera shake', Function = sync})
CameraSway = WeaponModifiers:CreateToggle({Name = 'Remove camera sway', Function = sync})
MuzzleFlash = WeaponModifiers:CreateToggle({Name = 'Hide muzzle flash', Function = sync})
GameTracers = WeaponModifiers:CreateToggle({Name = 'Hide game tracers', Function = sync, Tooltip = 'The tracers of the game, not the ones of BulletTracers'})
