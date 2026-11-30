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
local queue_on_teleport = queue_on_teleport or function() end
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
		-- an HTTP error answers with text such as "404: Not Found", never save it as a file
		if not suc or res:match('^%d%d%d:') then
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

			vape:Save()
			queue_on_teleport(teleportScript)
		end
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
	-- Rivals plays its matches in other places of the same universe: same menu, but a profile of
	-- their own so that nothing switched on in the lobby starts by itself in a match
	if game.GameId == 6035872082 and place ~= 17625359962 then
		place = 17625359962
		vape.Place = '17625359962-match'
	end

	local source
	if isfile('atlanticv5/games/'..place..'.lua') then
		source = readfile('atlanticv5/games/'..place..'.lua')
	elseif not shared.VapeDeveloper then
		local success, data = pcall(downloadFile, 'atlanticv5/games/'..place..'.lua')
		source = success and data or nil
	end
	-- a broken game file must not stop the rest of the menu from loading
	local chunk = source and loadstring(source, tostring(place))
	if chunk then
		chunk(...)
	end
	finishLoading()
else
	vape.Init = finishLoading
	return vape
end