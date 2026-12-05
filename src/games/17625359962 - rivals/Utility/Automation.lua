-- Automation: queue, respawn, map votes, weapon bans, loadouts, drops, tripmines and the detection of hackers and moderators.
local players = cloneref(game:GetService('Players'))
local httpService = cloneref(game:GetService('HttpService'))

local function waitList(getter)
	local value = rivals.waitFor(function()
		local list = getter()
		return type(list) == 'table' and next(list) and list
	end, 3)

	-- the wait may have cost the thread its permissions
	if vape.ThreadFix then
		setthreadidentity(8)
	end

	return value or {}
end

local weapons = waitList(function()
	local library = rivals.module('ItemLibrary')
	local list = {}
	for name in rawget(library or {}, 'Items') or {} do
		if name ~= 'MISSING_WEAPON' then
			table.insert(list, name)
		end
	end
	table.sort(list)

	return list
end)
local maps = waitList(function()
	local library = rivals.module('DuelLibrary')
	return library and rawget(library, 'MapOrder') and table.clone(rawget(library, 'MapOrder'))
end)

-- the duel the local player is in, and the player in it
local function localDuel()
	local controller = rivals.module('DuelController')
	local objects = controller and rawget(controller, 'Objects')
	if type(objects) ~= 'table' then return end

	for _, duel in objects do
		local dueler
		local byPlayer = type(duel) == 'table' and rawget(duel, '_duelers_by_player')
		if type(byPlayer) == 'table' then
			dueler = byPlayer[lplr]
		end
		if not dueler and type(duel) == 'table' and type(rawget(duel, 'Duelers')) == 'table' then
			for _, candidate in rawget(duel, 'Duelers') do
				if type(candidate) == 'table' and rawget(candidate, 'Player') == lplr then
					dueler = candidate
					break
				end
			end
		end
		if dueler then
			return duel, dueler
		end
	end
end

local function teamOf(dueler)
	local success, value = pcall(function()
		return dueler:Get('TeamID')
	end)
	if success and value ~= nil then
		return value
	end

	local data = rawget(dueler, 'Data')
	return type(data) == 'table' and data.TeamID or nil
end

local function accountData(key)
	local controller = rivals.module('PlayerDataController')
	local success, value = pcall(function()
		local current = controller.CurrentData
		return current:Get(key)
	end)

	return success and value or nil
end

local function remote(path)
	return rivals.find(replicatedStorage, 'Remotes/' .. path)
end

-- queue --

local AutoQueue
local QueueList
local pendingQueue = 0

local function queueNames()
	local names = {}
	local constants = rivals.module('CONSTANTS')
	local library = rivals.module('DuelLibrary')
	local serverTime = rivals.find(replicatedStorage, 'Modules/ServerOsTime')
	serverTime = serverTime and rivals.require(serverTime)

	local success, now = pcall(function()
		return serverTime:Get()
	end)
	local queues = library and rawget(library, 'MatchmakingQueues') or {}
	for _, name in rawget(constants or {}, 'MatchmakingQueueOrder') or {} do
		local queue = queues[name]
		local release = queue and rawget(queue, 'TerminalsReleaseTime')
		-- a queue that is not released yet stays out of the list
		if queue and (not (success and release) or release <= now) then
			table.insert(names, name)
		end
	end
	for _, name in rawget(constants or {}, 'ArcadeModeOrder') or {} do
		table.insert(names, name)
	end

	return #names > 0 and names or {'None'}
end

local function matchmakingInterface()
	local gui = lplr:FindFirstChildOfClass('PlayerGui')
	local object = gui and gui:FindFirstChild('Matchmaking', true)
	return object and object:IsA('ModuleScript') and rivals.require(object) or nil
end

local function queueStep()
	if accountData('IsInDuel') then return end

	local name = QueueList.Value
	local controller = rivals.module('MatchmakingController')
	local interface = matchmakingInterface()
	local library = rivals.module('DuelLibrary')
	local arcade = library and rawget(library, 'ArcadeModes')
	arcade = arcade and arcade[name]
	local current = interface and rawget(interface, '_current_queue_name')
	if not controller then return end

	if arcade then
		if game.PlaceId == arcade.PlaceID or os.clock() < pendingQueue then return end
		if current ~= nil then
			pcall(controller.LeaveQueue, controller)
			return
		end

		pendingQueue = os.clock() + 5
		local arcadeController = rivals.module('ArcadeController')
		if arcadeController then
			pcall(arcadeController.ToArcadeServer, arcadeController, name)
		end
	elseif current ~= nil then
		if current ~= name then
			pcall(controller.LeaveQueue, controller)
		end
	elseif os.clock() > pendingQueue then
		pendingQueue = os.clock() + 1
		pcall(controller.QueueInto, controller, name)
	end
