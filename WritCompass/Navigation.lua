local _,W=...
function W.ClearPin()
    if W.TomPin and TomTom and TomTom.RemoveWaypoint then pcall(TomTom.RemoveWaypoint,TomTom,W.TomPin) end
    W.TomPin=nil;W.Target=nil
    if W.MapPin and not W.PreviewTarget then W.MapPin:Hide() end
end
-- A catalog inspection temporarily owns the world-map display only.
-- The active trip, compass bearing and optional TomTom waypoint stay independent.
local function clientTurnIn(q)
    if not (W.State.active[q.id] and C_QuestLog and C_QuestLog.IsComplete and C_QuestLog.IsComplete(q.id)
        and GetQuestUiMapID and C_QuestLog.GetQuestsOnMap and C_Map and C_Map.GetMapInfo) then return end
    local mapID=GetQuestUiMapID(q.id)
    local map=mapID and mapID>0 and C_Map.GetMapInfo(mapID)
    if not map or not map.name or not (Enum and Enum.UIMapType and map.mapType==Enum.UIMapType.Zone) then return end
    for _,poi in ipairs(C_QuestLog.GetQuestsOnMap(mapID) or {}) do
        if poi.questID==q.id and not poi.isMapIndicatorQuest and type(poi.x)=='number' and type(poi.y)=='number'
            and poi.x>0 and poi.x<1 and poi.y>0 and poi.y<1 then
            return {id=q.id,name=q.name,npc='Quest Turn-In',zone=map.name,map=mapID,x=poi.x*100,y=poi.y*100,
                evidence='Ready-to-turn-in marker from your quest log.'}
        end
    end
end
function W.PreviewWrit(q)
    if not q then return end
    if InCombatLockdown and InCombatLockdown() then W.Tell('Open the writ map after combat.');return end
    if not (q.x and q.y) then q=clientTurnIn(q) or q end
    if not q.map then W.Tell('No published pin for this writ. Check again when your quest log shows a turn-in marker.');return end
    if WorldMapFrame and WorldMapFrame:IsShown() and WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(q.map)
    elseif OpenWorldMap then OpenWorldMap(q.map)
    elseif WorldMapFrame and WorldMapFrame.SetMapID then WorldMapFrame:Show();WorldMapFrame:SetMapID(q.map) end
    local m=WorldMapFrame
    if not m or not m:IsShown() then W.Tell('The zone map could not be opened.');return end
    if not m.writCompassPreviewHook then
        m:HookScript('OnHide',function()
            if not W.PreviewTarget then return end
            W.PreviewTarget=nil;W.PreviewNumber=nil
            W.UpdateMapPin()
            W.ShowPlanner()
        end)
        m.writCompassPreviewHook=true
    end
    W.PreviewTarget=q;W.PreviewNumber=nil
    -- A single numbered atlas pin may represent several deliveries.
    for _,pin in ipairs(W.Planner.atlas.pins) do
        if pin:IsShown() and pin.point then
            for _,entry in ipairs(pin.point.entries) do
                if entry.id==q.id then W.PreviewNumber=pin.point.entries[1].visit;break end
            end
        end
    end
    W.Planner:Hide()
    W.UpdateMapPin()
    local api=OpenMapAPI
    if q.x and q.y and api and api.IsStitched and api.IsStitched() and api.WorldFromMap and api.ShowWorld then
        local u,v=api.WorldFromMap(q.map,q.x/100,q.y/100)
        if u and v then api.ShowWorld(u,v) end
    end
    if not q.x or not q.y then W.Tell(q.zone..' — only the area is recorded for '..q.npc..'.') end
end
function W.NavigateNext(openMap)
    W.ClearPin()
    local q=W.Current();local r=W.DB.route
    if not q or r.paused then return end
    if not q.map or not q.x then W.Tell('Exact pin unavailable for '..q.name..'. Read the route access note.');return end
    W.Target=q
    if TomTom and type(TomTom.AddWaypoint)=='function' then
        local ok,pin=pcall(TomTom.AddWaypoint,TomTom,q.map,q.x/100,q.y/100,{title='Writ: '..q.name,persistent=false,from='WritCompass',world=true,minimap=true,crazy=false})
        if ok then W.TomPin=pin end
    end
    -- Standalone pin belongs to this addon, never replaces another user's pin.
    if openMap and not (InCombatLockdown and InCombatLockdown()) then
        if OpenWorldMap then OpenWorldMap(q.map)
        elseif WorldMapFrame and WorldMapFrame.SetMapID then WorldMapFrame:SetMapID(q.map);WorldMapFrame:Show() end
    end
    W.UpdateMapPin()
