do
	local vapeAssets = {
		['atlanticv5/assets/new/add.png'] = 'rbxassetid://121642387707174',
		['atlanticv5/assets/new/aim.png'] = 'rbxassetid://122207028123421',
		['atlanticv5/assets/new/allowedicon.png'] = 'rbxassetid://112336790299036',
		['atlanticv5/assets/new/allowediconmini.png'] = 'rbxassetid://90142384730147',
		['atlanticv5/assets/new/back.png'] = 'rbxassetid://80523803497740',
		['atlanticv5/assets/new/backmini.png'] = 'rbxassetid://85859225495272',
		['atlanticv5/assets/new/bind.png'] = 'rbxassetid://81399857677684',
		['atlanticv5/assets/new/bindbkg.png'] = 'rbxassetid://101996225428926',
		['atlanticv5/assets/new/blatant.png'] = 'rbxassetid://126929923309265',
		['atlanticv5/assets/new/blur.png'] = 'rbxassetid://79246816170155',
		['atlanticv5/assets/new/blurnoti.png'] = 'rbxassetid://124705876663719',
		['atlanticv5/assets/new/close.png'] = 'rbxassetid://121816018671466',
		['atlanticv5/assets/new/closemini.png'] = 'rbxassetid://108320409341289',
		['atlanticv5/assets/new/closetiny.png'] = 'rbxassetid://71393233149714',
		['atlanticv5/assets/new/colorpreview.png'] = 'rbxassetid://140438628568318',
		['atlanticv5/assets/new/combat.png'] = 'rbxassetid://94762732349053',
		['atlanticv5/assets/new/customtheme.png'] = 'rbxassetid://91756736022800',
		['atlanticv5/assets/new/discord.png'] = 'rbxassetid://99871463341003',
		['atlanticv5/assets/new/downexpand.png'] = 'rbxassetid://94197751291504',
		['atlanticv5/assets/new/downexpandslider.png'] = 'rbxassetid://90289944682645',
		['atlanticv5/assets/new/edit.png'] = 'rbxassetid://105801951237137',
		['atlanticv5/assets/new/editlarge.png'] = 'rbxassetid://119233876755282',
		['atlanticv5/assets/new/expandarrow.png'] = 'rbxassetid://86360332526471',
		['atlanticv5/assets/new/friends.png'] = 'rbxassetid://92957214042038',
		['atlanticv5/assets/new/inventory.png'] = 'rbxassetid://93264756888499',
		['atlanticv5/assets/new/legit_mode_icon.png'] = 'rbxassetid://102858626075156',
		['atlanticv5/assets/new/legit_switch.png'] = 'rbxassetid://127508881124779',
		['atlanticv5/assets/new/min.png'] = 'rbxassetid://82175054487146',
		['atlanticv5/assets/new/noti_alert.png'] = 'rbxassetid://82356478726846',
		['atlanticv5/assets/new/noti_info.png'] = 'rbxassetid://102614825645099',
		['atlanticv5/assets/new/noti_warning.png'] = 'rbxassetid://119631730212167',
		['atlanticv5/assets/new/notification.png'] = 'rbxassetid://90300780458781',
		['atlanticv5/assets/new/npcs.png'] = 'rbxassetid://104434365485227',
		['atlanticv5/assets/new/overlaydots.png'] = 'rbxassetid://78012624671930',
		['atlanticv5/assets/new/overlays.png'] = 'rbxassetid://136535637407545',
		['atlanticv5/assets/new/overlayslarge.png'] = 'rbxassetid://127574141208160',
		['atlanticv5/assets/new/pin.png'] = 'rbxassetid://92459145800579',
		['atlanticv5/assets/new/players.png'] = 'rbxassetid://105137446428129',
		['atlanticv5/assets/new/profiles.png'] = 'rbxassetid://126051451865127',
		['atlanticv5/assets/new/radar.png'] = 'rbxassetid://97983828696086',
		['atlanticv5/assets/new/rainbow_1.png'] = 'rbxassetid://101329996188554',
		['atlanticv5/assets/new/rainbow_2.png'] = 'rbxassetid://72739074644654',
		['atlanticv5/assets/new/rainbow_3.png'] = 'rbxassetid://100716555253397',
		['atlanticv5/assets/new/rainbow_4.png'] = 'rbxassetid://133424174227092',
		['atlanticv5/assets/new/range.png'] = 'rbxassetid://107794917650053',
		['atlanticv5/assets/new/rangeindicator.png'] = 'rbxassetid://107038094175283',
		['atlanticv5/assets/new/render.png'] = 'rbxassetid://125472576898654',
		['atlanticv5/assets/new/search.png'] = 'rbxassetid://115611852955611',
		['atlanticv5/assets/new/settingdots.png'] = 'rbxassetid://130896840048276',
		['atlanticv5/assets/new/settings.png'] = 'rbxassetid://73820177347303',
		['atlanticv5/assets/new/settingsmini.png'] = 'rbxassetid://115732118290997',
		['atlanticv5/assets/new/targetinfo.png'] = 'rbxassetid://121604266095276',
		['atlanticv5/assets/new/textgui.png'] = 'rbxassetid://99438663817412',
		['atlanticv5/assets/new/theme.png'] = 'rbxassetid://111525258317113',
		['atlanticv5/assets/new/utility.png'] = 'rbxassetid://108303206513893',
		['atlanticv5/assets/new/vape.png'] = 'rbxassetid://92153855792786',
		['atlanticv5/assets/new/vapelogo.png'] = 'rbxassetid://126205920310261',
		['atlanticv5/assets/new/vapelogomini.png'] = 'rbxassetid://109041903452149',
		['atlanticv5/assets/new/v4.png'] = 'rbxassetid://102549752760489',
		['atlanticv5/assets/new/v4mini.png'] = 'rbxassetid://115213099001611',
		['atlanticv5/assets/new/world.png'] = 'rbxassetid://118917453153459'
	}

	local function createDownloader(text)
		if vape.Loaded ~= true then
			local downloader = vape.Downloader
			if not downloader then
				downloader = Instance.new('TextLabel')
				downloader.BackgroundTransparency = 1
				downloader.FontFace = uipallet.Font
				downloader.Size = UDim2.new(1, 0, 0, 40)
				downloader.TextColor3 = Color3.new(1, 1, 1)
				downloader.TextSize = 20
				downloader.TextStrokeTransparency = 0
				downloader.Parent = vape.gui
				vape.Downloader = downloader
			end

			downloader.Text = 'Downloading '..text
		end
	end

	local function isCached(path)
		if not isfile(path) then return false end
		local success, data = pcall(readfile, path)
		return success and type(data) == 'string' and #data > 0
	end

	local function downloadFile(path, callback)
		if not isCached(path) then
			createDownloader(path)

			local success, data = pcall(function()
				return game:HttpGet('https://raw.githubusercontent.com/willbeneche-cell/atlanticv5/'..readfile('atlanticv5/profiles/commit.txt')..'/dist/'..select(1, path:gsub('atlanticv5/', '')), true)
			end)

			if not success or type(data) ~= 'string' or data == '404: Not Found' then
				error(data)
			end

			-- Never cache an error page as if it were an image, it would make the
			-- asset fail forever since cached files are not downloaded again.
			-- Kept free of pattern anchors and escape sequences on purpose, the
			-- bundler mangles them when it copies the sources.
			local pngSignature = string.char(137)..'PNG'

			if path:find('%.png') and data:sub(1, #pngSignature) ~= pngSignature then
				error('Failed to download '..path)
			end

			if path:find('.lua') then
				data = '--This watermark is used to delete the file if its cached, remove it to make the file persist after vape updates.\n'..data
			end

			writefile(path, data)
		end

		return (callback or readfile)(path)
	end

	getvapeasset = not inputService.TouchEnabled and getcustomasset and function(path)
		local success, asset = pcall(downloadFile, path, getcustomasset)
		if success and type(asset) == 'string' and asset ~= '' then
			return asset
		end

		return ''
	end or function(path)
		return vapeAssets[path] or ''
	end
end