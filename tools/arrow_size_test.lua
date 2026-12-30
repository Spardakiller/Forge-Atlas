-- The on-screen arrow starts at the same size on a screen whatever the UI Scale, and picked sizes stay. Needs forge-library next to this repo.
local HERE=(arg[0]:match("^(.*/)")) or "./"; local ROOT=HERE.."../../"
local H=ROOT.."forge-library/tools/harness/"
dofile(H.."wow.lua")
C_AddOns={GetAddOnMetadata=function() return "1.18.0" end}
local RR=WOW.rect local function rect(f) local r=RR(f) return r.l or r[1],r.t or r[2],r.r or r[3],r.b or r[4] end
for _,f in ipairs{"Suite.lua","WhatsNew.lua","Settings.lua"} do assert(loadfile(ROOT.."forge-library/ForgeLibrary/"..f))("ForgeLibrary",{}) end
WOW.fire("ADDON_LOADED","ForgeLibrary") WOW.fire("PLAYER_LOGIN") ForgeUI.PickTheme("starforge")
WOW.methods.GetCenter=function(self) local l,t,r,b=rect(self) local k=768/1080/(self.GetScale and self:GetScale() or 1) return (l+r)/2*k,(1080-(t+b)/2)*k end
WOW.methods.SetAttribute=function(s,k,v) s.attr=s.attr or {} s.attr[k]=v end WOW.methods.GetAttribute=function(s,k) return s.attr and s.attr[k] end WOW.tick=WOW.tick or function(dt) for _,f in ipairs{ForgeAtlasArrow} do if f:IsShown() then f:GetScript("OnUpdate")(f,dt) end end end
CreateVector2D=function(x,y) return {x=x,y=y} end
local combat,pos=false,{x=.5,y=.5}
InCombatLockdown=function() return combat end
C_Map={GetBestMapForUnit=function() return 1415 end,GetMapInfo=function() return {mapType=2} end,GetPlayerMapPosition=function() return pos end,GetWorldPosFromMapPos=function(m,p) return 0,{x=-1000*p.y,y=-1500*p.x} end}
GetPlayerFacing=function() return 0 end
local said={}
local ns={U=ForgeUI,ADDON="ForgeAtlas",Theme=function() return ForgeUI.theme or ForgeUI.Theme and ForgeUI.Theme() or {} end,IsSecret=function() return false end,XY=function(v) if v then return v.x,v.y end end,Say=function(t) said[#said+1]=t end,
 db={arrowSize=1.3,arrowLook="theme"},FLIGHTS={nodes={},paths={}},Gem=function() return .7,.4,1 end,LineSet=function() return {} end}
local D=HERE.."../ForgeAtlas/"
assert(loadfile(D.."Data/Rares.lua"))("ForgeAtlas",ns)
for _,f in ipairs{"Rares.lua","Plan.lua"} do assert(loadfile(D..f))("ForgeAtlas",ns) end
local bad=0
local function ok(l,c) if not c then bad=bad+1 end print(c and "ok" or "FAIL",l) end
local mapid,e=next(ns.RARES) e=e[1]
local t=ns.RareTarget(e,mapid) ok("rare has mob",t.mob==e[2])
local tm,te for m,l in pairs(ns.TREASURES) do if l[1] then tm,te=m,l[1] end end ok("treasure has none",ns.RareTarget(te,tm).mob==nil)
ns.GuideTo({name="Place",cont=0,x=-900,y=-900}) ok("no button for places",ForgeAtlasArrowTarget==nil)
ns.GuideTo({name="Ro'Bark",mob="Ro'Bark",cont=0,x=-900,y=-900})
local h,a=ForgeAtlasArrowTarget,ForgeAtlasArrow
ok("button up",h and h:IsShown() and h:GetAttribute("macrotext1")=="/targetexact Ro'Bark")
local function same() local l,t2,r,b=rect(a) local L,T,R,B=rect(h) print(l,t2,r,b,"|",L,T,R,B) return L<=l+1 and R>=r-1 and math.abs(T-t2)<2 and math.abs(B-b)<2 and R-L>r-l+50 end
ok("covers arrow and plate",same())
ns.db.arrowPos={"CENTER","BOTTOMLEFT",UIParent:GetWidth()-40,200} ns.PlaceArrow() WOW.tick(.1) ok("follows, plate on the left",(function() local l,_,r=rect(a) local L,_,R=rect(h) return math.abs(R-r)<2 and L<l-50 end)())
pos={x=.6,y=.9} WOW.tick(.1) ok("stays on arrival",a:IsShown() and a.dist:GetText()=="here: click to target")
UnitName=function() return "Someone" end h:GetScript("PostClick")(h,"LeftButton",false) WOW.advance(1) ok("says not in sight",(said[#said] or ""):find("in sight"))
local n=#said UnitName=function() return "Ro'Bark" end h:GetScript("PostClick")(h,"LeftButton",false) WOW.advance(1) ok("quiet when targeted",#said==n)
WOW.fire("PLAYER_REGEN_DISABLED") combat=true ok("away in a fight",not h:IsShown())
local touched=false for _,k in ipairs{"Show","Hide","SetPoint","SetAttribute","ClearAllPoints","SetSize"} do local o=h[k] h[k]=function(...) if combat then touched=true end return o(...) end end
ns.GuideTo(nil) ns.GuideTo({name="B",mob="B",cont=0,x=0,y=0}) WOW.tick(.1) ok("untouched in the fight",not touched)
combat=false WOW.fire("PLAYER_REGEN_ENABLED") ok("back after it, new mob",h:IsShown() and h:GetAttribute("macrotext1")=="/targetexact B")
h:GetScript("OnMouseUp")(h,"RightButton") ok("right-click puts both away",not a:IsShown() and not h:IsShown())
ns.GuideTo({name="Place",cont=0,x=-900,y=-900}) WOW.tick(.1) ok("others still go on arrival",not a:IsShown())
ns.db.arrowPos=nil
for _,v in ipairs{{1920,1080,1},{1920,1080,.71},{2560,1440,.64},{3840,2160,1}} do
 GetPhysicalScreenSize=function() return v[1],v[2] end UIParent.scale=v[3] UIParent.w,UIParent.h=v[1]/v[2]*768/v[3],768/v[3]
 ns.db.arrowSize=1 ns.db.arrowUnits=nil WOW.fire("UI_SCALE_CHANGED")
 local px=54*a:GetScale()*v[3]*v[2]/768 print(v[1],v[2],v[3],"arrow",px) ok("arrow size",px/v[2]<=.051 and px/v[2]>.03) end
UIParent.scale=1 ns.db.arrowSize=1.3 ns.db.arrowUnits=nil ns.PlaceArrow() ok("old pick as it was",math.abs(a:GetScale()-1.3)<.001) ns.PlaceArrow() ok("once",math.abs(a:GetScale()-1.3)<.001)
-- the dragon compass
local OUT=HERE.."harness_out/"
UIParent.w,UIParent.h=1920/1080*768,768 GetPhysicalScreenSize=function() return 1920,1080 end
local facing=0 GetPlayerFacing=function() return facing end
ns.db.arrowSize=1 ns.db.arrowUnits=2 ns.db.arrowPos=nil ns.db.arrowLook="dragon" ns.ArrowLook()
pos={x=.5,y=.5} ns.GuideTo({name="The Blackwood Corrupted",kind="place",cont=0,x=-500,y=-2150}) WOW.tick(.1)
ok("dragon: its words and arrow",a.dist:GetText()=="1.4k yards" and a.dplate:IsShown() and a.dface:IsShown() and not a.plate:IsShown() and not a.face:IsShown())
local px=92*a:GetScale() ok("dragon: no bigger than a tenth of the screen",px*1080/768/1080<=.1)
if WOW.dump then WOW.dump(OUT.."arrow_dragon.json") end local l,t3,r,b=rect(a) print("dragon box",l,t3,r,b)
local _,_,pr=rect(a.dplate) local _,_,nr=rect(a.name) ok("dragon: the name fits",nr<pr-10)
facing=math.pi/2 WOW.tick(.1) ok("dragon: N turns against you",math.abs((a.card.rotation or 0)+math.pi/2)<.01)
ns.GuideTo({name="Ro'Bark the Very Long Named Rare of Hillsbrad",mob="Ro'Bark",cont=0,x=-900,y=-900}) WOW.tick(.1) ok("dragon: a rare's skull",a.kind=="rare" and h:IsShown()) ok("dragon: button covers it",same())
_,_,pr=rect(a.dplate) _,_,nr=rect(a.name) ok("dragon: a long name fits",nr<pr-10) if WOW.dump then WOW.dump(OUT.."arrow_dragon_long.json") end
ns.db.arrowPos={"CENTER","BOTTOMLEFT",UIParent:GetWidth()-60,300} ns.PlaceArrow() WOW.tick(.1) local L=rect(a.dplate) l=rect(a) ok("dragon: mirrored at the edge",L<l) if WOW.dump then WOW.dump(OUT.."arrow_dragon_left.json") end
ns.db.arrowPos=nil ns.db.arrowLook="theme" ns.ArrowLook() ok("back to the theme's",a.plate:IsShown() and not a.dplate:IsShown() and a.name:GetText()~="")
print("errors",#WOW.errors,WOW.errors[1])
os.exit(bad==0 and #WOW.errors==0 and 0 or 1)