end
local function markerLevel(m,canvas,api,stitched)
    local levels=m.GetPinFrameLevelsManager and m:GetPinFrameLevelsManager()
    local level=levels and levels:GetValidFrameLevel('PIN_FRAME_LEVEL_AREA_POI') or canvas:GetFrameLevel()+20
    local artTop=stitched and api.ArtTopLevel and api.ArtTopLevel()
    if artTop then
        local icons=levels and levels:GetValidFrameLevel('PIN_FRAME_LEVEL_OPENMAP_ICONS')
        level=math.max(level,artTop,icons or 0)
    end
    return level+8
end
local function project(q,host,api,stitched)
    local x,y
    if host==q.map then x,y=q.x/100,q.y/100
    elseif host and stitched and api.WorldFromMap and api.MapFromWorld then
        local u,v=api.WorldFromMap(q.map,q.x/100,q.y/100)
        if u and v then x,y=api.MapFromWorld(host,u,v) end
    end
    return x,y
end
function W.UpdateMapPin()
    local q=W.PreviewTarget or W.Target;local m=WorldMapFrame
    if not q or not q.x or not q.y or not m or not m.GetCanvas or not m:IsShown() then if W.MapPin then W.MapPin:Hide() end;return end
    local canvas=m:GetCanvas()
    local host=m:GetMapID()
    local api=OpenMapAPI
    local stitched=api and api.IsStitched and api.IsStitched()
    local x,y=project(q,host,api,stitched)
    if not x or not y or not canvas or canvas:GetWidth()<=0 or canvas:GetHeight()<=0 then
        if W.MapPin then W.MapPin:Hide() end
        return
    end
    if not W.MapPin then
        local pin=CreateFrame('Button',nil,canvas);pin:SetSize(34,34)
        pin.icon=pin:CreateTexture(nil,'OVERLAY');pin.icon:SetAllPoints()
        pin.number=pin:CreateFontString(nil,'OVERLAY');pin.number:SetPoint('CENTER')
        pin.number:SetFont('Fonts\\FRIZQT__.TTF',14,'OUTLINE');pin.number:SetTextColor(1,.95,.8)
        pin.label=pin:CreateFontString(nil,'OVERLAY');pin.label:SetPoint('LEFT',pin,'RIGHT',4,0)
        pin.label:SetFont('Fonts\\FRIZQT__.TTF',14,'OUTLINE');pin.label:SetTextColor(1,.95,.8)
        local plate=pin:CreateTexture(nil,'BACKGROUND');plate:SetColorTexture(.08,.045,.02,.92)
        plate:SetPoint('TOPLEFT',pin.label,'TOPLEFT',-4,3);plate:SetPoint('BOTTOMRIGHT',pin.label,'BOTTOMRIGHT',4,-3)
        pin:SetScript('OnEnter',function(self)
            local target=W.PreviewTarget or W.Target
            if not target then return end
            GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetText(target.name)
            GameTooltip:AddLine(target.npc,1,.85,.5)
            GameTooltip:AddLine(string.format('%s  %.1f, %.1f',target.zone,target.x,target.y),1,1,1)
            GameTooltip:AddLine(target.evidence,.7,.7,.7,true);GameTooltip:Show()
        end)
        pin:SetScript('OnLeave',function()GameTooltip:Hide()end);W.MapPin=pin
    end
    local pin=W.MapPin
    local level=markerLevel(m,canvas,api,stitched)
    if pin:GetFrameLevel()~=level and not (InCombatLockdown and InCombatLockdown()) then pin:SetFrameLevel(level) end
    -- Keep the marker readable at any canvas zoom; offsets are in the pin's own scale.
    local scale=m:GetEffectiveScale()/canvas:GetEffectiveScale()
    pin:SetScale(scale);pin:ClearAllPoints()
    pin:SetPoint('CENTER',canvas,'TOPLEFT',canvas:GetWidth()*x/scale,-canvas:GetHeight()*y/scale)
    pin.icon:SetTexture(W.AtlasMedia..(W.PreviewTarget and 'Pin' or 'Current'))
    pin.number:SetText(W.PreviewTarget and (W.PreviewNumber or '?') or 1)
    pin.label:SetText(q.npc);pin:Show()
