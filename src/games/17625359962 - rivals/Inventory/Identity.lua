-- Identity spoofing: the presented platform, then what the game and the other players see of you (and what you see of them).
local players = cloneref(game:GetService('Players'))

local LocalSpoofer
local OtherSpoofer
local DeviceSpoof
local PlatformList
local localFields = {}
local otherFields = {}
local engineStop

-- fields --

local function read(fields, name)
	local section = fields and fields[name]
	if not (section and section.on()) then return end

	local control = section.Controls.Value
	if control then
		return control.Value
	end

	return true
end

local function number(fields, name)
	local value = read(fields, name)
	return value and tonumber(value) or nil
end

local function text(fields, name)
	local value = read(fields, name)
	return type(value) == 'string' and value ~= '' and value or nil
end

local function addText(module, fields, name, label, default)
	fields[name] = rivals.section(module, label, {{'Value', 'TextBox', {Default = default}}})
end

local function addChoice(module, fields, name, label, list)
	fields[name] = rivals.section(module, label, {{'Value', 'Dropdown', {List = list}}})
end

local function addFlag(module, fields, name, label)
	fields[name] = rivals.section(module, label, {})
end

local function buildFields(module, fields, own)
	addText(module, fields, 'Name', 'Name', own and 'Atlantic' or '')
	addText(module, fields, 'DisplayName', 'Display name', own and 'Atlantic' or '')
	addText(module, fields, 'Avatar', 'Avatar (user id)', '20349956')
	if own then
		addChoice(module, fields, 'Ping', 'Ping', {'Low', 'Medium', 'High'})
		addText(module, fields, 'Keys', 'Keys', '999')
		addText(module, fields, 'EventCurrency', 'Event currency', '9999')
	end
	addText(module, fields, 'Winstreak', 'Win streak', '999')
	addText(module, fields, 'Level', 'Level', '999')
	addText(module, fields, 'CasualWins', 'Casual wins', '99999')
	addText(module, fields, 'RankedWins', 'Ranked wins', '9999')
	addText(module, fields, 'CasualWinPercent', 'Casual win rate (%)', '100')
	addText(module, fields, 'RankedWinPercent', 'Ranked win rate (%)', '100')
	addText(module, fields, 'RankedElo', 'Ranked ELO', '3600')
	addText(module, fields, 'LeaderboardRank', 'Leaderboard rank', own and '1' or '200')
	addText(module, fields, 'FavoriteMap', 'Favorite map', 'Arena')
	addText(module, fields, 'NametagStatus', 'Nametag status', 'Prime')
	addFlag(module, fields, 'Influencer', 'Influencer')
	addFlag(module, fields, 'RobloxEmployee', 'Roblox employee')
	addFlag(module, fields, 'StaffRank', 'Staff rank')
end

local function scopeOf(player)
	if player == lplr then
		return LocalSpoofer.Enabled and localFields or nil
	end

	return OtherSpoofer.Enabled and otherFields or nil
end

local function playerOf(key)
	for _, player in players:GetPlayers() do
		if player == key or tostring(player.UserId) == tostring(key) or player.Name == key then
			return player
		end
	end
end

-- the engine --

