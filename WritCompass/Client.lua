local addon,W=...
_G.WritCompass=W
W.State={active={},completed={},quantities={}}
W.PriceCache={};W.CountCache={}
W.Requested={}
function W.Tell(s) print('|cffd5b773Writ Compass:|r '..s) end
local function plain(v) return not issecretvalue or not issecretvalue(v) end
function W.Count(id)
    local cached=W.CountCache[id];if cached then return cached[1],cached[2] end
    local fn=C_Item and C_Item.GetItemCount or GetItemCount
    local bags=fn and fn(id,false,false,false) or 0
    if not plain(bags) or not W.Number(bags) then bags=0 end
    local bank=W.DB.bank[id] or 0
    if W.BankOpen and fn then
        local total=fn(id,true,false,true)
        if plain(total) and W.Number(total) then bank=math.max(0,total-bags);W.DB.bank[id]=bank;W.DB.bankTime=time() end
    end
    W.CountCache[id]={bags,bank};return bags,bank
end
function W.Price(id)
    local override=W.DB.prices[id]
    if override then return override.value,'Manual '..date('%m/%d',override.time) end
    local cache=W.PriceCache[id]
    if cache and GetTime()-cache.time<60 then return cache.value,cache.provider end
    local value,provider
    if TSM_API and TSM_API.GetCustomPriceValue then
        local ok,v=pcall(TSM_API.GetCustomPriceValue,W.DB.priceSource,'i:'..id)
        if ok and W.Number(v) and v>0 then value=v;provider='TSM '..W.DB.priceSource..' (data age unknown)' end
    end
    W.PriceCache[id]={time=GetTime(),value=value,provider=provider or 'No price; enter a manual quote'}
    return value,provider or 'No price; enter a manual quote'
end
function W.SetPrice(id,gold)
    if gold=='' then W.DB.prices[id]=nil
    else local n=tonumber(gold);if not W.Number(n) or n<0 or n>10000000 then return false end
        W.DB.prices[id]={value=math.floor(n*10000+.5),time=time()}
    end
    W.PriceCache[id]=nil;W.RefreshUI();return true
end
function W.Origin()
    if not C_Map or not C_Map.GetBestMapForUnit then return end
    local map=C_Map.GetBestMapForUnit('player');if not map then return end
    local p=C_Map.GetPlayerMapPosition and C_Map.GetPlayerMapPosition(map,'player')
    if p and plain(p.x) and plain(p.y) and W.Number(p.x) and W.Number(p.y) then local origin={map=map,x=p.x*100,y=p.y*100};W.WorldPoint(origin);return origin end
    return {map=map}
end
function W.WorldPoint(point)
    if not point.map or not point.x or not (C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D) then return end
    local ok,instance,pos=pcall(C_Map.GetWorldPosFromMapPos,point.map,CreateVector2D(point.x/100,point.y/100))
    if ok and pos and plain(pos.x) and plain(pos.y) and plain(instance) and W.Number(pos.x) and W.Number(pos.y) and W.Number(instance) then point.wx,point.wy,point.instance=pos.x,pos.y,instance end
end
local function worldCatalog()
    if W.WorldPrepared then return end
    if C_Map and C_Map.GetWorldPosFromMapPos and CreateVector2D then
        for _,q in pairs(W.Catalog) do W.WorldPoint(q) end
        W.WorldPrepared=true
    end
end
local function snapshot()
    W.CountCache={};W.State.active={};W.State.quantities={};W.State.completed={}
    if C_QuestLog and C_QuestLog.GetNumQuestLogEntries and C_QuestLog.GetInfo then
        for i=1,C_QuestLog.GetNumQuestLogEntries() do local info=C_QuestLog.GetInfo(i)
            if info and plain(info.questID) and W.Catalog[info.questID] then
                local id=info.questID;W.State.active[id]=true
                local quantities={};W.State.quantities[id]=quantities
                local objectives=C_QuestLog.GetQuestObjectives and C_QuestLog.GetQuestObjectives(id) or {}
                for _,o in ipairs(objectives or {}) do
                    if plain(o.numRequired) and W.Number(o.numRequired) and o.numRequired>0 and o.type=='item' then
                        local objectID=o.objectID or o.itemID
                        if plain(objectID) and objectID and objectID>0 then quantities[objectID]=o.numRequired
                        elseif plain(o.text) and type(o.text)=='string' then
                            local name=o.text:match('^(.-):%s*%d+%s*/%s*%d+') or o.text:match('^(.-)%s+%(%d+%s*/%s*%d+%)')
                            for _,item in ipairs(W.Catalog[id].items) do
                                local fn=C_Item and C_Item.GetItemInfo or GetItemInfo
                                local localized=fn and fn(item.id)
                                if not localized and not W.Requested[item.id] and C_Item and C_Item.RequestLoadItemDataByID then
                                    W.Requested[item.id]=true;C_Item.RequestLoadItemDataByID(item.id)
                                end
                                if name and localized==name then quantities[item.id]=o.numRequired end
                            end
                        end
                    end
                end
            end
        end
    end
    for id in pairs(W.Catalog) do
        local done=C_QuestLog and C_QuestLog.IsQuestFlaggedCompleted and C_QuestLog.IsQuestFlaggedCompleted(id)
        if plain(done) then W.State.completed[id]=done and true or false end
    end
    -- A repeatable writ may already have a completion flag from an earlier trip.
    -- Only QUEST_TURNED_IN identifies a delivery on the active route.
end
function W.Schedule()
    if W.Pending or not W.DB then return end
    W.Pending=true
    C_Timer.After(.3,function() W.Pending=false;snapshot();if W.RefreshUI then W.RefreshUI() end end)