end

AutoQueue = vape.Categories.Utility:CreateModule({
	Name = 'AutoQueue',
	Function = function(callback)
		if callback then
			pendingQueue = 0
			task.spawn(function()
				while AutoQueue.Enabled do
					queueStep()
					task.wait(2)
				end
			end)
		end
	end,
	Tooltip = 'Joins the queue you pick again after every match'
})
QueueList = AutoQueue:CreateDropdown({
	Name = 'Queue',
	List = queueNames(),
	Function = function()
		pendingQueue = 0
	end
})

-- respawn --

local AutoRespawn
AutoRespawn = vape.Categories.Utility:CreateModule({
	Name = 'AutoRespawn',
	Function = function(callback)
		if callback then
			AutoRespawn:Clean(rivals.packet('RespawnNowAnimation', function(packet)
				if packet.Args[1] ~= lplr then return end

				local respawn = remote('Duels/RespawnNow')
				for _ = 1, 5 do
					respawn:FireServer()
					task.wait(0.1)
				end
			end))
		end
	end,
	Tooltip = 'Respawns by itself as soon as the game allows it'
})

-- votes and bans --

local AutoMapVote
local AutoWeaponBan
local MapChoices
local FirstBans
local SecondBans
local lastVote = {}

local function choiceControls(list)
	local controls = {}
	for _, name in list do
		table.insert(controls, {name, 'Toggle'})
	end

	return controls
end

local function chosen(section, name)
	local control = section.Controls[name]
	return control and control.Enabled
end

local function voteStep()
	local duel, dueler = localDuel()
	local data = duel and rawget(duel, 'Data')
	if type(data) ~= 'table' then return end

	local kind, options = data.VoteOptionsType, data.VoteOptions
	if type(options) ~= 'table' or next(options) == nil then return end

	local team = teamOf(dueler)
	local limit = kind == 'Weapons' and 'MaxWeaponBansPerTeam' or kind == 'Maps' and 'MaxMapBansPerTeam'
	if not (team and limit) then return end

	local used = type(data.VoteBansRemaining) == 'table' and data.VoteBansRemaining[team] or 0
	local remaining = (data[limit] or 0) - used
	if remaining <= 0 then return end

	local section
	if kind == 'Weapons' and AutoWeaponBan.Enabled then
		section = ({FirstBans, SecondBans})[2 - remaining + 1]
	elseif kind == 'Maps' and AutoMapVote.Enabled then
		section = MapChoices
	end
	if not section then return end

	for _, option in options do
		local name = type(option) == 'table' and rawget(option, 'Name')
		if name and rawget(option, 'IsBanned') == nil and chosen(section, name) then
			local key = kind .. name .. remaining
			if lastVote[key] and os.clock() - lastVote[key] < 3 then return end

			lastVote[key] = os.clock()
			remote('Duels/Vote'):FireServer(name)
			return
		end
	end
end

local function votingLoop(module)
	module:Clean(function()
		table.clear(lastVote)
	end)
	task.spawn(function()
		while module.Enabled do
			pcall(voteStep)
			task.wait(0.5)
		end
	end)
end

AutoMapVote = vape.Categories.Utility:CreateModule({
	Name = 'AutoMapVote',
	Function = function(callback)
		if callback then
			votingLoop(AutoMapVote)
		end
	end,
	Tooltip = 'Votes for the first map you picked that is still allowed'
})
MapChoices = rivals.section(AutoMapVote, 'Maps to vote for', choiceControls(maps))

AutoWeaponBan = vape.Categories.Utility:CreateModule({
	Name = 'AutoWeaponBan',
	Function = function(callback)
		if callback then
			votingLoop(AutoWeaponBan)
		end
	end,
	Tooltip = 'Bans the weapons you picked, a list for each ban of your team'
})
FirstBans = rivals.section(AutoWeaponBan, 'First ban choices', choiceControls(weapons))
SecondBans = rivals.section(AutoWeaponBan, 'Second ban choices', choiceControls(weapons))

-- loadouts --

local AutoLoadout
local PerMap
local MapPick
local Fallback
local PriorityPick
local slotDropdowns = {}
local slots = {'Primary', 'Secondary', 'Melee', 'Utility'}
local loadouts = {}
local picking = false
local loadoutFile = 'atlanticv5/profiles/rivals_loadouts.json'

