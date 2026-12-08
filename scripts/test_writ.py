"""Offline behavior tests; never claims native game acceptance."""
import argparse,json,sys
from pathlib import Path
p=argparse.ArgumentParser();p.add_argument('--source',type=Path);p.add_argument('--lua-module',type=Path);p.add_argument('--preview',type=Path)
p.add_argument('--atlas-layout',type=Path,help='Write the Suggestions layout HTML')
p.add_argument('--preview-media',type=Path,help='Offline PNG derivatives used only for a layout proof');a=p.parse_args()
root=Path(__file__).resolve().parents[1];source=a.source or root/'WritCompass'
if a.lua_module:sys.path.insert(0,str(a.lua_module))
from lupa.lua51 import LuaRuntime
L=LuaRuntime(unpack_returned_tuples=True);W=L.table();L.globals().W=W;checks=[]
def load(n):L.execute((source/n).read_text(encoding='utf-8'),'WritCompass',W)
def check(name,body):L.execute(body);checks.append(name)
for n in ['Catalog.lua','Model.lua']:load(n)
check('All 150 writs, supply IDs, rep and continent completeness','''
local n,c=0,{}
for id,q in pairs(W.Catalog)do n=n+1;c[q.continent]=(c[q.continent]or 0)+1;assert(id==q.id and q.rep>0 and #q.items>=2)
 local writs=0;for _,i in ipairs(q.items)do assert(i.id>0 and i.count>0);if i.writ then writs=writs+1 end end;assert(writs==1)
 if q.x then assert(q.map and q.y and q.x>0 and q.x<=100 and q.y>0 and q.y<=100)end
end
assert(n==150 and c['Eastern Kingdoms']==80 and c.Kalimdor==68 and c.Unresolved==2)
assert(W.Catalog[94004].items[1].id==264011)
''')
check('Money handles missing, negative and copper carry','assert(W.Money(nil)=="?" and W.Money(-10501)=="-1g 05s 01c" and W.Money(9999.9)=="1g 00s 00c")')
check('Rep not double counted across faction records','''
S={active={},completed={},quantities={}}
local t=W.Totals({94257},S,function()return 100 end,function()return 0,0 end)
assert(t.rep==125 and t.gold==9900 and t.full==200 and t.missing==200)
''')
check('Missing prices produce incomplete totals rather than zero-cost fiction','''
local t=W.Totals({94257},S,function()return nil end,function()return 0,0 end)
assert(t.unpriced==2 and t.missingUnpriced==2 and t.full==0)
''')
check('Bank never silently reduces bag shopping shortage','''
local t=W.Totals({94257},S,function()return 100 end,function()return 0,10 end)
assert(t.short==2 and t.bank==2 and t.missing==200)
''')
check('Live quantities override provisional values and gate readiness','''
local q=W.Catalog[94212];S.active[q.id]=true
assert(not W.Ready(q,S,function()return 100 end))
S.quantities[q.id]={};for _,i in ipairs(q.items)do S.quantities[q.id][i.id]=3 end
assert(not W.Ready(q,S,function()return 2 end));assert(W.Ready(q,S,function()return 3 end))
local t=W.Totals({q.id},S,function()return 7 end,function()return 2 end)
assert(t.provisional==0 and t.full==42 and t.missing==14)
''')
check('Shared supplies are allocated once across selected writs','''
W.Catalog[1]={id=1,rep=75,tier='Journeyman',items={{id=50,count=5,name='Shared',confirmed=true}}}
W.Catalog[2]={id=2,rep=75,tier='Journeyman',items={{id=50,count=8,name='Shared',confirmed=true}}}
local t=W.Totals({1,2},S,function()return 10 end,function()return 6 end)
assert(#t.rows==1 and t.rows[1].short==7 and t.missing==70 and t.full==130)
W.Catalog[1]=nil;W.Catalog[2]=nil
''')
check('Continent route separation, unresolved retention and duplicate-free coverage','''
local all={};for id in pairs(W.Catalog)do all[#all+1]=id end
for _,c in ipairs({'Kalimdor','Eastern Kingdoms'})do
 local p=W.Optimize(all,c,nil,false);local seen={}
 for _,id in ipairs(p.ids)do assert(W.Catalog[id].continent==c and not seen[id]);seen[id]=true end
 assert(#p.ids==(c=='Kalimdor'and 68 or 80))
 for _,s in ipairs(p.stops)do for _,id in ipairs(s.ids)do assert(seen[id] and W.Catalog[id].hubID==s.id)end end
end
local p=W.Optimize(all,'Unresolved');assert(#p.ids==0 and #p.unresolved==2)
''')
check('Direction reversal and deterministic route despite unordered input','''
local ids=W.Suggest('Kalimdor',S,function()return 0 end,'catalog');local reverse={};for i=#ids,1,-1 do reverse[#reverse+1]=ids[i]end
local a=W.Optimize(ids,'Kalimdor');local b=W.Optimize(reverse,'Kalimdor');assert(#a.ids==#b.ids)
for i,id in ipairs(a.ids)do assert(id==b.ids[i])end
local r=W.Optimize(ids,'Kalimdor',nil,true);assert(r.stops[1].id==a.stops[#a.stops].id)
''')
check('Empty and singleton routes do not crash','assert(#W.Optimize({},"Kalimdor").ids==0 and #W.Optimize({94324},"Kalimdor").ids==1)')
check('Daily completed suppressed but current accepted wins','''
S.completed[94324]=true;S.active[94324]=nil
for _,id in ipairs(W.Suggest('Kalimdor',S,function()return 0 end,'catalog'))do assert(id~=94324)end
S.active[94324]=true;local found=false;for _,id in ipairs(W.Suggest('Kalimdor',S,function()return 0 end,'accepted'))do if id==94324 then found=true end end;assert(found)
''')
L.execute((root/'scripts/widget_fixture.lua').read_text(encoding='utf-8'))
L.execute('''
local m=getmetatable(UIParent).__index
function m:SetShown(v)if v then self:Show()else self:Hide()end end
function m:SetBackdropBorderColor(...)self.border={...}end
function m:SetBackdrop(config)self.backdrop=config end
function m:SetBackdropColor(...)self.background={...}end
local oldHeight=m.SetHeight
function m:SetResizeBounds(...)self.bounds={...}end
function m:SetHeight(height)
 if self.bounds then height=math.max(self.bounds[2],math.min(self.bounds[4],height))end
 oldHeight(self,height)
end
function m:SetResizable(v)self.resizable=v end
function m:StartSizing()end
function m:GetPoint()for _,p in pairs(self.anchors)do return p.point,p.relative,p.relativePoint,p.x,p.y end end
function GameTooltip:SetText(s)self.title=s end
function GetTime()return 100 end
function InCombatLockdown()return false end
Tickers={};C_Timer.NewTicker=function(_,fn)table.insert(Tickers,fn)end
C_Map.GetPlayerMapPosition=function()return {x=.5,y=.5}end
function Fire(e,arg)for _,f in ipairs(Frames)do if f.events[e]and f.scripts.OnEvent then f.scripts.OnEvent(f,e,arg)end end end
function Flush()local t=Timers;Timers={};for _,fn in ipairs(t)do fn()end end
''')
for n in ['Client.lua','Navigation.lua','Atlas.lua','UI.lua']:load(n)
check('Cold start standalone, no TSM/TomTom and empty quest log','Fire("ADDON_LOADED","WritCompass");assert(W.HUD and W.Planner and W.DB.width==300 and W.DB.scale==.9 and W.DB.schema==1)')
check('All planner tabs build and repaint with missing quotes','''
W.ShowPlanner();for _,tab in ipairs({'Catalog','Suggestions','Route','Supplies','Favorites','Settings'})do W.Planner.tab=tab;W.RefreshUI()end
assert(#Frames<500)
''')
check('Favorites are copied, per-continent and survive current selection edits','''
W.DB.continent='Kalimdor';W.DB.selected={[94324]=true,[94212]=true}
W.SaveFavorite('Run');assert(#W.DB.favorites.Run.ids==1)
W.DB.selected={};W.LoadFavorite('Run');assert(W.DB.selected[94324]and not W.DB.selected[94212])
W.DB.selected[94324]=nil;assert(W.DB.favorites.Run.ids[1]==94324);W.LoadFavorite('Run')
''')
check('Manual prices work without TSM and can be cleared; reject invalids','''
assert(W.SetPrice(246948,'1.2345'));assert(W.Price(246948)==12345)
assert(not W.SetPrice(246948,'-1'));assert(not W.SetPrice(246948,'bad'));assert(W.Price(246948)==12345)
assert(W.SetPrice(246948,''));assert(W.Price(246948)==nil)
''')
check('Optional TSM failure safe, quote cache and source value','''
TSM_API={GetCustomPriceValue=function()error('unavailable')end};W.PriceCache={};assert(W.Price(246948)==nil)
TSM_API.GetCustomPriceValue=function(s,i)assert(s=='dbmarket'and i=='i:246948');return 456 end
W.PriceCache={};assert(W.Price(246948)==456);TSM_API=nil;W.PriceCache={}
''')
check('Live objective IDs, bag events and accepted readiness','''
Log={{questID=94324}};Objectives[94324]={{type='item',objectID=264124,numRequired=1},{type='item',objectID=246948,numRequired=2}}
Inventory[264124]=1;Inventory[246948]=1;Fire('QUEST_LOG_UPDATE');Flush()
assert(W.State.active[94324]and W.State.quantities[94324][246948]==2 and not W.Ready(W.Catalog[94324],W.State,W.Count))
Inventory[246948]=2;Fire('BAG_UPDATE_DELAYED');Flush();assert(W.Ready(W.Catalog[94324],W.State,W.Count))
''')
check('Start saves active route without purchase calls; pause clears target','''
W.Start();assert(W.DB.route.ids[1]==94324 and W.Target.id==94324)
W.DB.route.paused=true;W.NavigateNext();assert(W.Target==nil)
W.DB.route.paused=false;W.NavigateNext();assert(W.Target.id==94324)
''')
check('Turn-in advances, clears pin and keeps favorite template','''
Fire('QUEST_TURNED_IN',94324);assert(#W.DB.route.ids==0 and not W.Target and W.DB.journal[1].id==94324)
assert(W.DB.favorites.Run.ids[1]==94324)
''')
check('Unknown coordinates never create waypoint guesses','''
W.DB.route={ids={94342},continent='Unresolved'};W.NavigateNext();assert(W.Target==nil)
''')
check('Nearby player does not auto-complete a quest','''
W.DB.route={ids={94324},continent='Kalimdor'};W.NavigateNext();MapNow=1452
C_Map.GetPlayerMapPosition=function()return{x=.648,y=.332}end
assert(W.Bearing():find('turn in to advance',1,true)and #W.DB.route.ids==1)
''')
check('Standalone map pin persists while HUD hidden and obeys shown map','''
WorldMapFrame=CreateFrame('Frame',nil,UIParent);WorldMapFrame.canvas=CreateFrame('Frame',nil,WorldMapFrame);WorldMapFrame.canvas:SetSize(1000,600)
function WorldMapFrame:GetCanvas()return self.canvas end
function WorldMapFrame:GetMapID()return MapNow end
W.HUD:Hide();for _,fn in ipairs(Tickers)do fn()end;assert(W.MapPin:IsShown())
MapNow=1416;for _,fn in ipairs(Tickers)do fn()end;assert(not W.MapPin:IsShown());W.HUD:Show()
''')
check('Defer preserves all route items and replan keeps only same-continent','''
W.DB.route={ids={94324,94261},continent='Kalimdor'};W.Defer();assert(W.DB.route.ids[1]==94261 and W.DB.route.ids[2]==94324)
W.RefreshRoute();assert(#W.DB.route.ids==2)
''')
check('Repeated wheel and scrollbar movements reuse pooled frames','''
W.DB.continent='Kalimdor';W.ApplySuggestion('catalog');W.Planner.tab='Supplies';W.RefreshUI();local before=#Frames
for i=1,30 do W.Planner.scroll:SetValue(i%8+1)end
assert(#Frames==before)
''')
check('Search treats Lua pattern characters as literals','''
W.Planner.search='[';W.Planner.tab='Catalog';W.RefreshUI();assert(W.Planner.empty:IsShown());W.Planner.search=''
''')
check('Compass alone occupies a square and stop card respects saved width and opacity','''
W.DB.collapsed=true;W.ApplyHUD();local h=W.HUD
assert(h:GetWidth()==44 and h:GetHeight()==44 and not h.body:IsShown() and not h.backdrop)
W.DB.collapsed=false;W.DB.width=300;W.DB.opacity=.5;W.ApplyHUD()
assert(h:GetWidth()==44 and h.body:GetWidth()==300 and h.body:IsShown() and h.alpha==.5)
assert(h.body.anchors.TOPLEFT.relative==h and h.body.anchors.TOPLEFT.relativePoint=='BOTTOMLEFT')
assert(h.gps.anchors.TOP.relative==h.body and h.gps.anchors.TOP.relativePoint=='BOTTOM')
''')
check('Compass left click toggles the card and right click opens planner even when collapsed','''
local h=W.HUD;h.scripts.OnClick(h,'LeftButton');assert(W.DB.collapsed and not h.body:IsShown())
W.Planner:Hide();h.scripts.OnClick(h,'RightButton');assert(W.Planner:IsShown() and not h.body:IsShown())
h.scripts.OnClick(h,'LeftButton');assert(not W.DB.collapsed and h.body:IsShown())
SlashCmdList.WRITCOMPASS('hide');assert(not h:IsShown()and W.DB.hidden)
SlashCmdList.WRITCOMPASS('hud');assert(h:IsShown()and not W.DB.hidden)
''')
check('Planner minimize and slash recovery keep the route and favorites intact','''
local route=W.DB.route;local favorite=W.DB.favorites.Run
W.Planner.minimize.scripts.OnClick();assert(not W.Planner:IsShown()and W.HUD:IsShown()and not W.HUD.body:IsShown())
assert(W.DB.route==route and W.DB.favorites.Run==favorite)
SlashCmdList.WRITCOMPASS('reset');assert(not W.HUD.body:IsShown() and W.DB.width==300 and W.DB.scale==.9)
SlashCmdList.WRITCOMPASS('min');assert(W.DB.collapsed)
W.HUD.scripts.OnClick(W.HUD,'LeftButton');assert(W.HUD.body:IsShown())
''')
check('Old default size migrates once while customized size and position persist','''
local original=W.DB;local oldHUD,oldPlanner=W.HUD,W.Planner
WritCompassDB={width=350,scale=1,position={point='TOPLEFT',relative='TOPLEFT',x=15,y=-30},favorites={Saved={ids={94324},continent='Kalimdor'}}}
Fire('ADDON_LOADED','WritCompass');assert(W.DB.width==300 and W.DB.scale==.9 and W.DB.position.x==15 and W.DB.favorites.Saved)
W.HUD:Hide();W.Planner:Hide()
WritCompassDB={width=390,scale=.75,compactLayout=true};Fire('ADDON_LOADED','WritCompass')
assert(W.DB.width==390 and W.DB.scale==.75)
W.HUD:Hide();W.Planner:Hide();W.HUD=oldHUD;W.Planner=oldPlanner;W.DB=original;WritCompassDB=original
''')
check('Every catalog row and supply action can be visited without state errors','''
W.ShowPlanner('browse')
for _,cont in ipairs(W.Continents)do W.DB.continent=cont;W.DB.selected={}
 for id,q in pairs(W.Catalog)do if q.continent==cont then W.DB.selected[id]=true end end
 for _,tab in ipairs({'Catalog','Suggestions','Route','Supplies'})do W.Planner.tab=tab;W.Planner.offset=0;W.RefreshUI();local limit=W.Planner.limit
  for offset=0,limit do W.Planner.scroll:SetValue(offset)
   for _,r in ipairs(W.Planner.rows)do if r:IsShown()then if r.scripts.OnEnter then r.scripts.OnEnter(r)end end end
  end
 end
end
''')
check('Native world coordinates support starts outside visited maps','''
local q=W.Catalog[94324];local oldwx=q.wx
function CreateVector2D(x,y)return{x=x,y=y}end
C_Map.GetWorldPosFromMapPos=function(map,v)return 1,{x=map+v.x,y=v.y}end
W.WorldPrepared=nil;W.DB.continent='Kalimdor';W.DB.selected={[94324]=true};local plan=W.Plan()
assert(q.wx and q.instance==1 and #plan.ids==1)
C_Map.GetWorldPosFromMapPos=nil;CreateVector2D=nil
for _,item in pairs(W.Catalog)do item.wx=nil;item.wy=nil;item.instance=nil end
''')
L.execute('''
function ClickVisible(button)
 local parent=button
 while parent do assert(parent:IsShown(), 'Clicked a hidden control');parent=parent:GetParent() end
 assert(button:IsEnabled(),'Clicked a disabled control')
 button.scripts.OnClick(button)
end
''')
check('Idle My writs finds accepted deliveries and preserves existing picks','''
Log={{questID=94324}};Done={};Inventory={};Fire('QUEST_LOG_UPDATE');Flush()
W.DB.route=nil;W.NavigateNext();W.DB.selected={[94004]=true};W.DB.continent='Eastern Kingdoms';W.RefreshUI()
assert(W.HUD.myWrits:IsShown() and not W.HUD.map:IsShown())
ClickVisible(W.HUD.myWrits)
local f=W.Planner
assert(f:IsShown() and f.tab=='Catalog' and f.filter=='accepted' and W.DB.continent=='Kalimdor')
assert(#f.matches==1 and f.matches[1].id==94324 and W.DB.selected[94004] and not W.DB.selected[94324])
ClickVisible(f.add);assert(W.DB.selected[94324] and W.DB.selected[94004] and not f.add:IsEnabled())
''')
check('Ready filter is live and search has an explicit recovery action','''
local f=W.Planner;ClickVisible(f.actions[3]);assert(f.empty:IsShown() and not f.add:IsEnabled())
for _,i in ipairs(W.Catalog[94324].items)do Inventory[i.id]=5 end
Fire('BAG_UPDATE_DELAYED');Flush();assert(#f.matches==1 and f.rows[1].quest.id==94324)
f.searchBox:SetText('[none]');assert(f.empty:IsShown() and f.clearSearch:IsShown())
ClickVisible(f.clearSearch);assert(#f.matches==1 and not f.clearSearch:IsShown())
assert(W.DB.selected[94324] and W.DB.selected[94004])
''')
check('Bulk add respects search across pages, completed and current continent','''
local f=W.Planner;ClickVisible(f.actions[1]);ClickVisible(f.clear)
assert(W.DB.selected[94004] and not W.DB.selected[94324])
local completed=94333;Done[completed]=true;Fire('QUEST_LOG_UPDATE');Flush()
f.searchBox:SetText('winterspring');local expected={}
for id,q in pairs(W.Catalog)do
 if q.continent=='Kalimdor' and q.zone=='Winterspring' and id~=completed then expected[id]=true end
end
ClickVisible(f.add)
for id in pairs(expected)do assert(W.DB.selected[id])end
for id,picked in pairs(W.DB.selected)do assert(not picked or id==94004 or expected[id]) end
assert(not W.DB.selected[completed]);ClickVisible(f.clearSearch)
ClickVisible(f.add);assert(#W.SelectedIDs()==67 and f.limit>0 and W.DB.selected[94004])
''')
check('Starting via planner leaves the compass available to inspect the recipient and bag deficit','''
local f=W.Planner;ClickVisible(f.clear);ClickVisible(f.actions[2]);ClickVisible(f.add)
W.Minimize();assert(W.DB.collapsed and not f:IsShown());W.HUD.scripts.OnClick(W.HUD,'RightButton')
Inventory[246948]=1;Fire('BAG_UPDATE_DELAYED');Flush()
ClickVisible(f.start);local h=W.HUD
assert(not f:IsShown() and h:IsShown() and W.DB.collapsed and not h.body:IsShown())
ClickVisible(h);assert(h.body:IsShown())
assert(h.recipient:GetText()==W.Catalog[94324].npc and h.quest.textColor[1]>h.quest.textColor[2])
assert(h.map:IsEnabled() and not h.later:IsEnabled() and not h.myWrits:IsShown())
ClickVisible(h.pause);assert(h.distance:GetText()=='Guidance paused' and not h.needle:IsShown() and not h.map:IsEnabled())
ClickVisible(h.pause);assert(h.map:IsEnabled())
''')
check('HUD Planner, active trip supplies and shopping export use the active route despite a different planner selection','''
local h,f=W.HUD,W.Planner
W.DB.continent='Eastern Kingdoms';W.DB.selected={[94004]=true}
ClickVisible(h.planner);assert(f.tab=='Route' and f.activeRoute and f.nextSupplies:IsShown())
ClickVisible(f.nextSupplies);assert(f.activeSupplies and f.missingOnly and f.summary:GetText():find('Kalimdor',1,true))
assert(not f.continent:IsShown() and f.rows[1].main:GetText()==W.Catalog[94324].items[2].name and not f.rows[2]:IsShown())
ClickVisible(f.export);assert(not f:IsShown() and not W.TextWindow.edit:GetText():find('[item ',1,true));ClickVisible(W.TextWindow.toggle);assert(W.TextWindow.edit:GetText():find('[item 246948]',1,true) and not W.TextWindow.edit:GetText():find('[item 3391]',1,true))
W.TextWindow:Hide();Inventory[246948]=2;Fire('BAG_UPDATE_DELAYED');Flush()
assert(f.empty:IsShown() and f.empty:GetText():find('All required supplies',1,true) and not f.export:IsEnabled())
ClickVisible(f.shortages);assert(f.rows[1]:IsShown() and f.rows[2]:IsShown())
ClickVisible(f.tabs[4]);assert(not f.activeSupplies and f.continent:IsShown() and f.summary:GetText():find('1 Selected',1,true))
''')
check('Hidden planner does no route planning on bag and quest updates','''
W.Planner:Hide();local original=W.Plan;local calls=0
W.Plan=function(...)calls=calls+1;return original(...)end
Fire('BAG_UPDATE_DELAYED');Fire('QUEST_LOG_UPDATE');Flush()
assert(calls==0 and W.HUD.quest.textColor[2]>W.HUD.quest.textColor[1])
W.ShowPlanner();assert(calls>0);W.Plan=original
''')
check('Unresolved writs keep their supply estimates without enabling travel','''
local f=W.Planner;W.ShowPlanner('browse');W.DB.continent='Unresolved';W.DB.selected={};W.RefreshUI()
ClickVisible(f.rows[1].box);assert(#W.SelectedIDs()==1 and not f.start:IsEnabled())
ClickVisible(f.tabs[4]);assert(f.rows[1]:IsShown())
ClickVisible(f.tabs[3]);assert(f.empty:IsShown() and not f.start:IsEnabled())
''')
check('A cluster adds eligible writs to existing picks and clears its search on entering Route','''
local f=W.Planner;W.DB.continent='Kalimdor';W.DB.selected={[94004]=true,[94324]=true};W.RefreshUI()
ClickVisible(f.tabs[2]);f.searchBox:SetText('Everlook');assert(f.rows[1]:IsShown())
ClickVisible(f.rows[1]);assert(f.tab=='Suggestions' and not f.apply:IsEnabled() and not W.DB.selected[94351])
ClickVisible(f.rows[1].box);assert(f.apply:IsEnabled() and f.tab=='Suggestions' and not W.DB.selected[94351])
ClickVisible(f.apply);assert(f.tab=='Route' and f.search=='' and W.DB.selected[94324] and W.DB.selected[94004])
assert(W.DB.selected[94351] and not W.DB.selected[94333])
''')
check('An older completion flag cannot skip a repeatable stop or detach its waypoint','''
Log={};Done={[94324]=true}
W.DB.route={ids={94324,94333},continent='Kalimdor',total=2,paused=false}
W.NavigateNext();local oldTarget=W.Target;assert(oldTarget==W.Catalog[94324])
Fire('QUEST_LOG_UPDATE');Flush()
assert(W.State.completed[94324] and W.Current()==oldTarget and #W.DB.route.ids==2 and W.Target==oldTarget)
Fire('QUEST_TURNED_IN',94324);Flush()
assert(#W.DB.route.ids==1 and W.Current()==W.Catalog[94333] and W.Target==W.Current())
''')
check('Mouse wheel advances one row, thumb reaches both ends, and scrolling never reprices the list','''
local f=W.Planner;W.DB.continent='Eastern Kingdoms';W.ShowPlanner('browse')
local first,second=f.rows[1].quest.id,f.rows[2].quest.id;assert(f.limit==74 and f.content.wheel)
local original=W.Plan;W.Plan=function()error('scroll unexpectedly rebuilt the plan')end
f.content.scripts.OnMouseWheel(f.content,-1);assert(f.offset==1 and f.rows[1].quest.id==second)
f.scroll:SetValue(9999);assert(f.offset==74 and f.range:GetText()=='75-80 of 80')
f.content.scripts.OnMouseWheel(f.content,-1);assert(f.offset==74)
f.scroll:SetValue(0);assert(f.offset==0 and f.rows[1].quest.id==first)
W.Plan=original;f.searchBox:SetText('no such writ');assert(f.limit==0 and not f.scroll:IsShown())
''')
check('Favorite lists scroll to the last saved route and keep the correct row actions','''
local f=W.Planner;local saved=W.DB.favorites;W.DB.favorites={}
for i=1,12 do W.DB.favorites[string.format('Run %02d',i)]={continent='Eastern Kingdoms',ids={94004}} end
ClickVisible(f.tabs[5]);assert(f.limit==8);f.scroll:SetValue(8);assert(f.fav.rows[4].key=='Run 12')
ClickVisible(f.fav.rows[4].delete);assert(not W.DB.favorites['Run 12'] and f.offset==7 and f.fav.rows[4].key=='Run 11')
W.DB.favorites=saved
''')
check('Sorting by reputation ranks all eligible hubs by actual writ rewards','''
local f=W.Planner;Done={};Log={};Fire('QUEST_LOG_UPDATE');Flush()
W.DB.selected={};ClickVisible(f.tabs[2]);ClickVisible(f.sortButton);ClickVisible(f.menu.options[2])
local last=math.huge;local visited={}
for offset=0,f.limit do f.scroll:SetValue(offset)
 for _,r in ipairs(f.rows) do if r:IsShown() and not visited[r.hub] then
  visited[r.hub]=true;local rep=0;for _,qid in ipairs(W.Hubs[r.hub].ids) do rep=rep+W.Catalog[qid].rep end
  assert(rep<=last);last=rep
 end end
end
assert(last>0 and f.sort=='Most reputation')
''')
check('Cost sort puts bag-covered items first, unknown quotes last and enforces an inclusive gold budget','''
local f=W.Planner;local oldPrice,oldCount=W.Price,W.Count
local chosen={};for _,h in ipairs(W.Hubs) do if h.continent==W.DB.continent and #h.ids==1 then chosen[#chosen+1]=h end end
assert(#chosen>=3);local covered,prices={},{}
for i=1,2 do for _,item in ipairs(W.Catalog[chosen[i].ids[1]].items) do
 if i==1 then covered[item.id]=true else prices[item.id]=5000 end
end end
W.Count=function(id)return covered[id] and 900 or 0,0 end;W.Price=function(id)return prices[id] end
ClickVisible(f.sortButton);ClickVisible(f.menu.options[3]);local seenUnknown=false;local last=0;local seen={}
for offset=0,f.limit do f.scroll:SetValue(offset);for _,r in ipairs(f.rows)do if r:IsShown() and not seen[r.hub] then
 seen[r.hub]=true;local t=W.Totals(W.Hubs[r.hub].ids,W.State,W.Price,W.Count)
 if t.missingUnpriced>0 then seenUnknown=true else assert(not seenUnknown and t.missing>=last);last=t.missing end
end end end
assert(seenUnknown and last==10000)
f.budgetBox:SetText('1');assert(f.rows[1]:IsShown() and f.rows[1].hub==chosen[1].id and f.rows[2].hub==chosen[2].id and not f.rows[3]:IsShown())
f.budgetBox:SetText('0');assert(f.rows[1].hub==chosen[1].id and not f.rows[2]:IsShown())
f.budgetBox:SetText('-1');assert(f.empty:IsShown() and f.empty:GetText():find('maximum'))
f.budgetBox:SetText('');W.Price,W.Count=oldPrice,oldCount;W.RefreshUI()
''')
check('Grade and text filters combine; checked hubs survive view changes and Apply is continent scoped','''
local f=W.Planner;W.DB.selected={[94324]=true};f.pending={}
ClickVisible(f.gradeButton);ClickVisible(f.menu.options[2]);assert(f.grade=='Grade A')
local id=f.rows[1].hub;local h=W.Hubs[id];assert(h.priority=='A')
ClickVisible(f.rows[1].box);assert(f.pending[id] and f.rows[1].box:GetChecked());ClickVisible(f.rows[1].box);assert(not f.pending[id]);ClickVisible(f.rows[1].box)
f.searchBox:SetText(W.Catalog[h.ids[1]].npc);assert(f.rows[1]:IsShown())
f.searchBox:SetText('[no match]');assert(f.empty:IsShown() and f.apply:IsEnabled())
ClickVisible(f.clearSearch);ClickVisible(f.continent);assert(W.DB.continent=='Kalimdor' and not f.apply:IsEnabled())
local other=f.rows[1].hub;ClickVisible(f.rows[1].box);ClickVisible(f.continent);ClickVisible(f.continent)
assert(W.DB.continent=='Eastern Kingdoms' and f.pending[other] and f.pending[id])
local active=W.DB.route;ClickVisible(f.apply);assert(f.tab=='Route' and W.DB.route==active and f.pending[other] and not f.pending[id])
for _,qid in ipairs(h.ids)do assert(W.DB.selected[qid])end
assert(W.DB.selected[94324])
''')
check('Large shopping lists open alone, group materials, fit all lines and restore Supplies on close','''
local f=W.Planner;W.DB.selected={};W.DB.route=nil;W.DB.continent='Eastern Kingdoms'
for id,q in pairs(W.Catalog) do if q.continent==W.DB.continent then W.DB.selected[id]=true end end
ClickVisible(f.tabs[4]);ClickVisible(f.export);local d=W.TextWindow;local simple=d.edit:GetText()
assert(d:IsShown() and not f:IsShown() and d.strata=='FULLSCREEN_DIALOG' and d.edit.cursor==0)
assert(simple:match('^WRITS') and simple:find('MATERIALS') and not simple:find('[item ',1,true))
assert(d.edit:GetHeight()>d.scroll:GetHeight() and d.scroll:GetVerticalScroll()==0)
assert(d.edit.wheel);d.edit.scripts.OnMouseWheel(d.edit,-10000);assert(d.scroll:GetVerticalScroll()==d.scroll:GetVerticalScrollRange())
assert(d.scroll:GetVerticalScroll()>0);d.scroll.scripts.OnMouseWheel(d.scroll,10000);assert(d.scroll:GetVerticalScroll()==0)
local expected=W.Totals(W.SelectedIDs(),W.State,W.Price,W.Count).rows
for _,r in ipairs(expected)do if r.short>0 then assert(simple:find(r.short..' x '..r.name,1,true))end end
ClickVisible(d.toggle);assert(d.edit:GetText():find('[item 3391]',1,true))
ClickVisible(d.copy);assert(d.edit.focused and d.edit.highlighted==d.edit:GetText());ClickVisible(d.close);assert(not d.edit.focused and f:IsShown() and f.tab=='Supplies' and not d:IsShown())
ClickVisible(f.export);W.ShowPlanner('mine');assert(not d:IsShown() and f:IsShown() and f.tab=='Catalog')
''')
check('Atlas reads the client layer, clamps edge tiles and scales the map equally on both axes', '''
MapReads=0
C_Map.GetMapArtLayers=function(map)
 assert(map==1414 or map==1415);MapReads=MapReads+1
 return {{layerWidth=1002,layerHeight=668,tileWidth=256,tileHeight=256}}
end
C_Map.GetMapArtLayerTextures=function(map,layer)
 assert(layer==1);local files={};for i=1,12 do files[i]=map*100+i end;return files
end
C_Map.GetMapRectOnMap=function(zone,map)
 assert(zone~=map);return .22,.68,.19,.78
end
local a=W.Planner.atlas;a.key=nil;W.DrawAtlas(a,'Eastern Kingdoms',{},false)
assert(not a.empty:IsShown() and a.tiles[1].textureValue==141501 and a.tiles[12].textureValue==141512)
assert(a.tiles[1].uv[1]>0 and a.tiles[12].uv[2]<=234/256 and math.abs(a.tiles[12].uv[4]-156/256)<.00001)
local t=a.tiles[1];assert(math.abs(t.w/(t.uv[2]-t.uv[1])-t.h/(t.uv[4]-t.uv[3]))<.000001)
assert(math.abs(t.anchors.TOPLEFT.y)<.000001 and a.usedLines==0)
local calls=MapReads;W.DrawAtlas(a,'Eastern Kingdoms',{},false);assert(MapReads==calls)
''')
check('Pin projection, route dashes, hover, grouped visits and bounded redraws', '''
local a=W.Planner.atlas;local ids={}
for id,q in pairs(W.Catalog)do
 if q.x and q.continent=='Eastern Kingdoms' then
  if #ids==0 or (math.abs(q.x-W.Catalog[ids[1]].x)>15 and math.abs(q.y-W.Catalog[ids[1]].y)>10) then ids[#ids+1]=id end
  if #ids==2 then break end
 end
end
AtlasSample=ids;local first=W.Catalog[ids[1]]
W.DrawAtlas(a,first.continent,{ids[1],ids[1],ids[2]},false)
local p=a.pins[1];assert(math.abs(p.point.x-(.22+.46*first.x/100))<.000001)
assert(p.number:GetText()=='1' and #p.point.entries==2 and a.pins[2].number:GetText()=='3')
p.scripts.OnEnter(p);assert(GameTooltip.title==first.zone)
assert(a.usedLines>0 and a.lines[1]:IsShown())
for _,t in pairs(a.tiles)do if t:IsShown() then
 local anchor=t.anchors.TOPLEFT
 assert(anchor.x>=0 and -anchor.y>=0 and anchor.x+t.w<=a.canvas.w+.001 and -anchor.y+t.h<=a.canvas.h+.001)
end end
local allocated=#Frames;W.DrawAtlas(a,first.continent,{},false)
W.DrawAtlas(a,first.continent,{ids[1],ids[1],ids[2]},false);assert(#Frames==allocated)
''')
check('Nearby screen pins share a readable badge and retain exact recipient visits in order', '''
local a=W.Planner.atlas;local ids=AtlasSample
local first,second=W.Catalog[ids[1]],W.Catalog[ids[2]]
local x,y,map=second.x,second.y,second.map
second.x,second.y,second.map=first.x+.01,first.y+.01,first.map
a.key=nil;W.DrawAtlas(a,'Eastern Kingdoms',{ids[1],ids[2],ids[1]},true)
assert(a.pins[1]:IsShown() and not a.pins[2]:IsShown() and #a.pins[1].point.entries==3)
for i,e in ipairs(a.pins[1].point.entries) do assert(e.visit==i) end
assert(a.pins[1].point.entries[2].id==second.id and a.pins[1].number:GetText()=='1')
second.x,second.y,second.map=x,y,map;a.key=nil
''')
check('Unplaced recipients break the line and missing client art clears old markers', '''
local a=W.Planner.atlas;local ids=AtlasSample;local unknown=1
W.Catalog[unknown]={id=unknown,zone='Example Zone',name='Area-only fixture',npc='Unknown',hubID=26,map=1422}
W.DrawAtlas(a,'Eastern Kingdoms',{ids[1],unknown,ids[2]},false)
assert(a.usedLines==0 and a.note:GetText():find('Area only',1,true));W.Catalog[unknown]=nil
assert(not a.lines[1]:IsShown() and a.pins[2]:IsShown() and a.pins[2].number:GetText()=='3')
local get=C_Map.GetMapArtLayers;C_Map.GetMapArtLayers=function()return nil end;a.key=nil
W.DrawAtlas(a,'Eastern Kingdoms',ids,false)
assert(a.empty:IsShown() and not a.pins[1]:IsShown() and not a.tiles[1]:IsShown())
C_Map.GetMapArtLayers=get;a.key=nil;W.DrawAtlas(a,'Unresolved',{},false)
assert(a.empty:IsShown() and not a.pins[1]:IsShown())
''')
check('Checkbox preview and Apply produce the same native overlay without starting a trip', '''
local f=W.Planner;W.DB.route=nil;W.DB.selected={};W.DB.continent='Eastern Kingdoms';f.pending={}
f.grade='All travel grades';f.budgetBox:SetText('');ClickVisible(f.tabs[2]);ClickVisible(f.rows[1].box)
assert(f.atlas.pins[1]:IsShown() and #W.SelectedIDs()==0 and not W.Current())
local checked=f.atlas.key;ClickVisible(f.rows[1].box);assert(not f.atlas.pins[1]:IsShown())
ClickVisible(f.rows[1].box);ClickVisible(f.apply)
assert(f.tab=='Route' and f.atlas.key==checked and #W.SelectedIDs()>0 and not W.Current())
''')
check('Active Atlas uses remaining trip order through pause, a turn-in, and an unrelated draft', '''
local f=W.Planner;local ids=AtlasSample;W.DB.selected={};W.DB.continent='Kalimdor'
W.DB.route={ids=W.Copy(ids),continent='Eastern Kingdoms',total=2,paused=false};W.NavigateNext()
W.HUD.scripts.OnClick(W.HUD,'RightButton');assert(f.tab=='Route' and f.activeRoute and f.atlas.title:GetText()=='Eastern Kingdoms')
assert(f.atlas.pins[1].point.entries[1].id==ids[1] and f.atlas.pins[1].face.textureValue:find('Current',1,true))
assert(not f.start:IsShown() and not f.rows[1].box:IsShown())
local secondName=W.Catalog[ids[2]].name
assert(f.nextMap:IsEnabled() and f.nextSupplies:IsShown() and f.rows[1].indicator:IsShown() and f.rows[1].badgeText:GetText()=='1')
local worldMap,opened=OpenWorldMap,nil
OpenWorldMap=function(map)opened=map end
ClickVisible(f.nextMap);assert(opened==W.Catalog[ids[1]].map)
OpenWorldMap=worldMap
f.searchBox:SetText(secondName)
assert(f.rows[1].main:GetText()==secondName and f.rows[1].badgeText:GetText()=='2' and not f.rows[1].indicator:IsShown())
f.searchBox:SetText('')
ClickVisible(f.pause);assert(f.atlas.mode:GetText():find('Paused') and not f.nextMap:IsEnabled() and f.pause.caption:GetText()=='Resume')
ClickVisible(f.pause);Fire('QUEST_TURNED_IN',ids[1]);Flush()
assert(f.atlas.pins[1].point.entries[1].id==ids[2] and f.atlas.note:GetText():find(W.Catalog[ids[2]].npc,1,true))
assert(f.rows[1].badgeText:GetText()=='1' and f.rows[1].indicator:IsShown())
ClickVisible(f.nextSupplies)
assert(f.tab=='Supplies' and f.activeSupplies and not f.nextMap:IsShown() and not f.nextSupplies:IsShown())
W.ShowPlanner('active')
ClickVisible(f.routeMode);assert(f.atlas.title:GetText()=='Kalimdor' and not f.atlas.pins[1]:IsShown())
ClickVisible(f.routeMode);assert(f.atlas.title:GetText()=='Eastern Kingdoms' and #W.DB.route.ids==1)
''')
check('Independent Atlas tabs and ledger focus follow the live widget state', '''
local f=W.Planner
for i,tab in ipairs(f.tabs) do
    ClickVisible(tab)
    for j,other in ipairs(f.tabs) do
        local active=i==j
        assert(other.symbol.uv[1]==(j-1)/8 and other.symbol.uv[3]==0)
        assert(other.selected==active and other.mark:IsShown()==active)
        assert(not other.skin and not other.backdrop)
        local left=other.anchors.TOPLEFT.x
        if j>1 then assert(left>f.tabs[j-1].anchors.TOPLEFT.x+f.tabs[j-1]:GetWidth())end
        assert(-other.anchors.TOPLEFT.y+other:GetHeight()<164*780/1024)
    end
    assert(f.toolsSheet:IsShown()==(i<=4) and f.ledgerSheet:IsShown()==(i<=4))
    tab.scripts.OnMouseDown(tab);assert(tab.symbol.alpha<1)
    tab.scripts.OnLeave(tab);assert(tab.symbol.alpha==1 and tab.mark:IsShown())
end
ClickVisible(f.tabs[1]);assert(f.rows[1].background[4]<.5 and not f.rows[1].border)
assert(f.clear.backdrop.bgFile:find('Control',1,true) and f.start.skin[1].w==8)
''')
check('Atlas window icons minimize to the HUD and close independently', '''
local f=W.Planner
ClickVisible(f.minimize);assert(not f:IsShown() and W.HUD:IsShown() and W.DB.collapsed)
W.HUD.scripts.OnClick(W.HUD,'RightButton');assert(f:IsShown())
ClickVisible(f.close);assert(not f:IsShown())
W.ShowPlanner()
''')
check('Catalog filters, zone groups and pooled checkboxes keep hidden selections intact', '''
local f=W.Planner;W.DB.continent='Eastern Kingdoms';W.DB.selected={};W.ShowPlanner('browse')
assert(f.catalogZone=='All Zones' and f.catalogGrade=='All Grades')
assert(f.rows[1].rep:GetText()=='Alterac Mountains' and f.rows[2].rep:GetText()=='')
ClickVisible(f.rows[1].box);local picked=f.rows[1].quest.id;assert(W.DB.selected[picked] and f.rows[1].box:GetChecked())
ClickVisible(f.catalogZoneButton);local m=f.menu;assert(m.scroll:IsShown())
m.scripts.OnMouseWheel(m,-2);assert(m.scroll:GetValue()==2)
m.scroll:SetValue(m.scroll.maximum);local last=m.options[5].caption:GetText();ClickVisible(m.options[5])
assert(f.catalogZone==last and #f.matches>0 and W.DB.selected[picked])
for _,q in ipairs(f.matches)do assert(q.zone==last)end
ClickVisible(f.catalogZoneButton);m.scroll:SetValue(0);ClickVisible(m.options[2])
ClickVisible(f.catalogGradeButton);ClickVisible(m.options[3])
assert(f.catalogGrade=='Grade B' and #f.matches>0 and f.rows[1].box:GetChecked())
for _,q in ipairs(f.matches)do assert(q.zone=='Alterac Mountains' and q.priority=='B')end
ClickVisible(f.rows[1].box);assert(not W.DB.selected[picked])
ClickVisible(f.catalogGradeButton);ClickVisible(m.options[2]);assert(f.empty:IsShown())
ClickVisible(f.continent);assert(f.catalogZone=='All Zones' and f.catalogGrade=='All Grades')
''')
check('Catalog spyglass previews exact and area-only destinations while preserving trip guidance', '''
local f=W.Planner;local m=WorldMapFrame
W.DB.continent='Eastern Kingdoms';W.ShowPlanner('browse')
m:Hide()
function m:SetMapID(id)MapNow=id end
local oldMap=OpenWorldMap
OpenWorldMap=function(id)m:SetMapID(id);m:Show()end
W.DB.route={ids={94324},continent='Kalimdor',paused=false};W.NavigateNext()
local active=W.Target;local q=f.rows[1].quest;local picks=#W.SelectedIDs()
ClickVisible(f.rows[1].view)
assert(W.PreviewTarget==q and m:GetMapID()==q.map and W.MapPin:IsShown())
local point=W.MapPin.anchors.CENTER
assert(math.abs(point.x-m.canvas:GetWidth()*q.x/100)<.001 and W.Target==active and not f:IsShown())
m:Hide();assert(f:IsShown() and not W.PreviewTarget and W.Target==active and #W.SelectedIDs()==picks)
local area={id=1,map=1452,zone='Winterspring',npc='Area-only fixture'}
W.PreviewWrit(area);assert(m:GetMapID()==area.map and not W.MapPin:IsShown() and W.Target==active)
m:Hide();W.DB.continent='Unresolved';W.RefreshUI()
assert(not f.rows[1].view:IsEnabled() and f.rows[1].box:IsShown())
OpenWorldMap=oldMap
''')
check('All 148 published turn-ins have a source, recipient, zone map, coordinates and matching route hub', '''
local seen={};local pins=0
for _,hub in ipairs(W.Hubs) do
    for _,id in ipairs(hub.ids) do
        local q=W.Catalog[id]
        assert(not seen[id] and q.hubID==hub.id and q.map==hub.map and q.zone==hub.zone)
        seen[id]=true
    end
end
for id,q in pairs(W.Catalog) do
    if id==94342 or id==94357 then assert(not q.map and not q.x and not q.y and not seen[id])
    else assert(seen[id] and q.npc~='Unknown' and q.pin_reference and q.x and q.y);pins=pins+1 end
end
assert(pins==148)
local scope=W.Catalog[94341];assert(scope.map==1422 and scope.x==65.7 and scope.y==76.1)
assert(scope.hubID==W.Catalog[94332].hubID and W.Catalog[94339].map==2482)
local m=WorldMapFrame;local oldOpen=OpenWorldMap
OpenWorldMap=function(id) MapNow=id;m:Show() end
for id in pairs(seen) do
    local q=W.Catalog[id];W.PreviewWrit(q)
    local anchor=W.MapPin.anchors.CENTER
    assert(W.PreviewTarget==q and m:GetMapID()==q.map and W.MapPin:IsShown())
    assert(math.abs(anchor.x-m.canvas:GetWidth()*q.x/100)<.001 and math.abs(anchor.y+m.canvas:GetHeight()*q.y/100)<.001)
end
m:Hide();OpenWorldMap=oldOpen
''')
check('Unpublished spyglass uses only a matching ready quest marker and leaves static data untouched', '''
local q=W.Catalog[94357];local m=WorldMapFrame
local oldOpen,oldMap,oldInfo,oldEnum=OpenWorldMap,GetQuestUiMapID,C_Map.GetMapInfo,Enum
local oldComplete,oldPois=C_QuestLog.IsComplete,C_QuestLog.GetQuestsOnMap
local ready=false;local poi={questID=q.id,x=.123,y=.456}
OpenWorldMap=function(id) MapNow=id;m:Show() end
Enum={UIMapType={Zone=3}};C_Map.GetMapInfo=function(id)return {name='Example',mapType=3} end
GetQuestUiMapID=function(id)assert(id==q.id);return 1452 end
C_QuestLog.IsComplete=function()return ready end;C_QuestLog.GetQuestsOnMap=function()return {poi} end
W.State.active[q.id]=true;m:Hide();W.PreviewWrit(q);assert(not W.PreviewTarget)
ready=true;poi.isMapIndicatorQuest=true;W.PreviewWrit(q);assert(not W.PreviewTarget)
poi.isMapIndicatorQuest=false;poi.questID=1;W.PreviewWrit(q);assert(not W.PreviewTarget)
poi.questID=q.id;W.PreviewWrit(q);assert(W.MapPin:IsShown() and W.PreviewTarget.id==q.id and W.PreviewTarget.map==1452)
assert(math.abs(W.PreviewTarget.y-45.6)<.001 and not q.x and not q.map)
m:Hide();W.State.active[q.id]=nil
OpenWorldMap,GetQuestUiMapID,C_Map.GetMapInfo,Enum=oldOpen,oldMap,oldInfo,oldEnum
C_QuestLog.IsComplete,C_QuestLog.GetQuestsOnMap=oldComplete,oldPois
''')
check("Sos'mol spyglass keeps the atlas badge visible above stitched art and reprojects across host changes", '''
local f,m=W.Planner,WorldMapFrame
local q=W.Catalog[94004]
assert(q.npc=="Sos'mol" and q.map==1416 and q.x==38.4 and q.y==61.1)
local oldOpen,oldManager=OpenWorldMap,m.GetPinFrameLevelsManager
OpenWorldMap=function(id)MapNow=id;m:Show()end
local artTop=4500
function m:GetPinFrameLevelsManager()return { GetValidFrameLevel=function(_,layer)
    return layer=='PIN_FRAME_LEVEL_OPENMAP_ICONS' and artTop+300 or 300
end } end
local focus=0
OpenMapAPI={
    IsStitched=function()return true end,ArtTopLevel=function()return artTop end,
    WorldFromMap=function(zone,x,y)
        assert(zone==1416 and math.abs(x-.384)<.0001 and math.abs(y-.611)<.0001)
        return .1,.2
    end,
    MapFromWorld=function(host,u,v)assert(host==1415 and u==.1 and v==.2);return .7,.8 end,
    ShowWorld=function(u,v)assert(u==.1 and v==.2);focus=focus+1 end,
}
W.DB.continent='Eastern Kingdoms';W.DB.selected={[94004]=true};W.ShowPlanner('browse')
assert(f.rows[1].quest==q);ClickVisible(f.rows[1].view)
local pin=W.MapPin
assert(pin:IsShown() and pin.number:GetText()=='1' and pin.label:GetText()==q.npc)
assert(pin.icon.textureValue==f.atlas.pins[1].face.textureValue and pin:GetFrameLevel()>artTop+300 and focus==1)
MapNow=1415;artTop=6000;m.canvas:SetScale(2.5);W.UpdateMapPin()
local anchor=pin.anchors.CENTER
assert(pin:IsShown() and pin:GetFrameLevel()>6300 and math.abs(pin:GetEffectiveScale()-m:GetEffectiveScale())<.001)
assert(math.abs(anchor.x*pin:GetScale()-m.canvas:GetWidth()*.7)<.001)
assert(math.abs(anchor.y*pin:GetScale()+m.canvas:GetHeight()*.8)<.001 and focus==1)
W.ClearPin();assert(pin:IsShown());m:Hide();assert(f:IsShown() and not W.PreviewTarget and not pin:IsShown())
m.canvas:SetScale(1);OpenMapAPI=nil;OpenWorldMap=oldOpen;m.GetPinFrameLevelsManager=oldManager
''')
check('Checking writs draws the optimized zone path on ordinary map open before Start', '''
local f,m=W.Planner,WorldMapFrame
W.DB.continent='Eastern Kingdoms';W.DB.route=nil;W.ClearPin()
W.DB.selected={};W.ShowPlanner('browse')
local first=f.rows[1];assert(first.quest.id==94004)
ClickVisible(first.box)
assert(W.DB.selected[94004])
local alan,other
for _,q in pairs(W.Catalog) do
    if q.map==1416 and q.npc=='Alan Sneeks' then alan=q end
    if q.id~=94004 and q.map==1416 and q.npc=="Sos'mol" then other=q end
end
assert(alan and other)
W.DB.selected[alan.id]=true;W.DB.selected[other.id]=true;W.DB.selected[94212]=true
W.RefreshUI();local ids=W.Plan().ids;assert(#ids==4)
f:Hide();W.HUD:Hide();MapNow=1416;m:Show()
for _,fn in ipairs(Tickers) do fn() end
local layer=W.WorldRouteLayer
assert(layer:IsShown() and not W.Target and not W.PreviewTarget and not W.DB.route)
local a,b=layer.pins[1],layer.pins[2];assert(a:IsShown() and b:IsShown())
local names={}
for _,pin in ipairs({a,b}) do
    local q=pin.writs[1];assert(q.map==1416 and ids[tonumber(pin.number:GetText())]==q.id)
    names[q.npc]=#pin.writs
    assert(math.abs(pin.px-q.x*m.canvas:GetWidth()/100)<.0001)
end
assert(names["Sos'mol"]==2 and names['Alan Sneeks']==1)
local line=layer.threads[1][2];assert(line:IsShown())
assert(line.start[1]==a.px and line.start[2]==a.py and line.finish[1]==b.px and line.finish[2]==b.py)
local n=#Frames;W.UpdateWorldRoute();assert(#Frames==n and layer.threads[1][2]==line)
MapNow=1417;W.UpdateWorldRoute()
assert(a:IsShown() and not b:IsShown() and not line:IsShown() and a.writs[1].id==94212)
W.DB.selected={};W.RefreshUI();W.UpdateWorldRoute();assert(not layer:IsShown())
m:Hide()
''')
check('Stitched route line and pins stay together through host and zoom changes', '''
local m=WorldMapFrame
W.DB.selected={[94004]=true,[94251]=true};W.RefreshUI()
MapNow=1415;m:Show();m.canvas:SetScale(2)
OpenMapAPI={IsStitched=function()return true end,ArtTopLevel=function()return 5500 end,
    WorldFromMap=function(id,x,y)assert(id==1416);return x*.4,y*.5 end,
    MapFromWorld=function(id,x,y)assert(id==1415);return x+.2,y+.3 end}
W.UpdateWorldRoute();local layer=W.WorldRouteLayer;local line=layer.threads[1][2]
assert(layer:GetFrameLevel()>5500 and line:IsShown())
local a=layer.pins[1];local q=a.writs[1]
assert(math.abs(line.start[1]/m.canvas:GetWidth()-(q.x/100*.4+.2))<.0001)
assert(math.abs(a.anchors.CENTER.x*a:GetScale()-line.start[1])<.0001)
MapNow=1416;m.canvas:SetScale(3);W.UpdateWorldRoute()
assert(math.abs(line.start[1]-q.x*m.canvas:GetWidth()/100)<.0001)
assert(math.abs(a:GetEffectiveScale()-m:GetEffectiveScale())<.0001)
W.DB.selected={[94004]=true};W.RefreshUI();W.UpdateWorldRoute()
assert(a:IsShown() and not line:IsShown() and not layer.pins[2]:IsShown())
W.DB.selected={};W.RefreshUI();W.UpdateWorldRoute();m:Hide();m.canvas:SetScale(1);OpenMapAPI=nil
''')
check('Caretaker Alen stop card tracks the delivery item, live quantity, rep and turn-in','''
local h=W.HUD
W.DB.route={ids={94338,94004},total=2,continent='Eastern Kingdoms'}
W.DB.repBonus=0;W.DB.collapsed=false;W.ApplyHUD()
W.DB.bank[18587]=20;Inventory={[264138]=1};Log={{questID=94338}}
Objectives[94338]={{type='item',objectID=18587,numRequired=2}}
Fire('QUEST_LOG_UPDATE');Flush()
assert(h.stop:GetText()=='#1' and h.destination:GetText()=='Eastern Plaguelands')
assert(h.recipient:GetText()=="Caretaker Alen" and h.quest:GetText()=="Goblin Jumper Cables XL")
assert(h.quest.textColor[1]>h.quest.textColor[2])
assert(h.coords:GetText()=='Eastern Plaguelands · 69.8, 53.9')
assert(h.rewards:GetText()=='Stops Remaining: 2  |  Route Rep Remaining: 275')
Inventory[18587]=1;Fire('BAG_UPDATE_DELAYED');Flush();assert(h.quest.textColor[1]>h.quest.textColor[2])
Inventory={[18587]=2};Fire('BAG_UPDATE_DELAYED');Flush();assert(h.quest.textColor[2]>h.quest.textColor[1])
Fire('QUEST_TURNED_IN',94338);Flush();assert(h.stop:GetText()=='#2' and h.destination:GetText()=='Alterac Mountains')
assert(h.rewards:GetText()=='Stops Remaining: 1  |  Route Rep Remaining: 75')
Fire('QUEST_TURNED_IN',94004);Flush();assert(h.destination:GetText()=='Route Complete' and not h.gps:IsShown())
''')
check('Every mapped destination selects its native engraving and clears it for unresolved and idle stops','''
local route=W.DB.route;local seen={};local h=W.HUD
for id,q in pairs(W.Catalog)do
 W.DB.route={ids={id},total=1,continent=q.continent};W.RefreshUI()
 assert(h.scene:IsShown()==(q.hubID~=nil))
 if q.hubID then
  local uv=h.scene.uv;local col,row=(q.hubID-1)%8,math.floor((q.hubID-1)/8)
  assert(uv[1]==col/8 and uv[2]==(col+1)/8 and uv[3]==row/8 and uv[4]==(row+1)/8)
  seen[q.hubID]=true
 end
end
for hub=1,56 do assert(seen[hub])end
W.DB.route=nil;W.RefreshUI();assert(not h.scene:IsShown() and not h.badge:IsShown())
W.DB.route=route;W.RefreshUI()
''')
check('Badge clears both header rails and a three-digit stop fits at every HUD width','''
local h=W.HUD;local width,route=W.DB.width,W.DB.route
W.DB.route={ids={94338},total=150,continent='Eastern Kingdoms'}
for _,w in ipairs({280,300,440})do
 W.DB.width=w;W.RefreshUI()
 assert(h.stop:GetText()=='#150' and h.badge:GetWidth()>=36)
 assert((h.header:GetHeight()-h.badge:GetHeight())/2>=5)
 assert(h.needle:GetHeight()>34 and h.planner.caption:GetText()=='Planner')
 assert(h.tripButtons[4].anchors.BOTTOMLEFT.x+h.planner:GetWidth()<w)
end
W.DB.width=width;W.DB.route=route;W.RefreshUI()
''')
check('GPS rotates with player facing, spans compatible zones and suppresses invalid bearings','''
local origin,oldFacing=W.Origin,GetPlayerFacing
local p={x=50,y=50,map=1423,wx=100,wy=100,instance=0}
W.Origin=function()return p end;local facing=0;GetPlayerFacing=function()return facing end
local q={map=1416,x=60,y=60,wx=200,wy=100,instance=0,zone='Alterac Mountains'}
W.DB.route={paused=false,ids={94004}}
local a,d=W.GPS(q);assert(a==0 and d=='100 yd')
q.wx=100;q.wy=0;a=W.GPS(q);assert(math.abs(a+math.pi/2)<.0001)
facing=3*math.pi/2;a=W.GPS(q);assert(math.abs(math.sin(a))<.0001 and math.cos(a)>.99)
q.wy=103;a,d=W.GPS(q);assert(a==nil and d=='At turn-in location' and #W.DB.route.ids==1)
p.instance=1;a,d=W.GPS(q);assert(a==nil and d=='Travel to Alterac Mountains')
W.DB.route.paused=true;a,d=W.GPS(q);assert(a==nil and d=='Guidance paused')
W.DB.route=nil;W.Origin=origin;GetPlayerFacing=oldFacing
''')
check('Open card steers the needle from native unit position and handles arrival without advancing','''
local q=W.Catalog[94338];local wx,wy,inst=q.wx,q.wy,q.instance
local unit,facing=UnitPosition,GetPlayerFacing
q.wx,q.wy,q.instance=500,400,0
W.DB.route={ids={94338},total=1,continent=q.continent};W.DB.collapsed=false
local px,py=450,400;UnitPosition=function()return px,py,30,0 end;GetPlayerFacing=function()return math.pi/2 end
W.ApplyHUD();W.RefreshUI();local h=W.HUD
assert(h.gps:IsShown() and h.needle:IsShown() and h.distance:GetText()=='50 yd')
assert(math.abs(h.needle.rotation+math.pi/2)<.0001)
px,py=500,400;h.gps.scripts.OnUpdate(h.gps,.13)
assert(not h.needle:IsShown() and h.distance:GetText()=='At turn-in location' and W.Current()==q)
W.Minimize();assert(not h.body:IsShown() and h.gps.parent==h.body)
q.wx,q.wy,q.instance=wx,wy,inst;UnitPosition,GetPlayerFacing=unit,facing;W.DB.route=nil
''')
if a.atlas_layout:
    L.execute('''
local f=W.Planner;W.DB.continent='Eastern Kingdoms';W.DB.selected={};f.pending={};W.DB.route=nil;W.DB.repBonus=0
W.DB.prices={};Inventory={};Log={};Done={}
for _,q in pairs(W.Catalog) do for _,it in ipairs(q.items) do W.DB.prices[it.id]={value=(it.id%7531)+233,time=12345} end end
Fire('QUEST_LOG_UPDATE');Flush();W.HUD:Hide()
W.ShowPlanner();ClickVisible(f.tabs[2]);f.sort='Most reputation';f.grade='All travel grades'
f.budgetBox:SetText('');f.searchBox:SetText('');W.RefreshUI()
f:ClearAllPoints();f:SetPoint('TOPLEFT',UIParent,'TOPLEFT',0,0)
''')
    from render_layout import write
    write(L,W,a.atlas_layout,a.preview_media)
    for index,name in [(4,"supplies"),(5,"favorites"),(6,"settings")]:
        L.execute(f"ClickVisible(W.Planner.tabs[{index}])")
        write(L,W,a.atlas_layout.with_name(name+".html"),a.preview_media)

