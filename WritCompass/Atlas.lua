local _, W = ...
local continents = { ["Eastern Kingdoms"] = 1415, Kalimdor = 1414 }
local media = "Interface\\AddOns\\WritCompass\\Media\\"
W.AtlasMedia = media

local function caption(parent, size, x, y, width, height)
    local s = parent:CreateFontString(nil, "OVERLAY")
    s:SetFont("Fonts\\FRIZQT__.TTF", size, "")
    s:SetTextColor(.23, .15, .075)
    s:SetJustifyH("LEFT")
    s:SetJustifyV("TOP")
    s:SetSize(width, height)
    s:SetPoint("TOPLEFT", x, -y)
    return s
end

function W.BuildAtlas(parent)
    local atlas = CreateFrame("Frame", nil, parent, "BackdropTemplate")
    atlas:SetSize(338, 507)
    atlas:SetPoint("TOPLEFT", 847, -140)
    local mount=atlas:CreateTexture(nil,"BACKGROUND")
    mount:SetTexture(media.."FolioChart")
    mount:SetPoint("TOPLEFT",-4,4);mount:SetPoint("BOTTOMRIGHT",7,-7)
    atlas.title = caption(atlas, 22, 14, 10, 310, 28)
    atlas.mode = caption(atlas, 13, 15, 42, 306, 20)
    atlas.canvas = CreateFrame("Frame", nil, atlas)
    atlas.canvas:SetPoint("TOPLEFT", 8, -66)
    atlas.canvas:SetSize(322, 344)
    atlas.empty = caption(atlas.canvas, 14, 23, 139, 268, 65)
    atlas.empty:SetJustifyH("CENTER")
    atlas.note = caption(atlas, 14, 14, 421, 310, 75)
    atlas.tiles, atlas.pins, atlas.lines = {}, {}, {}
    return atlas
end

local function project(q, mapID)
    if not (q and q.map and q.x and q.y and mapID) then return end
    local l,r,t,b = 0,1,0,1
    if q.map ~= mapID then
        if not (C_Map and C_Map.GetMapRectOnMap) then return end
        l,r,t,b = C_Map.GetMapRectOnMap(q.map, mapID)
        if not (l and r and t and b and r>l and b>t) then return end
    end
    local x,y = l+(r-l)*q.x/100, t+(b-t)*q.y/100
    if x>=0 and x<=1 and y>=0 and y<=1 then return x,y end
end

local function mapArt(mapID)
    if not (mapID and C_Map and C_Map.GetMapArtLayers and C_Map.GetMapArtLayerTextures) then return end
    local layers = C_Map.GetMapArtLayers(mapID)
    local layer = layers and layers[1]
    if not (layer and layer.layerWidth>0 and layer.layerHeight>0 and layer.tileWidth>0 and layer.tileHeight>0) then return end
    local files = C_Map.GetMapArtLayerTextures(mapID,1)
    if files and #files>0 then return layer,files end
end

local function fit(canvas,layer,points)
    local cw,ch,w,h=canvas:GetWidth(),canvas:GetHeight(),layer.layerWidth,layer.layerHeight
    local left,right,top,bottom=1,0,1,0
    for _,p in ipairs(points) do
        left,right=math.min(left,p.x),math.max(right,p.x)
        top,bottom=math.min(top,p.y),math.max(bottom,p.y)
    end
    local s=math.max(cw/w,ch/h)
    local cx,cy=.5,.5
    if #points>0 then
        cx,cy=(left+right)/2,(top+bottom)/2
        s=math.max(math.min(cw/w,ch/h),math.min((cw-36)/(w*math.max(.27,right-left)),(ch-36)/(h*math.max(.28,bottom-top))))
    end
    local function offset(size,total,center)
        if total<=size then return (size-total)/2 end
        return math.max(size-total,math.min(0,size/2-center*total))
    end
    return s,offset(cw,w*s,cx),offset(ch,h*s,cy)
end

local function tiles(a,layer,files,s,ox,oy)
    local canvas=a.canvas
    local cols=math.ceil(layer.layerWidth/layer.tileWidth)
    local tw,th=layer.tileWidth*s,layer.tileHeight*s
    for i,file in ipairs(files) do
        local x=ox+((i-1)%cols)*tw
        local y=oy+math.floor((i-1)/cols)*th
        local l,t=math.max(0,x),math.max(0,y)
        local r=math.min(canvas:GetWidth(),ox+layer.layerWidth*s,x+tw)
        local b=math.min(canvas:GetHeight(),oy+layer.layerHeight*s,y+th)
        if r>l and b>t then
            local tex=a.tiles[i]
            if not tex then tex=canvas:CreateTexture(nil,"BACKGROUND");a.tiles[i]=tex end
            tex:SetTexture(file)
            tex:SetTexCoord(math.max(0,(l-x)/tw),math.min(1,(r-x)/tw),math.max(0,(t-y)/th),math.min(1,(b-y)/th))
            tex:ClearAllPoints();tex:SetPoint("TOPLEFT",l,-t);tex:SetSize(r-l,b-t);tex:Show()
        end
    end
end

