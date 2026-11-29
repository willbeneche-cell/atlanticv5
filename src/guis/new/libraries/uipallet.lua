--[[
	Atlantic V5 design tokens
	A slightly cooler, deeper take on the classic light palette:
	same layout, same components, cleaner contrast and a softer edge.
]]

local function makeFont(family, weight, style)
	local success, font = pcall(function()
		return Font.new(family, weight, style)
	end)

	return success and font or Font.fromEnum(Enum.Font.Arial, weight)
end

uipallet = {
	Main = Color3.fromRGB(228, 231, 238),
	Text = Color3.fromRGB(32, 36, 45),
	Border = Color3.fromRGB(255, 255, 255),
	Font = makeFont('rbxasset://fonts/families/GothamSSm.json'),
	FontSemiBold = makeFont('rbxasset://fonts/families/GothamSSm.json', Enum.FontWeight.SemiBold),
	FontBold = makeFont('rbxasset://fonts/families/GothamSSm.json', Enum.FontWeight.Bold),
	FontBoldItalic = makeFont('rbxasset://fonts/families/GothamSSm.json', Enum.FontWeight.Bold, Enum.FontStyle.Italic),
	Corner = UDim.new(0, 7),
	Tween = TweenInfo.new(0.15, Enum.EasingStyle.Quint, Enum.EasingDirection.Out)
}

do
	local data = isfile('atlanticv5/profiles/color.txt') and loadJson('atlanticv5/profiles/color.txt')
	if data then
		uipallet.Main = data.Main and Color3.fromRGB(unpack(data.Main)) or uipallet.Main
		uipallet.Text = data.Text and Color3.fromRGB(unpack(data.Text)) or uipallet.Text
		uipallet.Font = data.Font and makeFont(
			data.Font:find('rbxasset') and data.Font
			or string.format('rbxasset://fonts/families/%s.json', data.Font)
		) or uipallet.Font
		uipallet.FontSemiBold = makeFont(uipallet.Font.Family, Enum.FontWeight.SemiBold)
		uipallet.FontBold = makeFont(uipallet.Font.Family, Enum.FontWeight.Bold)
		uipallet.FontBoldItalic = makeFont(uipallet.Font.Family, Enum.FontWeight.Bold, Enum.FontStyle.Italic)
	end

	fontsize.Font = uipallet.Font
end