pcall(function()
	if isfile and isfile(loadoutFile) then
		loadouts = httpService:JSONDecode(readfile(loadoutFile))
	end
end)

local function saveLoadouts()
	pcall(function()
		makefolder('atlanticv5/profiles')
		writefile(loadoutFile, httpService:JSONEncode(loadouts))
	end)
end

local function weaponsOfClass(class)
	local library = rivals.module('ItemLibrary')
	local list = {'Unselected'}
	for name, item in rawget(library or {}, 'Items') or {} do
		if name ~= 'MISSING_WEAPON' and item.Class == class then
			table.insert(list, name)
		end
	end
	table.sort(list, function(first, second)
		return first == 'Unselected' or (second ~= 'Unselected' and first < second)
	end)

	return list
end

local function editedLoadout(create)
	local map = PerMap.on() and MapPick.Value or 'Default'
	local priority = Fallback.on() and PriorityPick.Value or '1'
	local byMap = loadouts[map]
	if not byMap and create then
		byMap = {}
		loadouts[map] = byMap
	end
	local entry = byMap and byMap[priority]
	if not entry and create then
		entry = {}
		byMap[priority] = entry
	end

	return entry
end

local function showSlots()
	local entry = editedLoadout(false)
	for index, dropdown in slotDropdowns do
		dropdown:SetValue(entry and entry[slots[index]] or 'Unselected')
	end
end

AutoLoadout = vape.Categories.Utility:CreateModule({
	Name = 'AutoLoadout',
	Function = function(callback)
		if not callback then return end

		-- the weapon page opens when you can pick, the loadout is sent once for each opening
		local wasOpen = false
		local pages = {}
		local gui = lplr:FindFirstChildOfClass('PlayerGui')
		local function track(object)
			if object.Name:sub(1, 11) == 'PickWeapons' and (object:IsA('GuiObject') or object:IsA('ScreenGui')) then
				pages[object] = true
				object.Destroying:Once(function()
					pages[object] = nil
				end)
			end
		end
		if gui then
			for _, object in gui:GetDescendants() do
				track(object)
			end
			AutoLoadout:Clean(gui.DescendantAdded:Connect(track))
		end

		task.spawn(function()
			while AutoLoadout.Enabled do
				local open = false
				for object in pages do
					if (object:IsA('GuiObject') and object.Visible) or (object:IsA('ScreenGui') and object.Enabled) then
						open = true
						break
					end
				end

				if open and not wasOpen and not picking then
					picking = true
					task.spawn(function()
						task.wait(0.3)
						pcall(function()
							local duel = localDuel()
							local map = duel and rawget(duel, 'Map')
							map = map and map.Name
							local byMap = PerMap.on() and map and loadouts[map] or loadouts.Default
							if not byMap then return end

							local choice = {}
							if not Fallback.on() then
								for index, slot in slots do
									choice[index] = (byMap['1'] or {})[slot]
								end
							else
								-- the first loadout has the last word on every slot
								for priority = 3, 1, -1 do
									for index, slot in slots do
										choice[index] = (byMap[tostring(priority)] or {})[slot] or choice[index]
									end
								end
							end

							if choice[1] and choice[2] and choice[3] and choice[4] then
								remote('Replication/Fighter/PickWeapons'):FireServer(choice)
							end
						end)
						picking = false
					end)
				end
				wasOpen = open
				task.wait(0.5)
			end
		end)
	end,
	Tooltip = 'Picks your weapons for you when the weapon page opens'
})
PerMap = rivals.section(AutoLoadout, 'Use map-specific loadouts', {
	{'Map', 'Dropdown', {List = {'Default', table.unpack(maps)}, Function = function()
		if PerMap then
			showSlots()
		end
	end}}
})
MapPick = PerMap.Controls.Map
Fallback = rivals.section(AutoLoadout, 'Use fallback loadouts', {
	{'Priority', 'Dropdown', {List = {'1', '2', '3'}, Function = function()
		if Fallback then
			showSlots()
		end
	end}}
})
PriorityPick = Fallback.Controls.Priority
for index, slot in slots do
	slotDropdowns[index] = AutoLoadout:CreateDropdown({
		Name = slot,
		List = weaponsOfClass(slot),
		Function = function(value)
			local entry = editedLoadout(true)
			local name = value ~= 'Unselected' and value or nil
			if entry[slot] ~= name then
				entry[slot] = name
				saveLoadouts()
			end
		end
	})