end
local mapContinents={[1414]='Kalimdor',[1415]='Eastern Kingdoms'}
for _,hub in pairs(W.Hubs) do mapContinents[hub.map]=hub.continent end

local function makeRoutePin(layer)
    local pin=CreateFrame('Frame',nil,layer)
    pin:SetSize(26,26)
    local face=pin:CreateTexture(nil,'ARTWORK');face:SetAllPoints();face:SetTexture(W.AtlasMedia..'Pin')
    pin.number=pin:CreateFontString(nil,'OVERLAY');pin.number:SetPoint('CENTER')
    pin.number:SetFont('Fonts\\FRIZQT__.TTF',12,'OUTLINE');pin.number:SetTextColor(1,.95,.8)
    pin:EnableMouse(true)
    if pin.SetMouseClickEnabled then pin:SetMouseClickEnabled(false) end
    pin:SetScript('OnEnter',function(self)
        local q=self.writs[1]
        GameTooltip:SetOwner(self,'ANCHOR_RIGHT');GameTooltip:SetText(q.npc)
        GameTooltip:AddLine(string.format('%s  %.1f, %.1f',q.zone,q.x,q.y),1,.85,.5)
        for _,writ in ipairs(self.writs) do GameTooltip:AddLine(writ.name,1,1,1) end
        GameTooltip:Show()
    end)
    pin:SetScript('OnLeave',function()GameTooltip:Hide()end)
    return pin
end

local function drawThread(layer,index,a,b,scale)
    local pair=layer.threads[index]
    if not pair then
        pair={layer:CreateLine(nil,'BACKGROUND'),layer:CreateLine(nil,'ARTWORK')}
        pair[1]:SetColorTexture(.20,.08,.03,.94)
        pair[2]:SetColorTexture(.95,.28,.12,1)
        layer.threads[index]=pair
    end
    for i,line in ipairs(pair) do
        line:SetThickness((i==1 and 5 or 2.5)*scale)
        line:SetStartPoint('TOPLEFT',layer,a.px,a.py)
        line:SetEndPoint('TOPLEFT',layer,b.px,b.py)
        line:Show()
    end
end

