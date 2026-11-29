repeat task.wait() until game:IsLoaded()
if shared.vape then shared.vape:Uninject() end

local vape
local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then
		vape:CreateNotification('Atlantic', 'Failed to load : '..err, 30, 'alert')
	end
	return res
end
-- executors do not agree on the name of this function
local queueFunction = queue_on_teleport or queueonteleport or syn and syn.queue_on_teleport or fluxus and fluxus.queue_on_teleport
local queue_on_teleport = queueFunction or function() end
local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local cloneref = cloneref or function(obj)
	return obj
end
local playersService = cloneref(game:GetService('Players'))

local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..readfile('atlanticv5/profiles/commit.txt')..'/dist/'..select(1, path:gsub('atlanticv5/', '')), true)
		end)
		if not suc or res == '404: Not Found' then
			error(res)
		end
		if path:find('.lua') then
			res = '--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.\n'..res
		end
		writefile(path, res)
	end
	return (func or readfile)(path)
end

local function finishLoading()
	vape.Init = nil
	vape:Load()
	task.spawn(function()
		repeat
			vape:Save()
			task.wait(10)
		until not vape.Loaded
	end)

	local teleportedServers
	vape:Clean(playersService.LocalPlayer.OnTeleport:Connect(function()
		if (not teleportedServers) and (not shared.VapeIndependent) then
			teleportedServers = true
			local teleportScript = [[
				shared.vapereload = true
				if shared.VapeDeveloper then
					loadstring(readfile('atlanticv5/loader.lua'), 'loader')()
				else
					loadstring(game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..readfile('atlanticv5/profiles/commit.txt')..'/dist/loader.lua', true), 'loader')()
				end
			]]

			if shared.VapeDeveloper then
				teleportScript = 'shared.VapeDeveloper = true\n'..teleportScript
			end

			if shared.VapeCustomProfile then
				teleportScript = 'shared.VapeCustomProfile = "'..shared.VapeCustomProfile..'"\n'..teleportScript
			end

			-- queue first: a failing save must not lose the reload
			queue_on_teleport(teleportScript)
			vape:Save()
		end
	end))

	if not queueFunction then
		vape:CreateNotification('Atlantic', 'Your executor cannot reload the script after a teleport, add it to its autoexec folder', 15, 'alert')
	end

	if not shared.vapereload then
		if not vape.Categories then return end
		if vape.Settings.GUI.Options['GUI bind indicator'].Enabled then
			vape:CreateNotification('Finished Loading', vape.VapeButton and 'Press the button in the top right to open GUI' or 'Press '..table.concat(vape.GUIBind.Keys, ' + '):upper()..' to open GUI', 5)
		end
	end
end

if not isfile('atlanticv5/profiles/gui.txt') then
	writefile('atlanticv5/profiles/gui.txt', 'new')
end
local gui = 'new'--readfile('atlanticv5/profiles/gui.txt')

if not isfolder('atlanticv5/assets/'..gui) then
	makefolder('atlanticv5/assets/'..gui)
end
vape = loadstring(downloadFile('atlanticv5/guis/'..gui..'.lua'), 'gui')()
shared.vape = vape

if not shared.VapeIndependent then
	loadstring(downloadFile('atlanticv5/games/universal.lua'), 'universal')()
	-- Rivals plays its matches in other places of the same universe: same menu and same profile there
	if game.GameId == 6035872082 then
		vape.Place = 17625359962
	end
	local place = vape.Place
	if isfile('atlanticv5/games/'..place..'.lua') then
		loadstring(readfile('atlanticv5/games/'..place..'.lua'), tostring(place))(...)
	else
		if not shared.VapeDeveloper then
			local success, data = pcall(downloadFile, 'atlanticv5/games/'..place..'.lua')
			if success then
				loadstring(data, tostring(place))(...)
			end
		end
	end
	finishLoading()
else
	vape.Init = finishLoading
	return vape
end