local function leg(a,from,to)
    local dx,dy=to.px-from.px,to.py-from.py
    local length=math.sqrt(dx*dx+dy*dy)
    if length<2 then return end
    for start=0,length-1,10 do
        a.usedLines=a.usedLines+1
        local line=a.lines[a.usedLines]
        if not line then
            line=a.canvas:CreateLine(nil,"ARTWORK");a.lines[a.usedLines]=line
            line:SetColorTexture(.73,.095,.055,.98);line:SetThickness(2.7)
        end
        local p,q=start/length,math.min(start+6,length)/length
        line:SetStartPoint("TOPLEFT",a.canvas,from.px+dx*p,-from.py-dy*p)
        line:SetEndPoint("TOPLEFT",a.canvas,from.px+dx*q,-from.py-dy*q)
        line:Show()
    end
end

-- Nearby destinations may occupy the same screen pixels. Keep the earliest
-- recorded position as the marker and preserve every visit in its tooltip.
local function readablePins(points)
    local markers={}
    for _,p in ipairs(points) do
        local nearest,dist=nil,23*23
        for _,m in ipairs(markers) do
            local d=(m.px-p.px)^2+(m.py-p.py)^2
            if d<dist then nearest,dist=m,d end
        end
        if nearest then
            for _,entry in ipairs(p.entries) do nearest.entries[#nearest.entries+1]=entry end
        else
            local entries={}
            for _,entry in ipairs(p.entries) do entries[#entries+1]=entry end
            markers[#markers+1]={px=p.px,py=p.py,x=p.x,y=p.y,zone=p.zone,entries=entries}
        end
    end
    for _,m in ipairs(markers) do table.sort(m.entries,function(a,b)return a.visit<b.visit end) end
    return markers
end

local function pin(a,index,point,active)
    local p=a.pins[index]
    if not p then
        p=CreateFrame("Button",nil,a.canvas);a.pins[index]=p
        p:SetSize(25,25)
        p.face=p:CreateTexture(nil,"ARTWORK");p.face:SetAllPoints()
        p.number=p:CreateFontString(nil,"OVERLAY")
        p.number:SetPoint("CENTER");p.number:SetFont("Fonts\\FRIZQT__.TTF",11,"OUTLINE")
        p.number:SetTextColor(1,.95,.8)
        p:SetScript("OnEnter",function(self)
            GameTooltip:SetOwner(self,"ANCHOR_RIGHT")
            GameTooltip:SetText(self.point.zone)
            for _,entry in ipairs(self.point.entries) do
                local q=W.Catalog[entry.id]
                GameTooltip:AddLine(entry.visit..". "..q.npc.."  /  "..q.name.."  ("..q.zone.." "..q.x..", "..q.y..")",.96,.85,.58,true)
            end
            GameTooltip:Show()
        end)
        p:SetScript("OnLeave",function()GameTooltip:Hide()end)
    end
    p.point=point
    local first=point.entries[1].visit
    p:SetFrameLevel(a.canvas:GetFrameLevel()+2+(first==1 and 1 or 0))
    p.face:SetTexture(media..(active and first==1 and "Current" or "Pin"))
    p.number:SetText(first);p:ClearAllPoints();p:SetPoint("CENTER",a.canvas,"TOPLEFT",point.px,-point.py);p:Show()
end

function W.DrawAtlas(a,continent,ids,active,paused)
    local key=continent.."/"..(active and (paused and "paused" or "active") or "draft").."/"..table.concat(ids,",")
    if a.key==key and (not a.retryAt or GetTime()<a.retryAt) then return end
    a.key=key;a.retryAt=nil;a.usedLines=0
    for _,pool in ipairs({a.pins,a.tiles,a.lines}) do for _,region in pairs(pool) do region:Hide() end end
    a.title:SetText(continent)
    a.mode:SetText(active and (paused and "Active Route  /  Paused" or "Active Route") or "Route Preview")
    local points,visits,byPosition,unknown={},{},{},{}
    local mapID=continents[continent]
    local retry=false
    for visit,id in ipairs(ids) do
        local q=W.Catalog[id]
        local x,y=project(q,mapID)
        if x then
            local location=string.format("%.7f/%.7f",x,y)
            local p=byPosition[location]
            if not p then
                p={x=x,y=y,zone=q.zone,entries={}}
                byPosition[location]=p;points[#points+1]=p
            end
            p.entries[#p.entries+1]={id=id,visit=visit}
            visits[visit]=p
        elseif q then
            retry=retry or (mapID~=nil and q.x~=nil)
            unknown[#unknown+1]=(q.x and "Position unavailable" or "Area only").." - "..q.zone
        end
    end
    local layer,files=mapArt(mapID)
    a.empty:SetShown(not layer)
    if layer then
        local s,ox,oy=fit(a.canvas,layer,points)
        tiles(a,layer,files,s,ox,oy)
        for _,p in ipairs(points) do p.px=ox+p.x*layer.layerWidth*s;p.py=oy+p.y*layer.layerHeight*s end
        for i=2,#ids do if visits[i-1] and visits[i] then leg(a,visits[i-1],visits[i]) end end
        for i,p in ipairs(readablePins(points)) do pin(a,i,p,active) end
    else
        a.empty:SetText(mapID and "The client map is unavailable." or "No confirmed continent map.")
    end
    if mapID and (not layer or retry) then a.retryAt=GetTime()+2 end
    local first=W.Catalog[ids[1]]
    local lines={}
    if first then
        lines[1]=(active and "Next Stop" or "First Stop").."  /  "..first.zone
        lines[2]=first.npc
        if #unknown>0 then lines[#lines+1]=unknown[1]..(#unknown>1 and " (+"..(#unknown-1)..")" or "") end
    else
        lines[1]=active and "Route complete." or "Choose a destination to preview its deliveries."
    end
    a.note:SetText(table.concat(lines,"\n"))
end