function W.UpdateWorldRoute()
    local m=WorldMapFrame
    local layer=W.WorldRouteLayer
    if not (m and m:IsShown() and m.GetCanvas and W.DB and next(W.DB.selected)) then
        if layer then layer:Hide() end
        return
    end
    local host=m:GetMapID()
    local continent=mapContinents[host]
    local canvas=m:GetCanvas()
    local api=OpenMapAPI
    local stitched=api and api.IsStitched and api.IsStitched()
    if stitched and not continent then
        local u,v
        if api.GetView then u,v=api.GetView() end
        local center=u and v and api.MapAt and api.MapAt(u,v)
        continent=mapContinents[center] or W.DB.continent
    end
    if not continent or not canvas or canvas:GetWidth()<=0 or canvas:GetHeight()<=0
        or (not stitched and (host==1414 or host==1415)) then
        if layer then layer:Hide() end
        return
    end
    local plan=W.MapPlans and W.MapPlans[continent] or W.Plan(continent)
    if #plan.ids==0 then if layer then layer:Hide() end;return end
    if not layer then
        layer=CreateFrame('Frame',nil,canvas);layer:SetAllPoints(canvas)
        layer.pins={};layer.threads={};W.WorldRouteLayer=layer
    end
    local width,height=canvas:GetWidth(),canvas:GetHeight()
    local scale=m:GetEffectiveScale()/canvas:GetEffectiveScale()
    local level=markerLevel(m,canvas,api,stitched)-3
    if layer:GetFrameLevel()~=level and not (InCombatLockdown and InCombatLockdown()) then layer:SetFrameLevel(level) end
    layer:Show()
    if layer.plan==plan and layer.host==host and layer.width==width and layer.height==height
        and layer.cachedScale==scale and layer.stitched==stitched then return end
    layer.host,layer.width,layer.height,layer.cachedScale,layer.stitched=host,width,height,scale,stitched
    local recipients={}
    local pinCount,threadCount=0,0
    local previous
    local retry=false
    for visit,id in ipairs(plan.ids) do
        local q=W.Catalog[id]
        local pin
        if q.x and q.y and (q.map==host or stitched) then
            local x,y=project(q,host,api,stitched)
            if x and y then
                local key=q.map..'/'..q.npc
                pin=recipients[key]
                if not pin then
                    pinCount=pinCount+1
                    pin=layer.pins[pinCount] or makeRoutePin(layer)
                    layer.pins[pinCount]=pin;recipients[key]=pin
                    pin.map,pin.px,pin.py=q.map,width*x,-height*y
                    pin.writs={};pin.number:SetText(visit)
                    pin:SetScale(scale);pin:ClearAllPoints()
                    pin:SetPoint('CENTER',layer,'TOPLEFT',pin.px/scale,pin.py/scale);pin:Show()
                end
                pin.writs[#pin.writs+1]=q
                if previous and previous.map==pin.map and (previous.px~=pin.px or previous.py~=pin.py) then
                    threadCount=threadCount+1
                    drawThread(layer,threadCount,previous,pin,scale)
                end
            elseif q.map==host then retry=true end
        end
        previous=pin
    end
    for i=pinCount+1,#layer.pins do layer.pins[i]:Hide() end
    for i=threadCount+1,#layer.threads do
        for _,line in ipairs(layer.threads[i]) do line:Hide() end
    end
    layer.plan=not retry and plan or nil
end

-- A player can open the world map directly, even with the HUD and planner closed.
if C_Timer and C_Timer.NewTicker then C_Timer.NewTicker(.5,function()
    if WorldMapFrame and WorldMapFrame:IsShown() then
        if W.Target or W.PreviewTarget then W.UpdateMapPin() end
        W.UpdateWorldRoute()
    end
end) end
function W.Bearing()
    local q=W.Target
    if not q then
        if not W.Current() then return '' end
        if W.DB.route.paused then return 'Guidance paused' end
        return 'No exact pin recorded'
    end
    local p=W.Origin()
    if not p or p.map~=q.map or not p.x then return q.zone..'  '..string.format('%.1f, %.1f',q.x,q.y) end
    local dx,dy=q.x-p.x,q.y-p.y
    if math.abs(dx)<.5 and math.abs(dy)<.5 then return 'Near recorded pin - turn in to advance' end
    local ns=dy<-.5 and 'N' or (dy>.5 and 'S' or '')
    local ew=dx>.5 and 'E' or (dx<-.5 and 'W' or '')
    return 'Head '..ns..ew..'  |  '..string.format('%.1f, %.1f',q.x,q.y)
end

-- GetWorldPosFromMapPos gives north and west in yards. Player facing and
-- Texture:SetRotation both increase counterclockwise from the forward axis.
function W.GPS(q)
    if not q then return nil,'' end
    if W.DB.route and W.DB.route.paused then return nil,'Guidance paused' end
    if not q.map or not q.x or not q.y then return nil,'No recorded coordinates' end
    if not q.wx then W.WorldPoint(q) end
    local north,west
    if q.wx and UnitPosition then
        local px,py,_,instance=UnitPosition('player')
        local secret=issecretvalue and (issecretvalue(px) or issecretvalue(py) or issecretvalue(instance))
        if not secret and W.Number(px) and W.Number(py) and instance==q.instance then
            north,west=q.wx-px,q.wy-py
        end
    end
    if not north then
        local player=W.Origin()
        if not player or not player.x then return nil,'Position unavailable' end
        if player.wx and q.wx and player.instance==q.instance then
            north,west=q.wx-player.wx,q.wy-player.wy
        elseif player.map==q.map and C_Map.GetMapWorldSize then
            local w,h=C_Map.GetMapWorldSize(q.map)
            if w and h and w>0 and h>0 then
                north=(player.y-q.y)*h/100;west=(player.x-q.x)*w/100
            end
        end
    end
    if not north then return nil,'Travel to '..q.zone end
    local distance=math.sqrt(north*north+west*west)
    if distance<=8 then return nil,'At turn-in location' end
    local facing=GetPlayerFacing and GetPlayerFacing()
    if (issecretvalue and issecretvalue(facing)) or not W.Number(facing) then return nil,'Facing unavailable' end
    return math.atan2(west,north)-facing,string.format('%d yd',math.floor(distance+.5))
end