local function startEngine()
	local cleanups = {}
	local saved = setmetatable({}, {__mode = 'k'})
	local touched = {}
	local connections = {}
	local hooks = {}
	local lastSignature
	local avatars = {}
	local alive = true

	local function clean(callback)
		table.insert(cleanups, callback)
	end

	-- attributes and values of the players: set again whenever the game writes them
	local function hold(instance, kind, name, value)
		local store = saved[instance]
		if not store then
			store = {}
			saved[instance] = store
		end

		local key = kind .. name
		local entry = store[key]
		local function get()
			if kind == 'attribute' then
				return instance:GetAttribute(name)
			end

			return instance.Value
		end
		local function set(newValue)
			if kind == 'attribute' then
				instance:SetAttribute(name, newValue)
			else
				instance.Value = newValue
			end
		end

		if value == nil then
			if entry then
				store[key] = nil
				pcall(set, entry.Original)
			end
			return
		end

		if not entry then
			entry = {Original = get(), Set = set}
			store[key] = entry
		end
		if get() ~= value then
			pcall(set, value)
		end
	end

	local function applyPlayers()
		for _, player in players:GetPlayers() do
			local fields = scopeOf(player)
			local flag = function(name)
				return fields and fields[name] and fields[name].on() and true or nil
			end

			hold(player, 'attribute', 'StatisticDuelsWinStreak', number(fields, 'Winstreak'))
			hold(player, 'attribute', 'Level', number(fields, 'Level'))
			hold(player, 'attribute', 'DisplayELO', number(fields, 'RankedElo'))
			hold(player, 'attribute', 'PlayerStatus', text(fields, 'NametagStatus'))
			hold(player, 'attribute', 'IsInfluencer', flag('Influencer'))
			hold(player, 'attribute', 'IsRobloxEmployee', flag('RobloxEmployee'))
			hold(player, 'attribute', 'GroupRank', flag('StaffRank') and 255 or nil)

			local leaderstats = player:FindFirstChild('CustomLeaderstats')
			local elo = leaderstats and leaderstats:FindFirstChild('Current ELO')
			if elo then
				hold(elo, 'value', '', number(fields, 'RankedElo'))
			end
		end
	end

	-- names and pictures on the screens of the game --
	local function replace(content, from, to)
		if from == '' or from == to or not content:find(from, 1, true) then
			return content
		end

		return (content:gsub(from:gsub('%p', '%%%0'), (to:gsub('%%', '%%%%'))))
	end

	local function spoofText(content)
		for _, player in players:GetPlayers() do
			local fields = scopeOf(player)
			local display, name = text(fields, 'DisplayName'), text(fields, 'Name')
			if display then
				content = replace(content, player.DisplayName, display)
			end
			if name then
				content = replace(content, player.Name, name)
			end
		end

		return content
	end

	local function spoofImage(image)
		for _, player in players:GetPlayers() do
			local avatar = number(scopeOf(player), 'Avatar')
			if avatar then
				image = replace(image, tostring(player.UserId), tostring(math.floor(avatar)))
			end
		end

		return image
	end

	local function propertyOf(object)
		if object:IsA('TextLabel') or object:IsA('TextButton') then
			return 'Text', spoofText
		elseif object:IsA('ImageLabel') or object:IsA('ImageButton') then
			return 'Image', spoofImage
		end
	end

	-- what was written is remembered, to give it back
	local function fix(object)
		local property, spoof = propertyOf(object)
		if not property then return end

		local current = object[property]
		local changed = spoof(current)
		if changed ~= current then
			touched[object] = {Property = property, Original = current, Applied = changed}
			object[property] = changed
		end
	end

	local function watch(object)
		local property = propertyOf(object)
		if not property then return end

		fix(object)
		table.insert(connections, object:GetPropertyChangedSignal(property):Connect(function()
			fix(object)
		end))
	end

	local function watchTree(root)
		watch(root)
		for _, object in root:GetDescendants() do
			watch(object)
		end
		table.insert(connections, root.DescendantAdded:Connect(watch))
	end

	local function rescan()
		for object, entry in touched do
			if object.Parent and object[entry.Property] == entry.Applied then
				object[entry.Property] = entry.Original
			end
		end

		table.clear(touched)
		if not alive then return end

		for _, object in (lplr:FindFirstChildOfClass('PlayerGui') or lplr):GetDescendants() do
			fix(object)
		end
		for _, player in players:GetPlayers() do
			if player.Character then
				for _, object in player.Character:GetDescendants() do
					fix(object)
				end
			end
		end
	end

	local function signature()
		local parts = {}
		for _, player in players:GetPlayers() do
			local fields = scopeOf(player)
			table.insert(parts, table.concat({
				player.Name,
				tostring(text(fields, 'Name')),
				tostring(text(fields, 'DisplayName')),
				tostring(number(fields, 'Avatar'))
			}, '|'))
		end

		return table.concat(parts, ';')
	end

	task.spawn(function()
		local gui = lplr:WaitForChild('PlayerGui', 20)
		if gui and alive then
			watchTree(gui)
		end
	end)
	for _, player in players:GetPlayers() do
		if player.Character then
			watchTree(player.Character)
		end
	end
	table.insert(connections, players.PlayerAdded:Connect(function(player)
		table.insert(connections, player.CharacterAdded:Connect(watchTree))
	end))
	for _, player in players:GetPlayers() do
		table.insert(connections, player.CharacterAdded:Connect(watchTree))
	end

	-- the look of the characters, only on this screen --
	local function applyAvatars()
		for _, player in players:GetPlayers() do
			local wanted = number(scopeOf(player), 'Avatar')
			local record = avatars[player] or {}
			avatars[player] = record

			local character = player.Character
			if character and (record.Wanted ~= wanted or (wanted and record.Character ~= character)) and not record.Busy then
				record.Wanted, record.Character, record.Busy = wanted, character, true
				task.spawn(function()
					pcall(function()
						local description = players:GetHumanoidDescriptionFromUserId(wanted and math.floor(wanted) or player.UserId)
						local humanoid = character:FindFirstChildOfClass('Humanoid')
						if humanoid and humanoid:IsDescendantOf(workspace) then
							humanoid:ApplyDescriptionReset(description)
						end
					end)
					record.Busy = false
				end)
			end
		end
	end

	-- data of the account: keys, event currency and the ELO of the season --
	local dataHook
	local dataSignature = {}

	local function seasons(inner)
		local library = rivals.module('SeasonLibrary')
		local original = inner.Seasons
		local season = library and rawget(library, 'CurrentSeason')
		local elo = number(localFields, 'RankedElo')
		if type(original) ~= 'table' or not season or not LocalSpoofer.Enabled or not elo then
			return original
		end

		local seasonName, eloName = rawget(season, 'Name'), rawget(library, 'UNIVERSAL_ELO_NAME')
		local copy = table.clone(original)
		local current = table.clone(copy[seasonName] or {})
		local performances = table.clone(current.RankedPerformances or {})
		local performance = table.clone(performances[eloName] or {})
		performance.CurrentELO = elo
		performances[eloName] = performance
		current.RankedPerformances = performances
		copy[seasonName] = current

		return copy
	end

	local function spoofedData(inner, key)
		if not LocalSpoofer.Enabled then return end

		if key == 'WeaponKeys' then
			return number(localFields, 'Keys')
		elseif key == 'EventCurrency' then
			return number(localFields, 'EventCurrency')
		elseif key == 'Seasons' then
			return seasons(inner)
		end
	end

	local function fireChanged(current, key)
		local events = rawget(current, '_value_changed_events')
		local event = events and events[key]
		local metatable = event and getmetatable(event)
		local prototype = metatable and rawget(metatable, '__index')
		local fire = type(prototype) == 'table' and rawget(prototype, 'Fire')
		if fire then
			coroutine.wrap(fire)(event)
		end
	end

	local function ensureData()
		local controller = rivals.module('PlayerDataController')
		local success, current = pcall(function()
			return controller and controller.CurrentData
		end)
		if not (success and current) then return end

		local data = rawget(current, 'Data')
		if type(data) == 'table' and not (dataHook and data == dataHook.Proxy) then
			local inner = data
			local proxy = setmetatable({}, {
				__index = function(_, key)
					local value = spoofedData(inner, key)
					if value ~= nil then
						return value
					end

					return inner[key]
				end,
				__newindex = function(_, key, value)
					inner[key] = value
				end
			})

			rawset(current, 'Data', proxy)
			dataHook = {Current = current, Proxy = proxy, Inner = inner}
		end

		if dataHook then
			for _, key in {'WeaponKeys', 'EventCurrency', 'Seasons'} do
				local value = spoofedData(dataHook.Inner, key)
				local now = value ~= nil and (type(value) == 'table' and 'table' .. tostring(number(localFields, 'RankedElo')) or tostring(value)) or false
				if dataSignature[key] ~= now then
					dataSignature[key] = now
					fireChanged(dataHook.Current, key)
				end
			end
		end
	end
	clean(function()
		if dataHook and rawget(dataHook.Current, 'Data') == dataHook.Proxy then
			rawset(dataHook.Current, 'Data', dataHook.Inner)
			for _, key in {'WeaponKeys', 'EventCurrency', 'Seasons'} do
				fireChanged(dataHook.Current, key)
			end
		end
		dataHook = nil
	end)

	-- the profile of a player is asked from the server, the answer is changed on the way --
	task.spawn(function()
		local scripts = rivals.scripts()
		local object = scripts and scripts:FindFirstChild('ViewProfile', true)
		local class = object and object:IsA('ModuleScript') and rivals.require(object)
		local holder = class and getmetatable(class)
		holder = holder and rawget(holder, '__index') or class
		local fetch = type(holder) == 'table' and rawget(holder, 'Fetch')
		if not fetch then return end

		for index, upvalue in debug.getupvalues(fetch) do
			if typeof(upvalue) == 'Instance' and upvalue:IsA('ReplicatedStorage') then
				local dummy = setmetatable({}, {
					__index = function()
						return {
							Misc = {
								RequestProfile = {
									InvokeServer = function(_, player)
										local remote = replicatedStorage.Remotes.Misc.RequestProfile
										local success, data = pcall(remote.InvokeServer, remote, player)
										if not (success and type(data) == 'table') then
											return success and data or nil
										end

										local fields = scopeOf(player)
										if not fields then return data end

										if table.isfrozen(data) then
											data = table.clone(data)
										end
										local percent = function(name)
											local value = number(fields, name)
											return value and value / 100
										end
										data.Level = number(fields, 'Level') or data.Level
										data.CasualWins = number(fields, 'CasualWins') or data.CasualWins
										data.RankedWins = number(fields, 'RankedWins') or data.RankedWins
										data.CasualWinPercent = percent('CasualWinPercent') or data.CasualWinPercent
										data.RankedWinPercent = percent('RankedWinPercent') or data.RankedWinPercent
										data.RankedCurrentELO = number(fields, 'RankedElo') or data.RankedCurrentELO
										data.FavoriteMap = text(fields, 'FavoriteMap') or data.FavoriteMap

										return data
									end
								}
							}
						}
					end
				})

				debug.setupvalue(fetch, index, dummy)
				clean(function()
					debug.setupvalue(fetch, index, upvalue)
				end)
				return
			end
		end
	end)

	-- the ping of the connection --
	task.spawn(function()
		local utility = rivals.module('Utility')
		local metatable = utility and getmetatable(utility)
		local prototype = metatable and rawget(metatable, '__index')
		local method = type(prototype) == 'table' and rawget(prototype, 'GetLocalConnectionPing')
		if not method then return end

		local ranges = {Low = {150, 160}, Medium = {60, 75}, High = {17, 25}}
		for index, upvalue in debug.getupvalues(method) do
			if typeof(upvalue) == 'Instance' and upvalue:IsA('Players') then
				debug.setupvalue(method, index, {
					LocalPlayer = {
						GetNetworkPing = function()
							local range = LocalSpoofer.Enabled and ranges[read(localFields, 'Ping') or '']
							if range then
								return math.random(range[1], range[2]) / 1000
							end

							return lplr:GetNetworkPing()
						end
					}
				})
				clean(function()
					debug.setupvalue(method, index, upvalue)
				end)
				return
			end
		end
	end)

	-- the rank on the highest ELO leaderboard --
	task.spawn(function()
		local controller = rivals.module('LeaderboardController')
		local library = rivals.module('SeasonLibrary')
		local ranking = library and rawget(library, 'GetHighestELOLeaderboardRanking')
		local metatable = controller and getmetatable(controller)
		local prototype = metatable and rawget(metatable, '__index')
		local original = type(prototype) == 'table' and rawget(prototype, 'GetRankingByUserID')
		if not (ranking and original) then return end

		local fake = 'GetRankingByUserID\0atlantic'
		for index, constant in debug.getconstants(ranking) do
			if constant == 'GetRankingByUserID' then
				debug.setconstant(ranking, index, fake)
				local restoreFake = rivals.patch(controller, fake, function(self, board, key, ...)
					if board == 'Highest ELO' and key ~= nil then
						local target = playerOf(key)
						local rank = target and number(scopeOf(target), 'LeaderboardRank')
						if rank then
							return rank
						end
					end

					return original(self, board, key, ...)
				end)
				clean(function()
					debug.setconstant(ranking, index, constant)
					restoreFake()
				end)
				break
			end
		end

		-- the own entry of the board follows the options too
		local serials = rawget(controller, 'LeaderboardSerials')
		if type(serials) == 'table' then
			local proxy = setmetatable({}, {
				__index = function(_, board)
					local entries = rawget(serials, board)
					local rank, elo = number(localFields, 'LeaderboardRank'), number(localFields, 'RankedElo')
					if board ~= 'Highest ELO' or type(entries) ~= 'table' or not LocalSpoofer.Enabled or not rank then
						return entries
					end

					local list, key = table.clone(entries.Players or {}), tostring(lplr.UserId)
					for index = #list, 1, -1 do
						if type(list[index]) == 'table' and rawget(list[index], 'key') == key then
							table.remove(list, index)
						end
					end
					table.insert(list, math.clamp(rank, 1, #list + 1), {key = key, value = elo or 0})

					local copy = table.clone(entries)
					copy.Players = list
					return copy
				end,
				__newindex = function(_, board, value)
					rawset(serials, board, value)
				end
			})
			local restoreSerials = rivals.patch(controller, 'LeaderboardSerials', proxy)
			clean(restoreSerials)
		end
	end)

	-- the loop that keeps everything in place
	local nextLoop = 0
	table.insert(connections, runService.Heartbeat:Connect(function()
		if os.clock() < nextLoop then return end
		nextLoop = os.clock() + 0.25

		applyPlayers()
		ensureData()
		applyAvatars()

		local current = signature()
		if current ~= lastSignature then
			lastSignature = current
			rescan()
		end
	end))

	return function()
		alive = false
		for _, connection in connections do
			connection:Disconnect()
		end
		for _, callback in cleanups do
			pcall(callback)
		end
		for instance, store in saved do
			for _, entry in store do
				pcall(entry.Set, entry.Original)
			end
		end

		-- the texts of the screens come back
		lastSignature = nil
		pcall(rescan)
		for player in avatars do
			avatars[player] = {Wanted = false}
			task.spawn(function()
				pcall(function()
					local humanoid = player.Character and player.Character:FindFirstChildOfClass('Humanoid')
					if humanoid then
						humanoid:ApplyDescriptionReset(players:GetHumanoidDescriptionFromUserId(player.UserId))
					end
				end)
			end)
		end
	end
end

local function refresh()
	local wanted = LocalSpoofer.Enabled or OtherSpoofer.Enabled
	if wanted and not engineStop then
		engineStop = startEngine()
	elseif not wanted and engineStop then
		local stop = engineStop
		engineStop = nil
		stop()
	end
end

LocalSpoofer = vape.Categories.Misc:CreateModule({
	Name = 'LocalSpoofer',
	Function = refresh,
	Tooltip = 'Changes how the game and the other players see you (name, level, ELO, rank, ping, keys...)'
})
buildFields(LocalSpoofer, localFields, true)

OtherSpoofer = vape.Categories.Misc:CreateModule({
	Name = 'PlayerSpoofer',
	Function = refresh,
	Tooltip = 'Changes how every other player appears to you (name, level, ELO, rank...)'
})
buildFields(OtherSpoofer, otherFields, false)

vape:Clean(function()
	if engineStop then
		local stop = engineStop
		engineStop = nil
		stop()
	end
end)

-- presented platform --

local platforms = {Desktop = 'MouseKeyboard', Mobile = 'Touch', Console = 'Gamepad', VR = 'VR'}
local replicateRestore

local function replicateControls(enable)
	local fighter = rivals.module('FighterController')
	local controls = rivals.module('ControlsController')
	local metatable = fighter and getmetatable(fighter)
	local prototype = metatable and rawget(metatable, '__index')
	local replicate = type(prototype) == 'table' and rawget(prototype, '_ReplicateControls')
	if not (replicate and controls) then return end

	if enable and not replicateRestore then
		for index, upvalue in debug.getupvalues(replicate) do
			if upvalue == controls then
				debug.setupvalue(replicate, index, setmetatable({}, {
					__index = function(_, key)
						if key == 'CurrentControls' then
							return platforms[PlatformList.Value]
						end

						return controls[key]
					end
				}))
				replicateRestore = function()
					debug.setupvalue(replicate, index, controls)
				end
				break
			end
		end
	elseif not enable and replicateRestore then
		replicateRestore()
		replicateRestore = nil
	end

	-- the server hears about it right away
	pcall(replicate, fighter)
end

DeviceSpoof = vape.Categories.Misc:CreateModule({
	Name = 'DeviceSpoof',
	Function = function(callback)
		task.spawn(replicateControls, callback)
	end,
	Tooltip = 'The platform the game thinks you play on'
})
PlatformList = DeviceSpoof:CreateDropdown({
	Name = 'Presented platform',
	List = {'Desktop', 'Mobile', 'Console', 'VR'},
	Function = function()
		if DeviceSpoof.Enabled then
			task.spawn(replicateControls, true)
		end
	end
})
