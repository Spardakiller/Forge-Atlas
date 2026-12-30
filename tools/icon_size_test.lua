-- The size of the map's icons and names (1.22.0): each size on a crowded made-up zone. Needs forge-library next to this repo.
local HERE=(arg[0]:match("^(.*/)")) or "./"; local ROOT=HERE.."../../"
dofile(ROOT.."forge-library/tools/harness/wow.lua")
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
bit=bit or require("bit")
C_AddOns={GetAddOnMetadata=function() return "1.22.0" end}
for _,f in ipairs{"Suite.lua","WhatsNew.lua","Settings.lua"} do assert(loadfile(ROOT.."forge-library/ForgeLibrary/"..f))("ForgeLibrary",{}) end
WOW.fire("ADDON_LOADED","ForgeLibrary") WOW.fire("PLAYER_LOGIN") ForgeUI.PickTheme("starforge")
UnitFactionGroup=function() return "Alliance" end
UnitClass=function() return "Rogue","ROGUE" end UnitLevel=function() return 40 end
CreateVector2D=function(x,y) return {x=x,y=y} end
C_Map={GetMapInfo=function() return {mapType=3,name="Test Vale"} end,GetWorldPosFromMapPos=function(_,p) return 0,{x=p.x,y=p.y} end}
local canvas=CreateFrame("Frame",nil,UIParent) canvas:SetSize(1002,668) canvas:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
local fl={ {1,"Booty Bay",.27,.77},{2,"Grom'gol Base Camp",.32,.29},{3,"Rebel Camp",.38,.04},{4,"Nesingwary's Expedition",.36,.11} }
local nodes={} for _,f in ipairs(fl) do nodes[f[1]]={f[2],0,f[3],f[4],3} end
local ns={U=ForgeUI,ADDON="ForgeAtlas",IsSecret=function() return false end,XY=function(v) if v then return v.x,v.y end end,char={flights={["Booty Bay"]=true},checked={}},
 db={flights=true,dungeons=true,trainers=true,trainersAll=true,rares=true,iconSize=1},FLIGHTS={nodes=nodes,paths={}},
 PLACES={transports={},instances={ {0,.39,.09,{{1,"The Drowned City",false,35,42}}},{0,.53,.17,{{2,"Zul'Gurub",true,60,60}}},{0,.29,.33,{{3,"Ruins of the Sunken Temple",false,50,56}}} }},
 LEVELS={},MapID=function() return 1453 end,Canvas=function() return canvas end,Look=function(t,a,f) t:SetTexCoord(0,1,0,1) t:SetTexture(f) end,Gem=function() return 1,1,1 end,
 RangeRGB=function() return 1,.8,.2 end,ToMap=function(_,x,y) return x,y end,MapToMap=function() end,Skill=function() end,WhereAmI=function() return 0,0,0 end}
for _,f in ipairs{"Data/Trainers.lua","Pins.lua","Trainers.lua"} do assert(loadfile(HERE.."../ForgeAtlas/"..f))("ForgeAtlas",ns) end
ns.StartPins()
local bad=0 local function ok(l,c) if not c then bad=bad+1 end print(c and "ok" or "FAIL",l) end
local function kids() local o={} for _,c in ipairs{ForgeAtlasLayer:GetChildren()} do if c:IsShown() then o[#o+1]=c end end return o end
local function named() local n=0 for _,p in ipairs(kids()) do if (p.label:GetText() or "")~="" and p.label:IsShown() then n=n+1 end end return n end
local function overlaps()
  local b,n=ns.PinBoxes(1002,668,1),0
  for i=1,#b do if b[i][5] then for j=1,#b do if i~=j and (b[j][5]==nil or j>i) and math.abs(b[i][1]-b[j][1])<(b[i][3]+b[j][3])*.98 and math.abs(b[i][2]-b[j][2])<(b[i][4]+b[j][4])*.88 then n=n+1 end end end end return n end
local function dungeons() local n=0 for _,p in ipairs(kids()) do if p.list and p.label:IsShown() then n=n+1 end end return n end
os.execute("mkdir -p "..HERE.."harness_out")
local n1
for _,s in ipairs{.8,1,1.3,1.6} do
  ns.db.iconSize=s ns.RebuildPins()
  local p for _,k in ipairs(kids()) do if k.list and k.list[1][2]=="Zul'Gurub" then p=k end end
  local _,size=p.label:GetFont() size=size or p.label.size
  if s==1 then n1=named() end
  print(("  size %.1f: icon %.0f px, name %.1f px, %d names, %d touching"):format(s,p:GetWidth()*p:GetScale(),size*p:GetScale(),named(),overlaps()))
  ok("icon follows the size",math.abs(p:GetWidth()*p:GetScale()-28*s)<.1)
  ok("names never under their usual size",size*p:GetScale()>11.9)
  ok("nothing named runs into another",overlaps()==0) ok("dungeons keep their names",dungeons()==3)
  if WOW.dump then WOW.dump(HERE.."harness_out/icons_"..(s*10)..".json") end
end
ns.db.iconSize=1 ns.RebuildPins() ok("back to standard: the same names again",named()==n1)
ns.db.iconSize="x" canvas:SetScale(4) ns.LayoutPins() ok("zoomed right in: every name",named()==7) canvas:SetScale(1)
ok("a bad saved value is standard",ns.IconScale()==1)
-- Forge Journal (1.23.0): a click opens the dungeon's page there, but only for one it knows
local pin for _,k in ipairs(kids()) do if k.list and k.list[1][1]==1 then pin=k end end
local opened GameTooltip.AddDoubleLine=GameTooltip.AddDoubleLine or function(t,l) t:AddLine(l) end
pin.click(pin,"LeftButton") pin.enter(pin) ok("without Forge Journal nothing is offered",not opened and not table.concat(GameTooltip.lines," "):find("bosses"))
ForgeUI.apps.journal={Has=function(id) return id==1 end,Open=function(id,name) opened=id..name end}
pin.enter(pin) ok("with it the tooltip says so",table.concat(GameTooltip.lines," "):find("Click: bosses")) pin.click(pin,"LeftButton") ok("a click opens the dungeon's page",opened=="1The Drowned City")
opened=nil pin.click(pin,"RightButton") ok("a right-click is still the arrow",not opened)
for _,k in ipairs(kids()) do if k.list and k.list[1][1]==2 then k.enter(k) ok("a raid it doesn't have isn't offered",not table.concat(GameTooltip.lines," "):find("bosses")) end end
ok("no errors",#WOW.errors==0) if WOW.errors[1] then print(WOW.errors[1]) end
if bad>0 then os.exit(1) end
