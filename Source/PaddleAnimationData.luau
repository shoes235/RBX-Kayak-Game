-- User-approved R6 clips published under the experience creator.
local Data={DefaultId="PA_001",Items={},ById={}}
local clips={
 PA_001={"86346986699813","98987419624141"},
 PA_002={"135984680651609","121405895762928"},
 PA_003={"127541629209407","133374819639129"},
 PA_004={"126954346143392","72155538794833"},
 PA_005={"123763519713189","97904251624869"},
 PA_006={"116443674356647","129801350132800"},
 PA_007={"105518437568810","86764435782112"},
 PA_008={"102512594772499","94117419680398"},
 PA_009={"132845494719005","97855662462079"},
 PA_010={"89128711503057","74503603469354"},
}
local rows={
 {"PA_001","기본 패들링","기본 자세로 좌우 패들을 젓습니다.","Default",0},
 {"PA_002","여유로운 패들링","여유롭게 패들을 젓습니다.","Common",500},
 {"PA_003","프로 선수","숙련된 선수의 패들링입니다.","Rare",1000},
 {"PA_004","허둥지둥","분주하게 허둥대며 패들을 젓습니다.","Rare",1200},
 {"PA_005","로봇","각진 로봇 동작으로 패들을 젓습니다.","Rare",1500},
 {"PA_006","헬리콥터","헬리콥터를 연상시키는 패들링입니다.","Epic",2500},
 {"PA_007","광전사","격렬한 동작으로 패들을 젓습니다.","Epic",3000},
 {"PA_008","닌자","닌자처럼 날렵하게 패들을 젓습니다.","Epic",3500},
 {"PA_009","보이지 않는 패들","맨손으로 물을 뒤로 밀어 카약을 젓는 연출입니다.","Legendary",5000},
 {"PA_010","인간 프로펠러","프로펠러 같은 회전 동작의 패들링입니다.","Legendary",7500},
}
for order,row in rows do
 local item={Id=row[1],DisplayName=row[2],Description=row[3],Rarity=row[4],Price=row[5],
  LeftPaddleAnimationId="rbxassetid://"..clips[row[1]][1],RightPaddleAnimationId="rbxassetid://"..clips[row[1]][2],
  PreviewAnimationId="rbxassetid://"..clips[row[1]][1],Thumbnail="",
  ShopEnabled=order~=1,AssetStatus="Approved",RigType="R6",SortOrder=order,Default=order==1,
  IncludesPaddleJoint=true,HidePaddle=row[1]=="PA_009",HandsOnly=row[1]=="PA_009"}
 Data.ById[item.Id]=item;table.insert(Data.Items,item)
end
local function assetId(value)
 return type(value)=="string" and value:match("^rbxassetid://[1-9]%d*$")~=nil
end
function Data.isReady(item)
 return item~=nil and item.AssetStatus=="Approved"
  and assetId(item.LeftPaddleAnimationId) and assetId(item.RightPaddleAnimationId)
end
function Data.resolve(id)
 local item=Data.ById[id]
 return Data.isReady(item) and item or Data.ById[Data.DefaultId]
end
return Data
