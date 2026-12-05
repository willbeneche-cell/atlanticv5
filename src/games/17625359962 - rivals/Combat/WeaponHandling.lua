-- Weapon handling: recoil, spread, automatic fire, aim speed, cooldowns, melee range and grenade fuses.
-- Every option is its own toggle, the ones that stay off leave the weapon as the game made it.
local WeaponHandling
local sections = {}

local function percentage(label, name, low, high, default)
	return rivals.section(WeaponHandling, label, {{'Percentage', 'Slider', {Min = low, Max = high, Default = default, Suffix = '%'}}})
end

WeaponHandling = vape.Categories.Combat:CreateModule({
	Name = 'WeaponHandling',
	Function = function(callback)
		rivals.handling(callback)
	end,
	Tooltip = 'Recoil, spread, aim speed, cooldowns, melee range and grenade fuse of your weapons'
})

-- aim and fire
sections.Recoil = percentage('Reduce recoil', 'Recoil', 0, 100, 75)
sections.Spread = rivals.section(WeaponHandling, 'Remove spread', {})
sections.Automatic = rivals.section(WeaponHandling, 'Automatic fire', {})
sections.AimSpeed = percentage('Aim speed override', 'AimSpeed', 50, 500, 300)
-- cooldowns
sections.FireCooldown = percentage('Fire cooldown override', 'FireCooldown', 0, 100, 25)
sections.AimCooldown = percentage('Aim cooldown override', 'AimCooldown', 1, 100, 50)
sections.MeleeCooldown = percentage('Melee cooldown override', 'MeleeCooldown', 0, 100, 25)
sections.DashCooldown = percentage('Dash cooldown override', 'DashCooldown', 0, 100, 25)
-- melee
sections.MeleeRange = rivals.section(WeaponHandling, 'Extend melee range', {
	{'Range', 'Slider', {Min = 5, Max = 20, Default = 10}}
})
-- grenades
sections.Fuse = rivals.section(WeaponHandling, 'Fuse override', {
	{'Explode on', 'Dropdown', {List = {'Impact', 'Throw'}}},
	{'Remove fuse', 'Toggle', {}}
})

-- the fields of Info that are changed, with the way each one is made from the original
local function scale(section, factor)
	return function(original)
		if section.on() and original ~= nil then
			return original * factor(section.value('Percentage'))
		end

		return original
	end
end

local changes = {
	ShootRecoil = scale(sections.Recoil, function(value)
		return 1 - value / 100
	end),
	AimSpeed = scale(sections.AimSpeed, function(value)
		return value / 100
	end),
	ShootCooldown = scale(sections.FireCooldown, function(value)
		return value / 100
	end),
	AttackCooldown = scale(sections.MeleeCooldown, function(value)
		return value / 100
	end),
	DashCooldown = scale(sections.DashCooldown, function(value)
		return value / 100
	end),
	InputSpammingEnabled = function(original)
		if sections.Automatic.on() and type(original) == 'table' then
			local copy = table.clone(original)
			copy.StartShooting = 0
			copy.StartReloading = 0
			return copy
		end

		return original
	end
}

local originals = setmetatable({}, {__mode = 'k'})
local equipHooks = setmetatable({}, {__mode = 'k'})
local running = false

local function heldItem()
	local viewmodel = rivals.Viewmodel
	local success, item = pcall(function()
		return viewmodel and viewmodel.ClientItem
	end)

	return success and type(item) == 'table' and item or nil
end

local function infoOf(item)
	local info = item and rawget(item, 'Info')
	return type(info) == 'table' and info or nil
end

local function applyInfo(info)
	local base = originals[info]
	if not base then
		base = {}
		for field in changes do
			base[field] = {Value = rawget(info, field)}
		end
		originals[info] = base
	end

	for field, change in changes do
		local wanted = change(base[field].Value)
		if rawget(info, field) ~= wanted then
			pcall(rawset, info, field, wanted)
		end
	end
end

-- the aim cooldown is part of the equip cooldown, only StartAiming gets the shorter one
local function hookEquip(item)
	if equipHooks[item] then return end

	local oldMetatable = getmetatable(item)
	local index = oldMetatable and rawget(oldMetatable, '__index')
	if not index then return end

	local record = {OldMetatable = oldMetatable, Cooldown = rawget(item, '_equip_cooldown')}
	local aimCooldown = record.Cooldown
	equipHooks[item] = record

	setmetatable(item, {
		__index = function(_, key)
			if key == '_equip_cooldown' then
				if sections.AimCooldown.on() and debug.info(3, 'n') == 'StartAiming' then
					return aimCooldown
				end

				return record.Cooldown
			end

			if type(index) == 'function' then
				return index(item, key)
			end

			return index[key]
		end,
		__newindex = function(self, key, value)
			if key == '_equip_cooldown' then
				local now = tick()
				aimCooldown = now + (value - now) * (sections.AimCooldown.value('Percentage') / 100)
				record.Cooldown = value
				return
			end

			rawset(self, key, value)
		end
	})
	rawset(item, '_equip_cooldown', nil)
