-- Gathering routes (#21): the best zones, the loop, how it follows your skill, noting spots, the panel. The
-- GatherMate2 here is a stand-in with made-up spots. Needs forge-library next to this repo.
local HERE=(arg[0]:match("^(.*/)")) or "./"; local ROOT=HERE.."../../"
dofile(ROOT.."forge-library/tools/harness/wow.lua")
wipe=function(t) for k in pairs(t) do t[k]=nil end return t end
C_AddOns={GetAddOnMetadata=function() return "1.25.0" end}
for _,f in ipairs{"Suite.lua","WhatsNew.lua","Settings.lua"} do assert(loadfile(ROOT.."forge-library/ForgeLibrary/"..f))("ForgeLibrary",{}) end
WOW.fire("ADDON_LOADED","ForgeLibrary") WOW.fire("PLAYER_LOGIN") ForgeUI.PickTheme("starforge")
local bad=0 local function ok(l,c) if not c then bad=bad+1 end print(c and "ok" or "FAIL",l) end
local side,skill,max,mapid,here,ore="Alliance",43,75,1439,1439,nil
local NAMES={[1439]="Darkshore",[1436]="Westfall",[1429]="Elwynn Forest",[1432]="Loch Modan",[1438]="Teldrassil",[1426]="Dun Morogh",[1433]="Redridge Mountains",[1440]="Ashenvale",[1437]="Wetlands",[1431]="Duskwood",[1424]="Hillsbrad Foothills",[1420]="Tirisfal Glades",[1411]="Durotar",[1415]="Eastern Kingdoms",[1414]="Kalimdor"}
local KAL={[1439]=true,[1438]=true,[1440]=true,[1411]=true,[1414]=true,[1412]=true,[1413]=true}
UnitFactionGroup=function() return side end UnitLevel=function() return 22 end UnitClass=function() return "Rogue","ROGUE" end
CreateVector2D=function(x,y) return {x=x,y=y} end
GetProfessions=function() return 1,2 end
GetProfessionInfo=function(i) if i==1 then return "Herbalism","",skill,max,0,0,182 elseif ore then return "Mining","",ore,75,0,0,186 end end
C_Item=C_Item or {} C_Item.GetItemIconByID=function(i) return "Interface\\Icons\\item"..i end
C_Spell=C_Spell or {} C_Spell.GetSpellName=function(i) return ({[2366]="Herb Gathering",[2575]="Mining",[9999]="Herb Gathering"})[i] or "Fireball" end
local px,py=.40,.40                                    -- where you stand, on the zone's map
local function world(m,x,y) return KAL[m] and 1 or 0, -y*2667-(m%20)*2667, -x*4000 end
C_Map={GetMapInfo=function(m) if m==9001 then return {mapType=5,name="Cave",parentMapID=1439} end return {mapType=(m==1415 or m==1414) and 2 or 3,name=NAMES[m] or "Zone "..m} end,
  GetBestMapForUnit=function() return here end,GetPlayerMapPosition=function() return {x=px,y=py} end,
  GetWorldPosFromMapPos=function(m,p) local c,x,y=world(m,p.x,p.y) return c,{x=x,y=y} end}
local canvas=CreateFrame("Frame",nil,UIParent) canvas:SetSize(1002,668) canvas:SetPoint("TOPLEFT",UIParent,"TOPLEFT",0,0)
WorldMapFrame=canvas canvas.SetMapID=function(_,m) mapid=m end
local ns={U=ForgeUI,ADDON="ForgeAtlas",IsSecret=function() return false end,XY=function(v) if v then return v.x,v.y end end,
 FLIGHTS={nodes={},paths={}},PLACES={instances={},transports={}},MapID=function() return mapid end,Canvas=function() return canvas end,Scroll=function() return canvas end,
 Look=function(t,a,f) t:SetTexCoord(0,1,0,1) t:SetTexture(f) end,Gem=function() return .4,.8,1 end,RangeRGB=function() return 1,.8,.2 end,Theme=function() return ForgeUI.Theme() end,
 ToMap=function() end,MapToMap=function(m,x,y,to) if (KAL[m] and 1414 or 1415)==to then return .10+(m*37%50)/100,.15+(m*53%70)/100 end end,
 Skill=function(l) if l==182 then return skill elseif l==186 then return ore end end}
local said={} ns.Say=function(t) said[#said+1]=t print("  says: "..t) end
local D=HERE.."../ForgeAtlas/"
ns.db={gatherRoute=true,gatherNote=true,iconSize=1,arrowSize=1}
for _,f in ipairs{"Data/Gather.lua","Data/Levels.lua","Data/Factions.lua","Data/Books.lua","Data/Trainers.lua","Pins.lua","Trainers.lua","Plan.lua","Gathering.lua","Layers.lua"} do assert(loadfile(D..f))("ForgeAtlas",ns) end
ns.WhereAmI=function() return world(here,px,py) end
ns.Redraw=function() ns.RebuildPins() end
ns.Set=function(k,v) ns.db[k]=v ns.RebuildPins() ns.PaintLayers() end
WOW.methods.GetCenter=function(self) local r=WOW.rect(self) local l,t,R,b=r.l or r[1],r.t or r[2],r.r or r[3],r.b or r[4] local k=768/1080/(self:GetScale() or 1) return (l+R)/2*k,(1080-(t+b)/2)*k end
WOW.methods.SetAttribute=function() end WOW.methods.SetPropagateKeyboardInput=function() end WOW.methods.EnableKeyboard=function() end WOW.methods.UnregisterAllEvents=WOW.methods.UnregisterAllEvents or function() end WOW.methods.IsVisible=WOW.methods.IsVisible or function(f) return f:IsShown() end InCombatLockdown=InCombatLockdown or function() return false end GetPlayerFacing=function() return 0 end
ns.StartPins() ns.StartGather()
-- the stand-in game has no lines: each is a row of dots, near enough for a picture
local function addLines(f) f.CreateLine=function(self)
  local l,dots={},{} local c,t,a={1,1,1,1},1,{0,0}
  function l:SetDrawLayer(_,sub) l.sub=sub end function l:SetColorTexture(...) c={...} end function l:SetThickness(v) t=v end function l:SetStartPoint(_,_,x,y) a={x,y} end
  function l:Hide() for _,d in ipairs(dots) do d:Hide() end end function l:Show() end
  function l:SetEndPoint(_,_,x,y) local n=math.max(1,math.floor(((x-a[1])^2+(y-a[2])^2)^.5/7))
    for i=0,n do local d=dots[i+1] or f:CreateTexture(nil,"ARTWORK",nil,l.sub) dots[i+1]=d d:SetTexture("Interface\\Buttons\\WHITE8X8") d:SetVertexColor(c[1],c[2],c[3],c[4]) d:SetSize(t,t) d:ClearAllPoints() d:SetPoint("CENTER",f,"TOPLEFT",a[1]+(x-a[1])*i/n,a[2]+(y-a[2])*i/n) d:Show() end
    for i=n+2,#dots do dots[i]:Hide() end end
  return l end end
addLines(ns.Layer())
local function pins(what) ns.RebuildPins() local o={} for _,c in ipairs{ForgeAtlasLayer:GetChildren()} do if c:IsShown() and c[what] then o[#o+1]=c end end return o end
local function dump(n) os.execute("mkdir -p "..HERE.."harness_out") if WOW.dump then WOW.dump(HERE.."harness_out/"..n..".json") end end
local function names(z) local o={} for i,v in ipairs(z) do o[i]=v.name end return table.concat(o,", ") end

-- what helps
ok("Peacebloom often helps at 43, Earthroot too, Mageroyal is too hard",ns.GatherChance(182,"Peacebloom",43)==.75 and ns.GatherChance(182,"Earthroot",43)==.75 and ns.GatherChance(182,"Mageroyal",43)==nil)
ok("100 above and it's done",ns.GatherChance(182,"Peacebloom",101)==0 and ns.GatherChance(182,"Peacebloom",100)==.25)
local z=ns.GatherZones(182) print("  zones at 43: "..names(z))
local enemy,high=false,false for _,v in ipairs(z) do if ns.FACTIONS[v.map]=="Horde" then enemy=true end if v.lo and v.lo>25 then high=true end end
ok("no enemy or far too high zones",#z>=5 and not enemy and not high) ok("where you stand comes first when it's as good",z[1].map==1439)
ns.RebuildPins() ok("nothing known yet: the panel says so",ForgeAtlasGathering:IsShown() and #pins("stop")==0) dump("gather_empty")

-- GatherMate2's spots, read as you play
math.randomseed(7)
local GMN={[401]="Peacebloom",[402]="Silverleaf",[403]="Earthroot",[404]="Mageroyal",[405]="Briarthorn",[407]="Stranglekelp",[411]="Wilted Peacebloom"}
local db={} for _,m in ipairs{1439,1436,1429,1433} do db[m]={} end
local function put(m,id,n) for _=1,n do local a,r=math.random()*6.283,math.random() db[m][math.floor((.5+math.cos(a)*r*.36)*10000)*1000000+math.floor((.5+math.sin(a)*r*.42)*10000)*100]=id end end
put(1439,403,28) put(1439,404,54) put(1439,405,46) put(1439,407,51) put(1436,401,60) put(1436,402,40) put(1436,403,45) put(1436,404,30) put(1429,401,70) put(1429,411,20) put(1433,405,20)
local gm={GetNodesForZone=function(_,m,t) return pairs(t=="Herb Gathering" and db[m] or {}) end,DecodeLoc=function(_,id) return math.floor(id/1000000)/10000,math.floor(id%1000000/100)/10000 end,GetNameForNode=function(_,_,id) return GMN[id] end}
LibStub=function(n) if n=="AceAddon-3.0" then return {GetAddon=function(_,a) if a=="GatherMate2" then return gm end end} end end
ns.ForgetGatherCache()
z=ns.GatherZones(182) print("  zones with spots: "..names(z)) ok("a zone with many known spots leads",z[1].map==1436 or z[1].map==1439)
local plan=ns.GatherLoop(182,1439)
print(("  Darkshore at 43: %d stops, %d of %d spots, %d yards"):format(#plan.stops,plan.spots,plan.known,plan.yards))
local only=true for _,s in ipairs(plan.stops) do for _,n in ipairs(s.names) do only=only and n=="Earthroot" end end
ok("only what helps now",only and not plan.few)
local t0=os.clock() skill=60 local big=ns.GatherLoop(182,1439) print(("  at 60: %d stops, %d yards, %.0f ms"):format(#big.stops,big.yards,(os.clock()-t0)*1000))
local mage for _,s in ipairs(big.stops) do for _,n in ipairs(s.names) do if n=="Mageroyal" then mage=true end end end
ok("at 60 Mageroyal joins",mage) ok("a short trip: at most 30 stops and 7,000 yards",#big.stops<=30 and big.yards<=7000)
-- no two legs cross
local function cross(a,b,c,d) local function s(p,q,r) return (q.wx-p.wx)*(r.wy-p.wy)-(q.wy-p.wy)*(r.wx-p.wx) end return s(a,b,c)*s(a,b,d)<-1 and s(c,d,a)*s(c,d,b)<-1 end
local n,x=#big.stops,0 for i=1,n do for j=i+2,n do if not(i==1 and j==n) and cross(big.stops[i],big.stops[i%n+1],big.stops[j],big.stops[j%n+1]) then x=x+1 end end end ok("the loop never crosses itself",x==0)
skill=43
for _,m in ipairs{1436} do mapid=m ns.RebuildPins() dump("gather_westfall") local p=ns.GatherLoop(182,m) print(("  Westfall: %d stops, %d of %d spots, %d yards"):format(#p.stops,p.spots,p.known,p.yards)) end

-- a zone that's too hard yet says so, and offers one that isn't (the owner in Ashenvale at 43)
mapid=1440 ns.RebuildPins() ns.PaintGathering() do local G=ForgeAtlasGathering
ok("too hard yet: says what's first and when",G.loop:GetText():find("nothing here raises your skill yet. The first is Mageroyal, at 50",1,true)) ok("  and offers a zone with a loop, instead of a grey button",G.best:IsShown() and not G.go:IsShown() and G.best.fs:GetText():find("'s loop",1,true)) print("  "..G.best.fs:GetText())
dump("gather_toohard") G.best.onClick() end
skill=299 mapid=1438 ns.RebuildPins() ns.PaintGathering() ok("outgrown: says so",ForgeAtlasGathering.loop:GetText():find("no longer raises")) skill=43
-- following it
here,mapid=1436,1436 ns.CheckGathering()
ok("starts",ns.StartGathering(182,1436)) local r=ns.GatherRoute() local first=r.i
local best=1e9 for _,s in ipairs(r.plan.stops) do local _,a,b=world(1436,px,py) best=math.min(best,((s.wx-a)^2+(s.wy-b)^2)^.5) end
local _,a,b=world(1436,px,py) local s=r.plan.stops[r.i] ok("from the stop nearest you",math.abs(((s.wx-a)^2+(s.wy-b)^2)^.5-best)<.1)
ok("the arrow leads there",ns.ArrowTarget()==r.target and ns.ArrowTarget().x==s.wx)
dump("gather_on")
local function walk(st) px,py=st.x,st.y local t=ns.ArrowTarget() return t.step(world(here,px,py)) end
ok("far from it: stays",not ns.ArrowTarget().step(0,9e5,9e5))
walk(s) ok("reached: on to the next, the arrow never stops",ns.GatherRoute().i==first%#r.plan.stops+1 and ns.ArrowTarget()==ns.GatherRoute().target)
local skipTo=r.plan.stops[(r.i)%#r.plan.stops+1] walk(skipTo) ok("walking straight to the one after skips ahead",r.i==(first+2)%#r.plan.stops+1 or r.i>0 and r.plan.stops[r.i]~=skipTo)
for _=1,#r.plan.stops*2 do walk(r.plan.stops[r.i]) end ok("round and round",ns.GatherRoute()~=nil)
-- skill grows
local before=ns.ArrowTarget() skill=50 ns.CheckGathering()
ok("Mageroyal is announced, and the leg you're on doesn't change",said[#said]:find("Mageroyal") and ns.ArrowTarget()==before)
walk(ns.GatherRoute().plan.stops[ns.GatherRoute().i]) mage=false for _,q in ipairs(ns.GatherRoute().plan.stops) do for _,n in ipairs(q.names) do mage=mage or n=="Mageroyal" end end
ok("at the next stop it's in the loop",mage and ns.ArrowTarget()~=before)
local was=#said skill=51 ns.CheckGathering() ok("a point that changes nothing says nothing",#said==was)
skill=75 ns.CheckGathering() ok("the cap is said once",said[#said]:find("cap of 75")) was=#said ns.CheckGathering() ok("...only once",#said==was) dump("gather_cap")
local where ns.GuideToTrainer=function(l,rk) where={l,rk} return {name="Trainer",zone="Stormwind City"} end ForgeAtlasGathering.trainer.onClick() ok("cap: the arrow to a Journeyman trainer",where[1]==182 and where[2]==2)
max=150 skill=101 ns.CheckGathering() ok("what no longer helps is said",table.concat(said," "):find("Peacebloom and Silverleaf no longer raises") or table.concat(said," "):find("no longer raise"))
skill=43 max=75 ns.CheckGathering()
-- the arrow sent elsewhere, then back
ns.GuideTo({name="A quest",cont=0,x=1,y=1}) local _,wait=ns.GatherRoute() ok("sent elsewhere: it waits",wait) ns.PaintGathering() ok("the panel offers to carry on",ForgeAtlasGathering.go.fs:GetText()=="Carry on")
ForgeAtlasGathering.go.onClick() _,wait=ns.GatherRoute() ok("and carries on",not wait) ForgeAtlasGathering.go.onClick() ok("stop puts the arrow away",not ns.GatherRoute() and not ns.ArrowTarget())
-- every herb
skill=120 max=150 local some=ns.GatherLoop(182,1436) ns.db.gatherEvery=true local every=ns.GatherLoop(182,1436) ok("every herb: more than the ones that help",every.known>some.known) ns.db.gatherEvery=false skill=43 max=75

-- noting what you gather
LibStub=nil ns.ForgetGatherCache() here,mapid=1439,1439
local function pick(name,id,x,y) px,py=x,y WOW.fire("UNIT_SPELLCAST_SENT","player",name,"g",id) WOW.fire("UNIT_SPELLCAST_SUCCEEDED","player","g",id) end
local function own() local c=0 for _ in pairs(ns.db.gatherSpots and ns.db.gatherSpots.herbs and ns.db.gatherSpots.herbs[1439] or {}) do c=c+1 end return c end
pick("Earthroot",2366,.50,.50) ok("a herb is noted",own()==1) pick("Earthroot",2366,.501,.501) ok("the same one again isn't",own()==1)
pick("Peacebloom",9999,.52,.5) ok("another rank of the spell, by name",own()==2) pick("Peacebloom Bandit",133,.6,.6) ok("a spell on a mob isn't gathering",own()==2)
pick("Stunted Silverleaf",2366,.60,.60) ok("a stunted one is the same herb",own()==3)
here=9001 pick("Earthroot",2366,.7,.7) ok("in a cave: the zone's own map",own()==4) here=1439
pick("Copper Vein",2575,.3,.3) ok("ore goes with the ores",own()==4 and next(ns.db.gatherSpots.ores[1439]))
for i=1,340 do pick("Earthroot",2366,.02+(i%31)/32,.02+(i%11)/12) end ok("a zone's list has an end",own()<=300) print("  kept",own())
-- learning when a herb stops helping
ns.db.gatherLearn=nil skill=70 for _=1,13 do pick("Peacebloom",2366,.1,.1) end ok("a dozen without a point: it's stopped helping",ns.GatherChance(182,"Peacebloom",70)==0)
skill=71 ns.CheckGathering() ok("...and one point puts it back",ns.GatherChance(182,"Peacebloom",71)==.25)
ns.db.gatherLearn=nil skill=104 ns.CheckGathering() max=150 pick("Peacebloom",2366,.1,.1) skill=105 ns.CheckGathering() ok("a point past 100 above: it still helps",ns.GatherChance(182,"Peacebloom",105)==.25)
ns.db.gatherLearn=nil skill=43 max=75

-- the continent, both professions, Hide and Fold
LibStub=function(n) return {GetAddon=function() return gm end} end ns.ForgetGatherCache() ore=30
mapid=1415 local m=pins("zoneMark") ok("the best zones are numbered on the continent",#m>=2 and m[1].label:GetText():find("^%d%. ")) m[1].enter(m[1]) dump("gather_continent")
m[1].click(m[1]) ok("click opens the zone",mapid==m[1].zoneMark.map or mapid~=1415) mapid=1436 ns.PaintGathering() ok("both professions: two buttons",ForgeAtlasGathering.kinds[2]:IsShown())
ForgeAtlasGathering.kinds[2].onClick(ForgeAtlasGathering.kinds[2]) ok("ores",ns.db.gatherKind=="ores") dump("gather_ores") ns.db.gatherKind="herbs"
local p=pins("stop") ok("a stop's click starts there",#p>0) p[2].enter(p[2]) p[2].click(p[2]) ok("...from that stop",ns.GatherRoute().i==p[2].number) ns.StopGathering()
ns.Set("gatherFold",true) dump("gather_fold") local h=ForgeAtlasGathering:GetHeight() ns.Set("gatherFold",false) ok("folded is shorter",h<ForgeAtlasGathering:GetHeight()-100)
local bar=CreateFrame("Button",nil,canvas) bar:SetSize(70,20) bar:SetPoint("BOTTOMLEFT",4,2) ns.ToggleLayers(bar) dump("gather_layers") bar:Hide() ns.ToggleLayers(bar)
ForgeAtlasGathering.shut.onClick() ok("hidden: nothing left on the map",not ForgeAtlasGathering:IsShown() and #pins("stop")==0)
ns.db.gatherRoute=true skill=nil ore=nil local PROFS=GetProfessions GetProfessions=function() end ns.RebuildPins() ok("no gathering profession: one line, no error",ForgeAtlasGathering:IsShown()) dump("gather_none")
-- the built-in spots: a folder of its own, loaded once and only when a route asks
do local loads=0
LibStub=nil C_AddOns.LoadAddOn=function(n) if n=="ForgeAtlas_Spots" then loads=loads+1 dofile(HERE.."../ForgeAtlas_Spots/Spots.lua") return true end end
ns.StopGathering() ns.db.gatherSpots=nil ns.db.gatherLearn=nil ns.db.gatherKind="herbs" skill,max,ore=43,75,nil GetProfessions=PROFS
assert(loadfile(D.."Gathering.lua"))("ForgeAtlas",ns) ForgeAtlasGathering:Hide() ForgeAtlasGathering=nil ns.StartGather() here,mapid=1439,1439 ok("not loaded before it's needed",loads==0)
local t=os.clock() local z=ns.GatherZones(182) print(("  built in only: %s; %.0f ms the first time"):format(names(z),(os.clock()-t)*1000))
ns.ForgetGatherCache() t=os.clock() ns.GatherZones(182) print(("  %.1f ms after picking one"):format((os.clock()-t)*1000))
ok("loaded once",loads==1)
local with=0 for _,m in ipairs{1439,1436,1429,1438,1432,1433} do t=os.clock() local p=ns.GatherLoop(182,m) if p and #p.stops>=3 then with=with+1 end
  print(("  %s at 43: %s"):format(NAMES[m],p and ("%d stops, %d of %d spots, %d yards, %.0f ms"):format(#p.stops,p.spots,p.known,p.yards,(os.clock()-t)*1000) or "none")) end
ok("loops at 43 with no other addon",with>=4)
local p=ns.GatherLoop(182,1439) here,mapid=1439,1439 ns.RebuildPins() ns.PaintGathering() dump("gather_builtin")
-- the same spots known from GatherMate2 too: no more of them than before
local n=p.known local same={} for x,y in ForgeAtlasSpots[1439].Earthroot:gmatch("(%w%w)(%w%w)") do same[tonumber(x,36)*10*1000000+tonumber(y,36)*10*100]=403 end
LibStub=function() return {GetAddon=function() return {GetNodesForZone=function(_,m,t) return pairs(m==1439 and t=="Herb Gathering" and same or {}) end,DecodeLoc=gm.DecodeLoc,GetNameForNode=gm.GetNameForNode} end} end
ns.ForgetGatherCache() local q=ns.GatherLoop(182,1439) print("  known",n,"with GatherMate2 as well",q.known) ok("a spot both know counts once",math.abs(q.known-n)<=n*.05)
for m,z in pairs(ForgeAtlasSpots) do for name in pairs(z) do if not (ns.HERB_SKILL[name] or ns.ORE_SKILL and ns.ORE_SKILL[name]) then ok("a name Atlas doesn't know: "..name,not ns.ORE_SKILL) end end end
end

ok("no errors",#WOW.errors==0) for i=1,math.min(5,#WOW.errors) do print(WOW.errors[i]) end
if bad>0 then os.exit(1) end
