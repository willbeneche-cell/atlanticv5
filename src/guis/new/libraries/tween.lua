local tween = setmetatable({}, {
	__index = function(self, key)
		local list = {}
		rawset(self, key, list)
		return list
	end
})

do
	function tween:Tween(obj, info, goal, index)
		index = self[index or 'tweens']
		if index[obj] then
			index[obj]:Cancel()
			index[obj] = nil
		end

		if obj.Parent and (not obj:IsA('GuiObject') or obj.Visible) then
			local list = index
			local playing = tweenService:Create(obj, info, goal)
			list[obj] = playing
			playing.Completed:Once(function()
				-- a cancelled tween must not erase the one that replaced it
				if list[obj] == playing then
					list[obj] = nil
				end
			end)

			playing:Play()
		else
			for prop, value in goal do
				obj[prop] = value
			end
		end
	end

	function tween:Cancel(obj, index)
		index = self[index or 'tweens']

		if index[obj] then
			index[obj]:Cancel()
			index[obj] = nil
		end
	end
end

--[[
	Atlantic V5 motion helpers
	Every animation in the interface goes through this table so the whole
	GUI shares the same timing, and so players on weaker devices can turn
	animations off from the GUI settings without losing functionality.
]]

motion = {
	Enabled = true,
	Presets = {
		Snap = TweenInfo.new(0.08, Enum.EasingStyle.Linear),
		Fast = TweenInfo.new(0.12, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Smooth = TweenInfo.new(0.22, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Soft = TweenInfo.new(0.34, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		Spring = TweenInfo.new(0.42, Enum.EasingStyle.Back, Enum.EasingDirection.Out)
	}
}

function motion:SetEnabled(enabled)
	self.Enabled = enabled ~= false
end

function motion:IsEnabled()
	return self.Enabled == true
end

function motion:Tween(obj, goal, preset)
	if not obj then
		return
	end

	if not self.Enabled then
		for prop, value in goal do
			obj[prop] = value
		end

		return
	end

	tween:Tween(obj, type(preset) == 'string' and (self.Presets[preset] or self.Presets.Smooth) or preset or self.Presets.Smooth, goal)
end

-- A short scale pulse, used on toggles and buttons to give presses weight.
function motion:Pop(obj, scale, preset)
	if not obj or not self.Enabled then
		return
	end

	local uiScale = obj:FindFirstChildOfClass('UIScale')
	if not uiScale then
		uiScale = Instance.new('UIScale')
		uiScale.Name = 'MotionScale'
		uiScale.Parent = obj
	end

	uiScale.Scale = scale or 1.015
	self:Tween(uiScale, {
		Scale = 1
	}, preset or 'Spring')
end

-- Slides a window into place from a small offset.
function motion:Enter(obj, offset, delay)
	if not obj or not self.Enabled then
		return
	end

	local goal = obj.Position
	obj.Position = UDim2.new(goal.X.Scale, goal.X.Offset, goal.Y.Scale, goal.Y.Offset + (offset or 8))

	task.delay(delay or 0, function()
		if obj.Parent then
			self:Tween(obj, {
				Position = goal
			}, 'Soft')
		end
	end)
end

function motion:ScaleOf(obj)
	local uiScale = obj:FindFirstChildOfClass('UIScale')
	if not uiScale then
		uiScale = Instance.new('UIScale')
		uiScale.Name = 'MotionScale'
		uiScale.Parent = obj
	end

	return uiScale
end

function motion:PopIn(obj, delay, from)
	if not self.Enabled then
		return
	end

	local uiScale = self:ScaleOf(obj)
	uiScale.Scale = from or 0.85

	task.delay(delay or 0, function()
		if obj.Parent then
			self:Tween(uiScale, {Scale = 1}, 'Spring')
		end
	end)
end

function motion:Cascade(container)
	local delay = 0
	for _, row in container:GetChildren() do
		if row:IsA('GuiObject') and row.Visible and delay < 0.25 then
			self:PopIn(row, delay, 0.7)
			delay += 0.018
		end
	end
end

-- Opens or closes a window. While closing it stays Visible with the Closing attribute set.
function motion:Show(window, visible)
	local token = (window:GetAttribute('ShowToken') or 0) + 1
	window:SetAttribute('ShowToken', token)
	local uiScale = self:ScaleOf(window)

	if not self.Enabled then
		uiScale.Scale = 1
		window:SetAttribute('Closing', false)
		window.Visible = visible
		return
	end

	window:SetAttribute('Closing', not visible)

	if visible then
		if not window.Visible then
			uiScale.Scale = 0.6
		end

		window.Visible = true
		self:Tween(uiScale, {Scale = 1}, 'Spring')

		local rows = window:FindFirstChild('Children')
		if rows then
			self:Cascade(rows)
		end
	else
		self:Tween(uiScale, {Scale = 0.6}, 'Fast')

		task.delay(0.12, function()
			if window:GetAttribute('ShowToken') == token then
				if vape.ThreadFix then
					setthreadidentity(8)
				end

				window.Visible = false
				window:SetAttribute('Closing', false)
				uiScale.Scale = 1
			end
		end)
	end
end

function motion:Ripple(button, rippleColor)
	if not self.Enabled or not button.Visible then
		return
	end

	button.ClipsDescendants = true
	local circle = Instance.new('Frame')
	circle.AnchorPoint = Vector2.new(0.5, 0.5)
	circle.BackgroundColor3 = rippleColor
	circle.BackgroundTransparency = 0.55
	circle.BorderSizePixel = 0
	circle.Position = UDim2.new(1, -42, 0.5, 0)
	circle.Size = UDim2.fromOffset(0, 0)
	circle.Parent = button
	local corner = Instance.new('UICorner')
	corner.CornerRadius = UDim.new(1, 0)
	corner.Parent = circle

	self:Tween(circle, {
		BackgroundTransparency = 1,
		Size = UDim2.fromOffset(420, 420)
	}, TweenInfo.new(0.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out))
	task.delay(0.5, circle.Destroy, circle)
end
