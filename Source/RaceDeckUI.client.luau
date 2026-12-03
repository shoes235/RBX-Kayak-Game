local gui = script.Parent
local open = gui.RaceDeckButton
local panel = gui.RaceDeckPanel
local player = game.Players.LocalPlayer
local shared = game.ReplicatedStorage:WaitForChild("PaddlePanic")
local http = game:GetService("HttpService")
local pending = false
local tags = {NotOwned="보유하지 않은 아이템입니다.", Busy="저장 중입니다.", NotReady="준비 중입니다.", RateLimited="잠시 후 다시 시도해 주세요.", InRace="레이스가 끝나면 변경할 수 있습니다.", SavePending="저장 재시도 중입니다."}
local function refresh()
	local data = http:JSONDecode(player:GetAttribute("LegacyRaceDeck") or "{}")
	for _, b in panel:GetChildren() do
		local id = b:GetAttribute("RaceItem")
		if id then
			local owned = data.Owned and data.Owned[id]
			local on = data.Equipped and data.Equipped[id]
			b.Text = b:GetAttribute("Caption") .. (on and "   ✓ 장착" or owned and "   장착 해제" or "   미보유")
			b.BackgroundColor3 = Color3.fromHex(on and "BCEFE2" or "E9F4FA")
		end
	end
end
open.Activated:Connect(function() panel.Visible = not panel.Visible; refresh() end)
panel.Close.Activated:Connect(function() panel.Visible = false end)
gui:GetPropertyChangedSignal("Visible"):Connect(function() if not gui.Visible then panel.Visible = false end end)
for _, b in panel:GetChildren() do
	local id = b:GetAttribute("RaceItem")
	if id then
		b.Activated:Connect(function()
			if pending then return end
			local data = http:JSONDecode(player:GetAttribute("LegacyRaceDeck") or "{}")
			local on = data.Equipped and data.Equipped[id]
			pending = true
			local ok, result = pcall(shared.ShopRequest.InvokeServer, shared.ShopRequest, on and "RaceUnequip" or "RaceEquip", id)
			pending = false
			if not ok then warn("Race deck request failed",result) end
			panel.Status.Text = ok and result.Ok and "장착 설정을 저장했어요." or tags[ok and result.Code] or "요청을 완료하지 못했어요."
			refresh()
		end)
	end
end
player:GetAttributeChangedSignal("LegacyRaceDeck"):Connect(refresh)
refresh()