end

-- drops --

local AutoPickup
local PickupAmmo
local PickupHealth
local drops = {}

local function dropKind(drop)
	if drop:FindFirstChild('AmmoBalanced') then
		return 'Ammo'
	elseif drop:FindFirstChild('Health') then
		return 'Health'
	end
end

local function touch(part, body)
	if firetouchinterest then
		firetouchinterest(part, body, 0)
		firetouchinterest(part, body, 1)
	end
end

AutoPickup = vape.Categories.Utility:CreateModule({
	Name = 'AutoPickup',
	Function = function(callback)
		if callback then
			local function add(object)
				if object.Name == '_drop' and object:IsA('BasePart') then
					drops[object] = true
					object.Destroying:Once(function()
						drops[object] = nil
					end)
				end
			end

			for _, object in workspace:GetChildren() do
				add(object)
			end
			AutoPickup:Clean(workspace.ChildAdded:Connect(add))
			AutoPickup:Clean(function()
				table.clear(drops)
			end)

			task.spawn(function()
				while AutoPickup.Enabled do
					local character = entitylib.character
					local body = character and character.RootPart
					if body and character.Health > 0 then
						for drop in drops do
							local kind = dropKind(drop)
							if kind == 'Health' and PickupHealth.Enabled and character.Health < character.MaxHealth then
								touch(drop, body)
							elseif kind == 'Ammo' and PickupAmmo.Enabled then
								touch(drop, body)
							end
						end
					end
					task.wait(0.2)
				end
			end)
		end
	end,
	Tooltip = 'Picks up the ammo and health drops around you'
})
PickupAmmo = AutoPickup:CreateToggle({Name = 'Ammo', Default = true})
PickupHealth = AutoPickup:CreateToggle({Name = 'Health', Default = true, Tooltip = 'Only when you are hurt'})

-- subspace tripmines --

local Tripmines
local TeamTrigger
local collectionService = cloneref(game:GetService('CollectionService'))

Tripmines = vape.Categories.Utility:CreateModule({
	Name = 'SubspaceTripmines',
	Function = function(callback)
		if callback then
			local hitboxes = {}
			local function add(mine)
				local hitbox = mine:WaitForChild('Hitbox', 3)
				if hitbox then
					hitboxes[hitbox] = {PlacedBy = mine:GetAttribute('PlacedByUserID')}
					hitbox.Destroying:Once(function()
						hitboxes[hitbox] = nil
					end)
				end
			end

			for _, mine in collectionService:GetTagged('SubspaceTripmine') do
				task.spawn(add, mine)
			end
			Tripmines:Clean(collectionService:GetInstanceAddedSignal('SubspaceTripmine'):Connect(add))

			task.spawn(function()
				while Tripmines.Enabled do
					local character = entitylib.character
					local body = character and character.RootPart
					if body and character.Health > 0 then
						for hitbox, data in hitboxes do
							local placer = data.PlacedBy and players:GetPlayerByUserId(data.PlacedBy)
							local friendly = placer == lplr
							if placer and not friendly then
								for _, entity in entitylib.List do
									if entity.Player == placer then
										friendly = not entitylib.isVulnerable(entity)
										break
									end
								end
							end
							-- yours and the ones of your team only go off when asked
							if not friendly or TeamTrigger.Enabled then
								touch(hitbox, body)
							end
						end
					end
					task.wait(0.15)
				end
			end)
		end
	end,
	Tooltip = 'Sets off the tripmines around you before they surprise you'
})
TeamTrigger = Tripmines:CreateToggle({
	Name = 'Team trigger',
	Tooltip = 'Also sets off the mines of your team'
})

-- detection --

local HackerDetector
local HackerNotify
local speedTimers = {}
local lastPositions = {}
local flagged = {}

HackerDetector = vape.Categories.Utility:CreateModule({
	Name = 'HackerDetector',
	Function = function(callback)
		if callback then
			HackerDetector:Clean(runService.Heartbeat:Connect(function(delta)
				for _, entity in entitylib.List do
					local root = entity.RootPart
					local player = entity.Player
					if player and root and entity.Health > 0 and not flagged[player] then
						local last = lastPositions[player]
						lastPositions[player] = root.Position

						if last and (root.Position - last).Magnitude / delta > 200 then
							speedTimers[player] = (speedTimers[player] or 0) + delta
							-- a respawn moves a player far for one frame, a hacker keeps moving
							if speedTimers[player] > 0.25 then
								flagged[player] = true
								if HackerNotify.Enabled then
									vape:CreateNotification('HackerDetector', player.DisplayName .. ' is hacking', 8, 'warning')
								end
							end
						else
							speedTimers[player] = 0
						end
					end
				end
			end))
			HackerDetector:Clean(function()
				table.clear(speedTimers)
				table.clear(lastPositions)
				table.clear(flagged)
			end)
		end
	end,
	Tooltip = 'Warns when a player moves faster than the game allows'
})
HackerNotify = HackerDetector:CreateToggle({Name = 'Notify', Default = true})

