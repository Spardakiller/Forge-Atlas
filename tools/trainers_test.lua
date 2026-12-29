-- Profession trainers: which show, one icon for several, the click, and Search. Needs forge-library next to this repo.
local HERE=(arg[0]:match("^(.*/)")) or "./"; local ROOT=HERE.."../../"
dofile(ROOT.."forge-library/tools/harness/wow.lua")
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
C_AddOns={GetAddOnMetadata=function() return "1.20.0" end}
for _,f in ipairs{"Suite.lua","WhatsNew.lua","Settings.lua"} do assert(loadfile(ROOT.."forge-library/ForgeLibrary/"..f))("ForgeLibrary",{}) end
WOW.fire("ADDON_LOADED","ForgeLibrary") WOW.fire("PLAYER_LOGIN") ForgeUI.PickTheme("starforge")
local side,mapid,known,cs="Alliance",1453,{},.96
UnitFactionGroup=function() return side end
CreateVector2D=function(x,y) return {x=x,y=y} end
C_Map={GetMapInfo=function(m) return {mapType=(m==1415 or m==1414) and 2 or 3,name=({[1453]="Stormwind City",[1455]="Ironforge",[1454]="Orgrimmar"})[m] or "z"..m} end,
  GetWorldPosFromMapPos=function(m,p) return 0,{x=-1000*p.y-m*2000,y=-1500*p.x} end}
local canvas=CreateFrame("Frame",nil,UIParent) canvas:SetSize(1002,668) canvas:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
local got
local ns={U=ForgeUI,ADDON="ForgeAtlas",IsSecret=function() return false end,XY=function(v) if v then return v.x,v.y end end,
 db={trainers=true},FLIGHTS={nodes={},paths={}},PLACES={instances={},transports={}},LEVELS={},MapID=function() return mapid end,Canvas=function() return canvas end,
 Look=function(t,a,f) t:SetTexCoord(0,1,0,1) t:SetTexture(f) end,Gem=function() return 1,1,1 end,RangeRGB=function() return 1,.8,.2 end,ToMap=function() end,MapToMap=function() end,
 Skill=function(l) return known[l] end,WhereAmI=function() return 0,-1455*2000-500,-750 end}
local D=HERE.."../ForgeAtlas/"
for _,f in ipairs{"Data/Trainers.lua","Pins.lua","Trainers.lua","Search.lua"} do assert(loadfile(D..f))("ForgeAtlas",ns) end
ns.GuideTo=function(t) got=t end
local bad=0 local function ok(l,c) if not c then bad=bad+1 end print(c and "ok" or "FAIL",l) end
local function pins() ns.RebuildPins() local o={} for _,c in ipairs{ForgeAtlasLayer:GetChildren()} do if c:IsShown() and c.trainers then o[#o+1]=c end end return o end
local all=pins() local people=0 for _,p in ipairs(all) do people=people+#p.trainers end
ok("no profession yet: everyone's",people==#ns.TRAINERS[1453] and #all<people)
for i,a in ipairs(all) do for j=i+1,#all do local b=all[j] local d=((a.x-b.x)^2+((a.y-b.y)/1.5)^2)^.5 if d<.0289 then ok("icons clear of each other "..a.trainers[1][2].." "..b.trainers[1][2],false) end end end

known={[197]=75} local t=pins() local tail=true for _,p in ipairs(t) do tail=tail and p.trainers[1][1]==197 end
ok("a tailor sees only tailors",#t>0 and tail)
ns.db.trainersAll=true ok("all on request",#pins()==#all) ns.db.trainersAll=nil
t=pins() local p=t[1] local tip={}
for _,k in ipairs{"SetOwner","Show","Hide"} do GameTooltip[k]=function() end end
GameTooltip.AddLine=function(_,s) tip[#tip+1]=s end GameTooltip.AddDoubleLine=function(_,a,b) tip[#tip+1]=a.." - "..b end
p:GetScript("OnEnter")(p) print("  "..table.concat(tip,"\n  ")) p:GetScript("OnMouseUp")(p,"LeftButton")
local e=p.trainers[1]
ok("click: arrow to the real spot",got and got.mob==e[2] and math.abs(got.y+15*e[4])<.01 and math.abs(got.x+10*e[5]+1453*2000)<.01)
p:GetScript("OnLeave")(p)
side="Horde" ok("no Alliance trainers for the Horde",#pins()==0) mapid=1454 ok("Horde's own city",#pins()>0)
side="Alliance" ns.db.trainers=false mapid=1453 ok("off",#pins()==0) ns.db.trainers=true
mapid=1415 ok("not on continents",#pins()==0)
local r=ns.Find("tailoring trainer") ok("search by profession, nearest first",#r>0 and r[1].map==1455 and r[1].kind:find("Tailoring"))
r=ns.Find("cooking trainer storm") ok("search with a city",#r==1 and r[1].name=="Stephen Ryback")
r=ns.Find("ryback") ok("search by name",r[1] and r[1].name=="Stephen Ryback" and #r==1)
known={} for id in pairs(ns.TRAINERS) do mapid=id for _,s in ipairs{"Alliance","Horde"} do side=s pins() end end
ok("no errors",#WOW.errors==0) if WOW.errors[1] then print(WOW.errors[1]) end
if bad>0 then os.exit(1) end