end

local function unhookEquip()
	for item, record in equipHooks do
		setmetatable(item, record.OldMetatable)
		rawset(item, '_equip_cooldown', record.Cooldown)
	end

	table.clear(equipHooks)
end

local function decodeCFrame(data)
	if type(data) ~= 'table' then return end

	local values = {}
	for index = 0, 5 do
		values[index] = data[string.char(index)]
		if type(values[index]) ~= 'number' then return end
	end

	return CFrame.new(values[0], values[1], values[2]) * CFrame.fromOrientation(values[3], values[4], values[5])
end

local function encodeCFrame(cframe)
	local x, y, z = cframe:ToOrientation()

	return {
		['\0'] = cframe.X, ['\1'] = cframe.Y, ['\2'] = cframe.Z,
		['\3'] = x, ['\4'] = y, ['\5'] = z
	}
end

local function closestEnemy(position, range)
	local closest, distance = nil, range
	for _, entity in entitylib.List do
		if entity.Targetable and entity.Health > 0 and entity.RootPart and entitylib.isVulnerable(entity) then
			local away = (entity.RootPart.Position - position).Magnitude
			if away < distance then
				closest, distance = entity.RootPart, away
			end
		end
	end

	return closest
end

-- how long a thrown grenade takes to reach what it is aimed at
local function impactFuse(visual)
	local last = rawget(visual, '_last_args')
	local step = last and last[4] or 0.05
	local sphere = rawget(visual, '_impact_sphere')
	local segments = rawget(visual, '_segments')
	if not (sphere and segments) then return end

	for index, segment in segments do
		if segment.CFrame == sphere.CFrame then
			return (index - 2) * step
		end
	end
end

local trajectory
local fuseConstant

local function removeFuse(enable)
	local throwable = rivals.module('Throwable')
	local method = throwable and rawget(throwable, '_StartThrow')
	if not method then return end

	if enable and not fuseConstant then
		for index, constant in debug.getconstants(method) do
			if constant == '_cook_detonate_delay' then
				debug.setconstant(method, index, '\0')
				fuseConstant = function()
					debug.setconstant(method, index, '_cook_detonate_delay')
				end
				return
			end
		end
	elseif not enable and fuseConstant then
		fuseConstant()
		fuseConstant = nil
	end
end

local function handleInput(packet)
	local item = heldItem()
	local kind = item and rawget(item, '__type')
	local args = packet.Args
	if type(args) ~= 'table' then return end

	if packet.Type == 'StartShooting' and kind == 'Gun' and sections.Spread.on() then
		args['\2'] = true
	end

	if (packet.Type == 'StartShooting' or packet.Type == 'StartAiming') and kind == 'Melee' and sections.MeleeRange.on() then
		local aim = args['\1']
		local origin = type(aim) == 'table' and decodeCFrame(aim['\0'])
		local target = origin and closestEnemy(origin.Position, sections.MeleeRange.value('Range'))
		if target then
			local cframe = encodeCFrame(CFrame.new(target.Position) * CFrame.fromOrientation(-math.pi / 2, 0, 0))
			aim['\0'] = cframe
			aim['\1'] = table.clone(cframe)
		end
	end

	if kind == 'Throwable' and sections.Fuse.on() and type(rawget(item, 'Info')) == 'table' and rawget(item, 'Info').CanCook then
		if packet.Type == 'StartShooting' or packet.Type == 'StartAiming' then
			trajectory = rawget(item, '_trajectory_visual')
			if sections.Fuse.Controls['Remove fuse'].Enabled then
				rawset(item, '_cook_detonate_delay', nil)
			end
		elseif packet.Type == 'FinishShooting' or packet.Type == 'FinishAiming' then
			if sections.Fuse.value('Explode on') == 'Throw' then
				args['\3'] = 0
			else
				args['\3'] = trajectory and impactFuse(trajectory) or args['\3']
			end
			trajectory = nil
		end
	end
end

function rivals.handling(enable)
	if enable and not running then
		running = true
		local stopInput = rivals.input(handleInput)
		local stopViewmodel = rivals.viewmodel(function()
			local item = heldItem()
			local info = infoOf(item)
			if info then
				applyInfo(info)
			end
			if item and sections.AimCooldown.on() then
				hookEquip(item)
			elseif item and equipHooks[item] and not sections.AimCooldown.on() then
				unhookEquip()
			end
		end)

		WeaponHandling:Clean(function()
			running = false
			stopInput()
			stopViewmodel()
			unhookEquip()
			removeFuse(false)
			for info, base in originals do
				for field, original in base do
					pcall(rawset, info, field, original.Value)
				end
			end
			table.clear(originals)
		end)
		WeaponHandling:Clean(runService.Heartbeat:Connect(function()
			removeFuse(sections.Fuse.on() and sections.Fuse.Controls['Remove fuse'].Enabled)
		end))
	end
end
