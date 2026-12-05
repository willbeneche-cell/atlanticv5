-- The next reload is queued before anything else: a second teleport can start before this
-- load is over, and queuing at the end would then break the chain.
-- executors do not agree on the name of this function
local queueFunction = queue_on_teleport or queueonteleport or syn and syn.queue_on_teleport or fluxus and fluxus.queue_on_teleport
if queueFunction and not shared.VapeIndependent then
	local teleportScript = [[
		if shared.atlanticQueued then return end
		shared.atlanticQueued = true
		repeat task.wait() until game:IsLoaded()
		-- let the new place finish loading first (Rivals matches have their own delay)
		if game.GameId ~= 6035872082 or game.PlaceId == 17625359962 then
			task.wait(5)
		end
		local ok, enabled = pcall(readfile, 'atlanticv5/profiles/autoreload.txt')
		if not ok or enabled ~= 'true' then return end
		-- autoexec was faster: injecting a second time would stack every hook
		if shared.vape or shared.atlanticLoading then return end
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

	pcall(writefile, 'atlanticv5/profiles/autoreload.txt', 'true')
	pcall(queueFunction, teleportScript)
end

repeat task.wait() until game:IsLoaded()
-- loading the menu during a match loading screen is the suspected cause of a crash:
-- wait 6 seconds after the character appears
if not shared.vape and game.GameId == 6035872082 and game.PlaceId ~= 17625359962 then
	local players = game:GetService('Players')
	-- do not wait for the character forever
	local deadline = os.clock() + 10
	repeat
		task.wait(0.5)
	until players.LocalPlayer and players.LocalPlayer.Character or os.clock() > deadline
	task.wait(6)
	-- another copy loaded while this one was waiting
	if shared.vape then return end
end
-- autoexec and the queued reload can both fire: only one of them loads
if shared.atlanticLoading and os.clock() - shared.atlanticLoading < 30 then return end
shared.atlanticLoading = os.clock()
if shared.vape then
	shared.vape:Uninject()
	-- uninjecting just switched the queued reload off, this is only a re-run
	pcall(writefile, 'atlanticv5/profiles/autoreload.txt', 'true')
end

local vape
local compileCheck = loadstring
local loadstring = function(...)
	local res, err = loadstring(...)
	if err and vape then
		vape:CreateNotification('Atlantic', 'Failed to load : '..err, 30, 'alert')
	end
	return res
end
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
	local lua = path:find('%.lua') ~= nil
	-- a cached Lua file that does not compile is a saved error answer: fetch it again
	if not isfile(path) or lua and (readfile(path) == '' or not compileCheck(readfile(path))) then
		local suc, res = pcall(function()
			return game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..readfile('atlanticv5/profiles/commit.txt')..'/dist/'..select(1, path:gsub('atlanticv5/', '')), true)
		end)
		-- never save an HTTP error such as "404: Not Found", or anything else that is not code
		if not suc or res:match('^%d%d%d:') or lua and not compileCheck(res) then
			error('server answered: '..tostring(res):sub(1, 80), 0)
		end
		if lua then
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

	-- the reload itself was queued at the very start of this file
	if not shared.VapeIndependent then
		if queueFunction then
			-- removing the script must also cancel the reload already queued
			vape:Clean(function()
				writefile('atlanticv5/profiles/autoreload.txt', 'false')
			end)
		else
			vape:CreateNotification('Atlantic', 'Your executor cannot reload the script after a teleport, add it to its autoexec folder', 15, 'alert')
		end
	end

	vape:Clean(playersService.LocalPlayer.OnTeleport:Connect(function()
		vape:Save()
	end))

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
	local place = game.PlaceId
	-- Rivals plays its matches in other places of the same universe: same menu, same config
	if game.GameId == 6035872082 and place ~= 17625359962 then
		place = 17625359962
		vape.Place = place
		-- turning modules on by itself is the suspected cause of the crash in matches
		vape.ManualModules = true
	end

	local source
	local gameFile = 'atlanticv5/games/'..place..'.lua'
	if shared.VapeDeveloper then
		source = isfile(gameFile) and readfile(gameFile) or nil
	else
		-- also checks and repairs the cached copy
		local success, data = pcall(downloadFile, gameFile)
		source = success and data or nil
		-- most games have no file of their own, Rivals does and must say why it is missing
		if not success and place == 17625359962 then
			vape:CreateNotification('Atlantic', 'Could not download the Rivals menu, '..tostring(data), 20, 'alert')
		end
	end
	-- a broken game file must not stop the rest of the menu from loading
	local chunk = source and loadstring(source, tostring(place))
	if chunk then
		-- an error or a wait in the game file must not keep the menu from loading: it runs on its
		-- own thread, the load goes on after 30 seconds at most, and the reason is kept in error.txt
		local arguments = table.pack(...)
		local finished = false
		local thread
		task.spawn(function()
			thread = coroutine.running()
			local success, message = xpcall(chunk, function(failure)
				return debug.traceback(tostring(failure), 2)
			end, table.unpack(arguments, 1, arguments.n))
			finished = true
			if not success then
				pcall(writefile, 'atlanticv5/profiles/error.txt', message)
				warn('Atlantic: the game file stopped: '..message)
				vape:CreateNotification('Atlantic', 'The '..place..' file stopped: '..tostring(message):match('^[^\n]*'), 30, 'alert')
			end
		end)

		local deadline = os.clock() + 30
		repeat
			task.wait()
		until finished or os.clock() > deadline
		if not finished then
			local where = debug.traceback(thread)
			pcall(writefile, 'atlanticv5/profiles/error.txt', 'still running after 30 seconds\n'..where)
			vape:CreateNotification('Atlantic', 'The '..place..' file is still loading, the menu starts without waiting', 15, 'warning')
		end
	end
	finishLoading()
	shared.atlanticLoading = nil
else
	vape.Init = finishLoading
	shared.atlanticLoading = nil
	return vape
end