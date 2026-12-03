-- Original, deterministic R6 motion recipes; no external animation or audio IDs.
local Sequences={}
local function angle(x,y,z) return CFrame.Angles(math.rad(x or 0),math.rad(y or 0),math.rad(z or 0)) end
local function ease(t) t=math.clamp(t,0,1);return t*t*(3-2*t) end
local function pose() return {Root=CFrame.identity,Joints={},Props={},Face="Neutral"} end
local function arms(p,left,right) p.Joints["Left Shoulder"]=left;p.Joints["Right Shoulder"]=right end
local function cheer(p,t) local a=125*ease(t/.4);arms(p,angle(0,0,-a),angle(0,0,a)) end
local function clap(p,t,slow)
 local beat=slow and math.max(0,math.cos(t*math.pi*1.4))^10 or (1+math.sin(t*(8+t*2)))*.5
 arms(p,angle(-65,-55*beat,-12),angle(-65,55*beat,12))
end
local function run(p,t)
 local a=math.sin(t*14)*60
 arms(p,angle(a),angle(-a));p.Joints["Left Hip"]=angle(-a);p.Joints["Right Hip"]=angle(a)
 p.Root=CFrame.new(0,.8+math.abs(math.sin(t*14))*.18,0)
end
local function paddle(p,cf) p.Props.Paddle=cf or CFrame.new(0,0,-1)*angle(0,0,90) end
local function kayak(p,cf) p.Props.Kayak=cf or CFrame.new(0,-2,0) end
local recipes={}
recipes.VE_001=function(p,t) clap(p,t,false) end
recipes.VE_002=function(p,t) local q=math.floor(t*4)%4;arms(p,angle(q%2*70,0,-25),angle((1-q%2)*70,0,25));p.Joints["Left Hip"]=angle(q<2 and 35 or -35);p.Joints["Right Hip"]=angle(q<2 and -35 or 35);p.Root=CFrame.new(0,q%2*.2,0)*angle(0,q*15-20,0) end
recipes.VE_003=function(p) arms(p,angle(0,0,-90),angle(0,0,90)) end
recipes.VE_004=function(p,t) local a=30*ease(math.min(t,3-t)/.5);arms(p,angle(0,-30,-a),angle(0,30,a));p.Joints.Neck=angle(0,0,15*math.sin(t*3)) end
recipes.VE_005=function(p,t) p.Joints["Right Shoulder"]=angle(-90*ease(t/.4),0,15);p.Joints.Neck=angle(-8,0,0);p.Face="Proud";p.Thumb=true end
recipes.VE_006=function(p,t) local a=ease((t-.7)/1.2);p.Root=CFrame.new(0,-2.2*a,0)*angle(-85*a);p.Joints["Left Hip"]=angle(-60*a);p.Joints["Right Hip"]=angle(-60*a);p.Face="Tired" end
recipes.VE_007=function(p,t) paddle(p,CFrame.new(0,-.3,-1)*angle(0,0,65));arms(p,angle(-55,0,-30),angle(-60+math.sin(t*18)*20,0,25));p.Root=angle(0,0,math.sin(t*6)*8) end
recipes.VE_008=function(p,t) paddle(p,CFrame.new(math.sin(t*4)*3,1,math.cos(t*4)*3)*angle(0,t*180,90)) end
recipes.VE_009=function(p,t) clap(p,t,true);p.Joints.Neck=angle(0,0,-10) end
recipes.VE_010=function(p,t) run(p,t) end
recipes.VE_011=function(p,t) local q=math.floor(t*5)%5;local a=({0,90,-25,90,0})[q+1];arms(p,angle(a,0,-a),angle(-a,0,a));p.Root=angle(0,({0,0,180,90,0})[q+1]);p.Joints.Neck=angle(0,0,a/4) end
recipes.VE_012=function(p,t) cheer(p,t);p.Root=CFrame.new(0,math.sin(math.clamp(t/5,0,1)*math.pi)*3,0);paddle(p,CFrame.new(0,3.2,0)*angle(0,t*900,90)) end
recipes.VE_013=function(p,t) p.Root=angle(0,180*(1-ease(t/1.4)));p.Joints["Right Shoulder"]=angle(-115,30,20);p.Joints.Neck=angle(-8,-15);p.Face="Proud" end
recipes.VE_014=function(p,t) if t<2 then p.Joints.Neck=angle(40);p.Root=angle(15);arms(p,angle(10),angle(10));p.Face="Tired" else cheer(p,t-2);p.Root=CFrame.new(0,math.abs(math.sin((t-2)*5))*.4,0) end end
recipes.VE_015=function(p,t) local lean=ease(math.min(t,5-t)/.7);p.Root=CFrame.new(0,-1.5*lean,0)*angle(-70*lean);arms(p,angle(0,0,-45),angle(0,0,45));paddle(p,CFrame.new(-7+t*3,1,-1)*angle(0,0,90)) end
recipes.VE_016=function(p,t) p.Joints["Right Shoulder"]=angle(0,0,120+math.sin(t*9)*15);p.Root=CFrame.new(0,-math.max(0,t-2)*3,0);p.Water=true end
recipes.VE_017=function(p,t) kayak(p);p.Root=CFrame.new(0,-1,0)*angle(0,t*240,75);arms(p,angle(0,0,-90),angle(0,0,90));p.Joints["Left Hip"]=angle(30,0,-40);p.Joints["Right Hip"]=angle(-30,0,40) end
recipes.VE_018=function(p,t) local a=math.sin(t*5)*25;p.Joints["Left Hip"]=angle(a);p.Joints["Right Hip"]=angle(-a);p.Root=CFrame.new(math.sin(t)*2,0,0);p.Water=true end
recipes.VE_019=function(p,t) paddle(p,CFrame.new(0,-3,0)*angle(0,0,90));p.Root=CFrame.new(0,.5,0);p.Joints["Right Hip"]=angle(-75,0,20);arms(p,angle(0,0,-85),angle(0,0,85));p.Joints.Neck=angle(0,math.sin(t)*20) end
recipes.VE_020=function(p,t) if t<1.7 then p.Root=CFrame.new(0,math.floor(t*8)%2*.2,0)*angle(0,math.floor(t*6)%2*20);cheer(p,t) else p.Ragdoll=true;p.Burst=true end end
recipes.VE_021=function(p,t) if t<2.5 then local a=ease(t/.6);p.Root=CFrame.new(0,-2.4*a,0)*angle(0,0,90*a);p.Face="Tired" else cheer(p,t-2.5);p.Face="Proud" end end
recipes.VE_022=function(p,t) paddle(p,CFrame.new(2,0,-.5)*angle(0,0,math.sin(t*5)*25));p.Joints["Right Shoulder"]=angle(-55,0,60);p.Joints["Left Shoulder"]=angle(0,0,-90);p.Water=t>1;p.Root=angle(0,math.sin(t)*15) end
recipes.VE_023=function(p,t) kayak(p);p.Joints["Left Hip"]=angle(-90);p.Joints["Right Hip"]=angle(-90);cheer(p,t);if t>2 then p.Root=CFrame.new(0,(t-2)*9,(t-2)*12)*angle(-20) end;p.Water=t>1 end
recipes.VE_024=function(p,t) kayak(p,CFrame.new(0,-2,3));p.Root=CFrame.new(0,0,4*(1-ease(t/2)));if t>2 then cheer(p,t-2) end;p.Face="Proud";p.Water=t>2 end
recipes.VE_025=function(p,t) cheer(p,t);p.Water=true;p.Root=CFrame.new(0,ease(t/2),0);p.WaterHeight=2+math.sin(t)*2 end
recipes.VE_026=function(p,t) p.Joints["Right Shoulder"]=angle(-100,0,15);p.Face="Proud";p.Water=true;p.WaterSpin=t*150 end
recipes.VE_027=function(p,t) if t<.7 then recipes.VE_003(p,t) elseif t<1.4 then recipes.VE_011(p,t) elseif t<2.1 then recipes.VE_002(p,t) else p.Ragdoll=true;p.Burst=true end end
recipes.VE_028=function(p,t) kayak(p);p.Joints["Left Hip"]=angle(-90);p.Joints["Right Hip"]=angle(-90);paddle(p,CFrame.new(2,0,0));p.Joints["Right Shoulder"]=angle(0,0,100+math.sin(t*4)*10);p.Face="Proud";p.Water=true end
recipes.VE_D001=function(p,t,i) cheer(p,t);p.Root=angle(0,i==1 and -35 or 35);p.Joints.Neck=angle(0,math.sin(t*4)*10) end
recipes.VE_D002=function(p,t,i) local side=i==1 and -1 or 1;p.Root=angle(0,t<2.5 and side*60 or -side*90);p.Joints["Right Shoulder"]=angle(-90);p.Joints.Neck=angle(0,0,15) end
recipes.VE_D003=function(p,t,i) recipes.VE_002(p,math.max(0,t-(i-1)*.55)) end
recipes.VE_D004=function(p,t,i) if i==2 then p.Root=CFrame.new(-4*ease(t),5*ease(t),0);recipes.VE_003(p,t) else p.Joints["Left Hip"]=angle(-20);p.Joints["Right Hip"]=angle(-20);arms(p,angle(0,0,-45),angle(0,0,45)) end end
recipes.VE_D005=function(p,t,i) local side=i==1 and -1 or 1;p.Root=angle(0,side*70);paddle(p,CFrame.new(0,0,-1.5)*angle(math.sin(t*8)*30,0,90));arms(p,angle(-60),angle(-60));p.Joints.Neck=angle(0,0,math.sin(t*8)*10) end
recipes.VE_D006=function(p,t,i) p.Root=angle(0,i==1 and -60 or 60);p.Joints["Right Shoulder"]=angle(-80);if t>2 and i==2 then p.Ragdoll=true end end
recipes.VE_D007=function(p,t,i) if i==1 then cheer(p,t) else recipes.VE_023(p,t) end end
recipes.VE_D008=function(p,t,i) if t<2 then recipes.VE_D003(p,t,i) else p.Ragdoll=true;p.Burst=true end end
function Sequences.sample(id,t,actorIndex)
 local fn=recipes[id];assert(fn,"Missing victory sequence: "..tostring(id))
 local p=pose();fn(p,math.max(t,0),actorIndex or 1);return p
end
function Sequences.has(id) return recipes[id]~=nil end
return Sequences
