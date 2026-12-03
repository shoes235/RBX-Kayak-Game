local Portraits={}

function Portraits.update(button,userIds)
 local row=button.Voters
 local template=row.AvatarTemplate
 local active={}
 for order,userId in userIds or {} do
  local name="User_"..tostring(userId)
  active[name]=true
  local avatar=row:FindFirstChild(name)
  if not avatar then
   avatar=template:Clone()
   avatar.Name=name
   avatar.Image="rbxthumb://type=AvatarHeadShot&id="..tostring(userId).."&w=150&h=150"
   avatar:SetAttribute("UserId",userId)
   avatar.Visible=true
   avatar.Parent=row
  end
  avatar.LayoutOrder=order
 end
 for _,avatar in row:GetChildren() do
  if avatar:IsA("ImageLabel") and avatar~=template and not active[avatar.Name] then avatar:Destroy() end
 end
end

return Portraits
