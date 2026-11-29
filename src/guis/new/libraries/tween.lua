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