local ModDetector
local ModResponses
local FriendResponses
local moderatorGroup = 3461453
local moderatorIds
local evacuated = false

local function fetchModerators()
	local send = request or http_request or (syn and syn.request)
	if not send then return {} end

	local ids = {}
	local success = pcall(function()
		local roles = httpService:JSONDecode(send({
			Url = 'https://groups.roblox.com/v1/groups/' .. moderatorGroup .. '/roles',
			Method = 'GET'
		}).Body).roles

		for _, role in roles do
			if role.rank >= 100 and role.memberCount > 0 then
				local cursor = ''
				repeat
					local page = httpService:JSONDecode(send({
						Url = 'https://groups.roblox.com/v1/groups/' .. moderatorGroup .. '/roles/' .. role.id .. '/users?limit=100&sortOrder=Asc' .. cursor,
						Method = 'GET'
					}).Body)
					for _, user in page.data do
						ids[user.userId] = true
					end
					cursor = page.nextPageCursor and '&cursor=' .. page.nextPageCursor or nil
				until not cursor
			end
		end
	end)

	return success and ids or {}
end

local function isModerator(player)
	local success, groups = pcall(function()
		return cloneref(game:GetService('GroupService')):GetGroupsAsync(player.UserId)
	end)
	if not success then return false end

	for _, group in groups do
		if group.Id == moderatorGroup and group.Rank >= 100 then
			return true
		end
	end

	return false
end

local function friendsOf(userId)
	local ids = {}
	pcall(function()
		local pages = players:GetFriendsAsync(userId)
		while true do
			for _, friend in pages:GetCurrentPage() do
				ids[friend.Id] = true
			end
			if pages.IsFinished then break end
			pages:AdvanceToNextPageAsync()
		end
	end)

	return ids
end

local function respond(player, section, reason)
	if section.Controls.Notify.Enabled then
		vape:CreateNotification('ModDetector', player.DisplayName .. reason, 10, 'alert')
	end

	if evacuated then return end
	if section.Controls.Kick.Enabled then
		evacuated = true
		lplr:Kick(player.DisplayName .. reason)
	elseif section.Controls['To lobby'].Enabled then
		evacuated = true
		cloneref(game:GetService('ExperienceService')):LaunchExperience({placeId = 17625359962})
	end
end

local function responseControls()
	return {
		{'Notify', 'Toggle', {Default = true}},
		{'Kick', 'Toggle', {}},
		{'To lobby', 'Toggle', {}}
	}
end

ModDetector = vape.Categories.Utility:CreateModule({
	Name = 'ModDetector',
	Function = function(callback)
		if not callback then return end

		evacuated = false
		local checked = {}
		local function classify(player)
			if player == lplr or checked[player] then return end

			checked[player] = true
			task.spawn(function()
				if isModerator(player) then
					respond(player, ModResponses, ' is a moderator')
					return
				end

				-- the friends of moderators need the list of the moderators
				if FriendResponses.Controls.Notify.Enabled or FriendResponses.Controls.Kick.Enabled or FriendResponses.Controls['To lobby'].Enabled then
					moderatorIds = moderatorIds or fetchModerators()
					for id in friendsOf(player.UserId) do
						if moderatorIds[id] then
							respond(player, FriendResponses, ' is friends with a moderator')
							return
						end
					end
				end
			end)
		end

		for _, player in players:GetPlayers() do
			classify(player)
		end
		ModDetector:Clean(players.PlayerAdded:Connect(classify))
		ModDetector:Clean(players.PlayerRemoving:Connect(function(player)
			checked[player] = nil
		end))
	end,
	Tooltip = 'Warns, leaves or goes back to the lobby when a moderator, or a friend of one, is in the match'
})
ModResponses = rivals.section(ModDetector, 'Moderator responses', responseControls())
FriendResponses = rivals.section(ModDetector, 'Mod friend responses', responseControls())
