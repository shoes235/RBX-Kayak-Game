-- Keep the original authored dots visible while Roblox fetches a published texture.
local hud = script.Parent
for _, image in hud:GetDescendants() do
	if image:IsA("ImageLabel") and image.Name == "DotTexture" then
		local function refresh()
			for _, dot in image.Parent:GetChildren() do
				if dot.Name == "Dot" and dot:IsA("Frame") then
					dot.Visible = not image.IsLoaded
				end
			end
		end
		image:GetPropertyChangedSignal("IsLoaded"):Connect(refresh)
		refresh()
	end
end
