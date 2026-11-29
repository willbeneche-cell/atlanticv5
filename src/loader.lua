local isfile = isfile or function(file)
	local suc, res = pcall(function()
		return readfile(file)
	end)
	return suc and res ~= nil and res ~= ''
end
local delfile = delfile or function(file)
	writefile(file, '')
end

local repo = 'willbeneche-cell/atlanticv5'
local branch = 'main'
local buildFolder = 'dist'
local assetVersion = '2'

local function currentCommit()
	local success, data = pcall(readfile, 'newvape/profiles/commit.txt')
	if success and type(data) == 'string' and #data >= 7 then
		return (data:gsub('%s+', ''))
	end

	return branch
end

local function compiledUrl(path)
	return 'https://raw.githubusercontent.com/'..repo..'/'..currentCommit()..'/'..buildFolder..'/'..select(1, path:gsub('newvape/', ''))
end

local function fetchCommit()
	local success, body = pcall(function()
		return game:HttpGet('https://api.github.com/repos/'..repo..'/commits/'..branch, true)
	end)

	if success and type(body) == 'string' then
		local sha = body:match('"sha"%s*:%s*"(%x+)"')
		if sha and #sha == 40 then
			return sha
		end
	end

	return branch
end

local function downloadFile(path, func)
	if not isfile(path) then
		local suc, res = pcall(function()
			return game:HttpGet(compiledUrl(path), true)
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

local function wipeFolder(path)
	if not isfolder(path) then return end
	for _, file in listfiles(path) do
		if file:find('loader') then continue end
		if isfile(file) and select(1, readfile(file):find('--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.')) == 1 then
			delfile(file)
		end
	end
end

for _, folder in {'newvape', 'newvape/games', 'newvape/profiles', 'newvape/assets', 'newvape/libraries', 'newvape/guis'} do
	if not isfolder(folder) then
		makefolder(folder)
	end
end

if not shared.VapeDeveloper then
	local commit = fetchCommit()

	if commit == branch or (isfile('newvape/profiles/commit.txt') and (readfile('newvape/profiles/commit.txt'):gsub('%s+', '')) or '') ~= commit then
		wipeFolder('newvape')
		wipeFolder('newvape/games')
		wipeFolder('newvape/guis')
		wipeFolder('newvape/libraries')
	end

	if (isfile('newvape/profiles/asset.txt') and readfile('newvape/profiles/asset.txt') or '') ~= assetVersion then
		wipeFolder('newvape/assets')
	end

	writefile('newvape/profiles/asset.txt', assetVersion)
	writefile('newvape/profiles/commit.txt', commit)
end

return loadstring(downloadFile('newvape/main.lua'), 'main')()