end
function W.SelectedIDs(continent)
    continent=continent or W.DB.continent
    local ids={};for id,selected in pairs(W.DB.selected) do if selected and W.Catalog[id] and W.Catalog[id].continent==continent then ids[#ids+1]=id end end;table.sort(ids);return ids
end
function W.ApplySuggestion(mode)
    W.DB.selected={}
    for _,id in ipairs(W.Suggest(W.DB.continent,W.State,W.Count,mode)) do W.DB.selected[id]=true end
    W.RefreshUI()
end
function W.Plan(continent)
    continent=continent or W.DB.continent
    worldCatalog()
    local plan=W.Optimize(W.SelectedIDs(continent),continent,W.Origin(),W.DB.reverse)
    W.MapPlans=W.MapPlans or {}
    W.MapPlans[continent]=plan
    return plan
end
function W.Start()
    local plan=W.Plan()
    if #plan.ids==0 then W.Tell('Select writs with known route hubs on this continent first.');return end
    W.DB.route={ids=W.Copy(plan.ids),continent=W.DB.continent,total=#plan.ids,paused=false}
    W.DB.hidden=false
    W.ApplyHUD()
    W.HUD:Show()
    W.NavigateNext()
    W.RefreshUI()
    return true
end
function W.Current()
    return W.DB.route and W.Catalog[W.DB.route.ids[1]]
end
function W.SaveFavorite(name)
    name=(name or ''):match('^%s*(.-)%s*$')
    if name=='' or #name>48 then W.Tell('Use a route name of 1-48 characters.');return end
    local ids=W.SelectedIDs();if #ids==0 then W.Tell('Select at least one writ first.');return end
    W.DB.favorites[name]={ids=ids,continent=W.DB.continent,reverse=W.DB.reverse};W.RefreshUI()
end
function W.LoadFavorite(name)
    local f=W.DB.favorites[name];if not f then return end
    W.DB.continent=f.continent;W.DB.reverse=f.reverse;W.DB.selected={}
    for _,id in ipairs(f.ids) do if W.Catalog[id] then W.DB.selected[id]=true end end
    W.RefreshUI()
end
function W.Defer()
    local r=W.DB.route;if r and #r.ids>1 then local id=table.remove(r.ids,1);r.ids[#r.ids+1]=id;W.NavigateNext();W.RefreshUI() end
end
function W.RefreshRoute()
    local r=W.DB.route;if not r then return end
    r.ids=W.Optimize(r.ids,r.continent,W.Origin(),false).ids;W.NavigateNext();W.RefreshUI()
end
local f=CreateFrame('Frame')
for _,e in ipairs({'ADDON_LOADED','PLAYER_ENTERING_WORLD','QUEST_LOG_UPDATE','QUEST_TURNED_IN','BAG_UPDATE_DELAYED','BANKFRAME_OPENED','BANKFRAME_CLOSED','ZONE_CHANGED_NEW_AREA','GET_ITEM_INFO_RECEIVED'}) do f:RegisterEvent(e) end
f:SetScript('OnEvent',function(_,event,arg)
    if event=='ADDON_LOADED' then
        if arg~=addon then return end
        WritCompassDB=WritCompassDB or {};W.DB=WritCompassDB
        local defaults={schema=1,selected={},favorites={},prices={},bank={},journal={},pouches=W.Copy(W.GoldSamples),continent='Eastern Kingdoms',priceSource='dbmarket',width=300,scale=.9,opacity=.94,locked=false,collapsed=false,hidden=false,showCombat=false,repBonus=0}
        for k,v in pairs(defaults) do if W.DB[k]==nil then W.DB[k]=v end end
        if not W.DB.compactLayout then
            if W.DB.width==350 then W.DB.width=300 end
            if W.DB.scale==1 then W.DB.scale=.9 end
            W.DB.compactLayout=true
        end
        if not W.DB.compassLayout then W.DB.collapsed=true;W.DB.compassLayout=true end
        W.DB.width=math.max(280,math.min(440,tonumber(W.DB.width) or 300))
        W.DB.scale=math.max(.6,math.min(1.5,tonumber(W.DB.scale) or .9))
        W.DB.opacity=math.max(.35,math.min(1,tonumber(W.DB.opacity) or .94))
        snapshot();W.BuildUI();W.NavigateNext();W.RefreshUI()
        SLASH_WRITCOMPASS1='/writ';SLASH_WRITCOMPASS2='/wcompass'
        SlashCmdList.WRITCOMPASS=function(cmd)
            cmd=(cmd or ''):lower():match('^%s*(.-)%s*$')
            if cmd=='reset' then W.DB.position=nil;W.DB.width=300;W.DB.scale=.9;W.DB.opacity=.94;W.DB.hidden=false;W.DB.collapsed=true;W.ApplyHUD();W.HUD:Show()
            elseif cmd=='min' or cmd=='minimize' then W.Minimize()
            elseif cmd=='hide' then W.DB.hidden=true;W.HUD:Hide()
            elseif cmd=='hud' then W.DB.hidden=false;W.HUD:Show()
            else W.ShowPlanner() end
        end
        return
    end
    if not W.DB then return end
    if event=='GET_ITEM_INFO_RECEIVED' and not W.Requested[arg] then return end
    if event=='BANKFRAME_OPENED' then W.BankOpen=true end
    if event=='BANKFRAME_CLOSED' then W.BankOpen=false end
    if event=='QUEST_TURNED_IN' and W.Catalog[arg] then
        table.insert(W.DB.journal,1,{id=arg,time=time()});while #W.DB.journal>100 do table.remove(W.DB.journal) end
        local r=W.DB.route
        if r then for i=#r.ids,1,-1 do if r.ids[i]==arg then table.remove(r.ids,i) end end end
        W.NavigateNext()
    end
    W.Schedule()
end)
