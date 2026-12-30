-- Room for other addons' markers (#30): a made-up shore with markers, quest icons, rares and place names in one spot.
local HERE=(arg[0]:match("^(.*/)")) or "./"; local ROOT=HERE.."../../"
dofile(ROOT.."forge-library/tools/harness/wow.lua")
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
bit=bit or require("bit")
C_AddOns={GetAddOnMetadata=function() return "1.22.1" end}
for _,f in ipairs{"Suite.lua","WhatsNew.lua","Settings.lua"} do assert(loadfile(ROOT.."forge-library/ForgeLibrary/"..f))("ForgeLibrary",{}) end
WOW.fire("ADDON_LOADED","ForgeLibrary") WOW.fire("PLAYER_LOGIN") ForgeUI.PickTheme("starforge")
UnitFactionGroup=function() return "Alliance" end
UnitClass=function() return "Mage","MAGE" end UnitLevel=function() return 17 end
CreateVector2D=function(x,y) return {x=x,y=y} end
C_Map={GetMapInfo=function() return {mapType=3,name="Test Shore"} end,GetWorldPosFromMapPos=function(_,p) return 0,{x=p.x,y=p.y} end,GetAreaInfo=function() end}
local W,H=1002,668
WorldMapFrame=CreateFrame("Frame",nil,UIParent) WorldMapFrame:SetAllPoints(UIParent)
local canvas=CreateFrame("Frame",nil,WorldMapFrame) canvas:SetSize(W,H) canvas:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
local pools={QuestPinTemplate={},HereBeDragonsPinsTemplate={}}
function WorldMapFrame:EnumeratePinsByTemplate(t) local l,i=pools[t] or {},0 return function() i=i+1 return l[i] end end
local function place(p,x,y) p.normalizedX,p.normalizedY=x,y p:ClearAllPoints() p:SetPoint("CENTER",canvas,"TOPLEFT",x*W/p:GetScale(),-y*H/p:GetScale()) end
-- a marker as the shared library makes one: a holder on the map with the other addon's icon in it
local function marker(x,y,size,text)
  local p=CreateFrame("Frame",nil,canvas) p:SetSize(1,1) place(p,x,y)
  p.icon=CreateFrame("Frame",nil,p) p.icon:SetSize(size,size) p.icon:SetPoint("CENTER",p,"CENTER")
  local t=ForgeUI.Solid(p.icon,"ARTWORK") t:SetAllPoints() t:SetVertexColor(.1,.2,.5)
  local f=ForgeUI.Text(p.icon,12,"CENTER","OVERLAY","OUTLINE") f:SetPoint("CENTER") f:SetText(text)
  local l=pools.HereBeDragonsPinsTemplate l[#l+1]=p return p
end
local function quest(id,x,y) local p=CreateFrame("Frame",nil,canvas) p:SetSize(20,20) p.questID,p.pinTemplate,p.IsMouseOver=id,"QuestPinTemplate",function() return false end place(p,x,y) local l=pools.QuestPinTemplate l[#l+1]=p return p end
local nodes={{"Auberdine, Darkshore",0,.36,.44,3}}
local ns={U=ForgeUI,ADDON="ForgeAtlas",IsSecret=function() return false end,XY=function(v) if v then return v.x,v.y end end,char={flights={},checked={}},
 db={flights=true,rares=true,terrain=true,questSpread=true,questRings=true,questIcons=true,iconSize=1,rareLevels={}},FLIGHTS={nodes=nodes,paths={}},
 PLACES={transports={},instances={}},LEVELS={},MapID=function() return 1439 end,Canvas=function() return canvas end,Scroll=function() return canvas end,
 Look=function(t,a,f) t:SetTexCoord(0,1,0,1) t:SetTexture(f) end,Gem=function() return 1,1,1 end,RangeRGB=function() return 1,.8,.2 end,
 ToMap=function(_,x,y) return x,y end,MapToMap=function() end,Skill=function() end,WhereAmI=function() return 0,0,0 end,BarCover=function(cs) return 24/cs end,
 RARES={[1439]={{7015,"Flagglemurk the Cruel",{35,57}},{7016,"Lady Vespira",{36.5,45}},{7017,"Firecaller Radison",{39,90}},{2192,"Carnivous the Breaker",{60,97.5}}}}}
for _,f in ipairs{"Pins.lua","Rares.lua","Quests.lua"} do assert(loadfile(HERE.."../ForgeAtlas/"..f))("ForgeAtlas",ns) end
ns.StartPins() ns.StartQuests()
local bad=0 local function ok(l,c) if not c then bad=bad+1 end print(c and "ok" or "FAIL",l) end
local function mine() local o={} for _,c in ipairs{ForgeAtlasLayer:GetChildren()} do if c:IsShown() and c.disc then o[#o+1]=c end end return o end
local function run() for i=1,4 do ns.questDriver:GetScript("OnUpdate")(ns.questDriver,.5) ns.LayoutPins() end end
-- how many of our icons and quest icons lie over a marker
local function covered()
  local n,cs=0,canvas:GetScale() local g=ns.Guests(W,H)
  local all=ns.QuestBoxes(W,H)
  for _,p in ipairs(mine()) do local r=p:GetWidth()*p:GetScale()/2 all[#all+1]={p.x*W+(p.ox or 0),p.y*H+(p.oy or 0),r,r} end
  for _,a in ipairs(all) do for _,b in ipairs(g) do if (a[1]-b[1])^2+(a[2]-b[2])^2<(a[3]+b[3]-.6)^2 then n=n+1 end end end
  return n,#g end
local function overlaps()
  local b,n=ns.PinBoxes(W,H,canvas:GetScale()),0
  for i=1,#b do if b[i][5] then for j=1,#b do if i~=j and (b[j][5]==nil or j>i) and math.abs(b[i][1]-b[j][1])<(b[i][3]+b[j][3])*.98 and math.abs(b[i][2]-b[j][2])<(b[i][4]+b[j][4])*.88 then n=n+1 end end end end return n end

quest(1,.37,.45) quest(2,.38,.90)
ns.RebuildPins() run()
local before=mine()[1].ox
ok("no other markers: our icons stay on their spots",(function() for _,p in ipairs(mine()) do if p.ox then return false end end return true end)())
local k0=ns.GuestKey(W,H)
marker(.355,.425,24,"5") marker(.365,.445,28,"6") marker(.385,.45,24,"7") marker(.40,.86,20,"9")
ok("a new marker is noticed",ns.GuestKey(W,H)~=k0)
run()
local n,g=covered() print("  markers "..g..", covered "..n)
ok("no marker is covered",n==0 and g==4)
ok("the markers haven't been moved",pools.HereBeDragonsPinsTemplate[2].normalizedX==.365 and select(4,pools.HereBeDragonsPinsTemplate[2]:GetPoint())==.365*W)
ok("names clear of icons, markers and each other",overlaps()==0)
local far=0 for _,p in ipairs(mine()) do far=math.max(far,math.sqrt((p.ox or 0)^2+(p.oy or 0)^2)) end
print(("  moved at most %.0f px"):format(far)) ok("none sent far off",far<=72)
local rare for _,b in ipairs(ns.PinBoxes(W,H,1)) do if b[5]=="Flagglemurk the Cruel" then rare=true end end
ok("rares' names are known to the names written later",rare)
local low=true for _,b in ipairs(ns.PinBoxes(W,H,1)) do if b[5] and b[2]+b[4]>H-24 then low=false end end
ok("no name under the bottom bar",low)
os.execute("mkdir -p "..HERE.."harness_out") if WOW.dump then WOW.dump(HERE.."harness_out/guests.json") end
canvas:SetScale(3) for _,l in pairs(pools) do for _,p in ipairs(l) do p:SetScale(1/3) place(p,p.normalizedX,p.normalizedY) end end run()
ok("zoomed in: still none covered",covered()==0) ok("zoomed in: names still clear",overlaps()==0)
canvas:SetScale(1) for _,l in pairs(pools) do for _,p in ipairs(l) do p:SetScale(1) place(p,p.normalizedX,p.normalizedY) end end
for i=1,60 do marker(math.random(),math.random(),16,"") end run()
ok("a map full of markers: ours stay put",mine()[1].ox==nil)
wipe(pools.HereBeDragonsPinsTemplate) run() ok("markers gone: ours are back home",mine()[1].ox==nil and #ns.Guests(W,H)==0)
ok("no errors",#WOW.errors==0 and not ns.QuestReport().err) if WOW.errors[1] or ns.QuestReport().err then print(WOW.errors[1],ns.QuestReport().err) end
if bad>0 then os.exit(1) end