if a.preview:
    L.execute('''
W.DB.continent='Kalimdor';W.DB.selected={};Log={};Done={};W.DB.prices={};Inventory={}
for _,h in pairs(W.Hubs)do if h.title=='Gadgetzan / Steamwheedle Port'then for _,id in ipairs(h.ids)do W.DB.selected[id]=true end end end
if #W.SelectedIDs()==0 then for _,h in pairs(W.Hubs)do if h.zone=='Tanaris'then for _,id in ipairs(h.ids)do W.DB.selected[id]=true end end end end
for _,id in ipairs(W.SelectedIDs())do
 Log[#Log+1]={questID=id};Objectives[id]={}
 for _,i in ipairs(W.Catalog[id].items)do Inventory[i.id]=1;W.DB.prices[i.id]={value=2500,time=12345};Objectives[id][#Objectives[id]+1]={type='item',objectID=i.id,numRequired=1}end
end
Fire('QUEST_LOG_UPDATE');Flush();W.Start();W.Planner.tab='Route';W.Planner.activeRoute=true;W.Planner.offset=0;W.Planner.search='';W.Focus=nil
W.DB.width=300;W.DB.opacity=.94;W.DB.collapsed=false;W.ApplyHUD();W.RefreshUI();W.HUD:Show();W.Planner:Show()
W.HUD:ClearAllPoints();W.HUD:SetPoint('TOPLEFT',UIParent,'TOPLEFT',1275,-45)
W.Planner:ClearAllPoints();W.Planner:SetPoint('TOPLEFT',UIParent,'TOPLEFT',25,-45)
''')
    import importlib.util
    spec=importlib.util.spec_from_file_location('render',root/'scripts/render_layout.py');render=importlib.util.module_from_spec(spec);spec.loader.exec_module(render)
    render.write(L,W,a.preview,a.preview_media)
    L.execute("W.DB.route=nil;W.NavigateNext();W.ShowPlanner('mine');W.RefreshUI()")
    render.write(L,W,a.preview.with_name(a.preview.stem+'-catalog'+a.preview.suffix),a.preview_media)
    L.execute("W.DB.continent='Eastern Kingdoms';W.ShowPlanner('browse');W.Planner.scroll:SetValue(2)")
    render.write(L,W,a.preview.with_name(a.preview.stem+'-zones'+a.preview.suffix),a.preview_media)
print(json.dumps({'passed':len(checks),'checks':checks,'native_tested':False},indent=2))
