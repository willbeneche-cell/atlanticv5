-- A list of the modules that have a key, with their state. It can be dragged anywhere.
local KeybindList
local OnlyEnabled
local panel
local rows = {}
local lastSignature

local function entries()
	local list = {}
	for name, module in vape.Modules do
		local keys = module.Bind and module.Bind.Keys
		if keys and #keys > 0 and name ~= 'KeybindList' and (module.Enabled or not OnlyEnabled.Enabled) then
			table.insert(list, {Name = name, Key = table.concat(keys, '+'), Enabled = module.Enabled})
		end
	end
	table.sort(list, function(first, second)
		return first.Name < second.Name
	end)

	return list
end

local function refresh()
	local list = entries()
	local parts = {}
	for _, entry in list do
		table.insert(parts, entry.Name .. entry.Key .. tostring(entry.Enabled))
	end

	local signature = table.concat(parts, ';')
	if signature == lastSignature then return end
	lastSignature = signature

	for _, row in rows do
		row:Destroy()
	end
	table.clear(rows)

	panel.Visible = #list > 0
	local accent = accentColor()
	for index, entry in list do
		local row = make('Frame', panel, {
			BackgroundTransparency = 1,
			LayoutOrder = index,
			Size = UDim2.new(1, 0, 0, 20)
		})
		make('TextLabel', row, {
			BackgroundTransparency = 1,
			FontFace = palette.Font,
			Position = UDim2.fromOffset(8, 0),
			Size = UDim2.new(1, -60, 1, 0),
			Text = entry.Name,
			TextColor3 = entry.Enabled and accent or dark,
			TextSize = 13,
			TextXAlignment = Enum.TextXAlignment.Left
		})
		make('TextLabel', row, {
			BackgroundTransparency = 1,
			FontFace = palette.Font,
			Position = UDim2.new(1, -52, 0, 0),
			Size = UDim2.fromOffset(44, 20),
			Text = '[' .. entry.Key .. ']',
			TextColor3 = dark,
			TextSize = 12,
			TextXAlignment = Enum.TextXAlignment.Right
		})
		table.insert(rows, row)
	end
end

KeybindList = vape.Categories.Render:CreateModule({
	Name = 'KeybindList',
	Function = function(callback)
		if callback then
			panel = make('Frame', vape.gui, {
				AutomaticSize = Enum.AutomaticSize.Y,
				BackgroundColor3 = face,
				BackgroundTransparency = 0.15,
				Position = UDim2.new(1, -250, 0, 80),
				Size = UDim2.fromOffset(230, 0),
				Visible = false
			})
			round(panel, UDim.new(0, 8))
			make('UIListLayout', panel, {SortOrder = Enum.SortOrder.LayoutOrder})
			make('UIPadding', panel, {PaddingBottom = UDim.new(0, 6), PaddingTop = UDim.new(0, 6)})
			KeybindList:Clean(panel)

			-- dragged by holding it
			local dragging, offset
			KeybindList:Clean(panel.InputBegan:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					dragging = true
					offset = panel.AbsolutePosition - Vector2.new(input.Position.X, input.Position.Y)
				end
			end))
			KeybindList:Clean(inputService.InputChanged:Connect(function(input)
				if dragging and input.UserInputType == Enum.UserInputType.MouseMovement then
					panel.Position = UDim2.fromOffset(input.Position.X + offset.X, input.Position.Y + offset.Y)
				end
			end))
			KeybindList:Clean(inputService.InputEnded:Connect(function(input)
				if input.UserInputType == Enum.UserInputType.MouseButton1 then
					dragging = false
				end
			end))

			lastSignature = nil
			local nextRefresh = 0
			KeybindList:Clean(runService.Heartbeat:Connect(function()
				if os.clock() > nextRefresh then
					nextRefresh = os.clock() + 0.25
					refresh()
				end
			end))
		else
			table.clear(rows)
		end
	end,
	Tooltip = 'Shows the modules that have a key and whether they are on'
})
OnlyEnabled = KeybindList:CreateToggle({
	Name = 'Only enabled',
	Function = function()
		lastSignature = nil
	end
})
