local _,W=...
W.Version='0.7.0-codex'
W.Continents={'Eastern Kingdoms','Kalimdor','Unresolved'}
W.GoldSamples={Journeyman=3500,Expert=9900,Artisan=14800}
function W.Number(v) return type(v)=='number' and v==v and v~=math.huge and v~=-math.huge end
function W.Copy(t) local r={};for k,v in pairs(t or {}) do r[k]=type(v)=='table' and W.Copy(v) or v end;return r end
function W.Money(v)
    if not W.Number(v) then return '?' end
    local sign=v<0 and '-' or '';v=math.floor(math.abs(v)+.5)
    return sign..string.format('%dg %02ds %02dc',math.floor(v/10000),math.floor(v/100)%100,v%100)
end
function W.Quantity(q,item,state)
    local live=state.quantities and state.quantities[q.id] and state.quantities[q.id][item.id]
    if W.Number(live) and live>0 then return live,true end
    return item.count,item.confirmed
end
function W.Requirements(ids,state)
    local result={}
    for _,id in ipairs(ids) do
        local q=W.Catalog[id]
        if q then for _,i in ipairs(q.items) do
            local n,confirmed=W.Quantity(q,i,state)
            local r=result[i.id] or {id=i.id,name=i.name,need=0,provisional=false,writ=i.writ}
            r.need=r.need+(n or 0);r.provisional=r.provisional or not confirmed;result[i.id]=r
        end end
    end
    local rows={};for _,r in pairs(result) do rows[#rows+1]=r end
    table.sort(rows,function(a,b) if a.writ~=b.writ then return a.writ end;return a.name<b.name end)
    return rows
end
function W.Totals(ids,state,price,count,pouches)
    local t={rep=0,repUnknown=0,gold=0,goldUnknown=0,full=0,missing=0,unpriced=0,missingUnpriced=0,provisional=0,short=0,bank=0,rows=W.Requirements(ids,state)}
    for _,id in ipairs(ids) do local q=W.Catalog[id];if q then
        if q.rep then t.rep=t.rep+q.rep else t.repUnknown=t.repUnknown+1 end
        local g=(pouches or W.GoldSamples)[q.tier]
        if g then t.gold=t.gold+g else t.goldUnknown=t.goldUnknown+1 end
    end end
    for _,r in ipairs(t.rows) do
        r.have,r.bank=count(r.id);r.have=r.have or 0;r.bank=r.bank or 0
        r.short=math.max(0,r.need-r.have);t.short=t.short+r.short;t.bank=t.bank+math.min(r.short,r.bank)
        r.price,r.provider=price(r.id)
        if not W.Number(r.price) or r.price<0 then r.price=nil end
        if r.price then t.full=t.full+r.price*r.need;t.missing=t.missing+r.price*r.short
        else t.unpriced=t.unpriced+1;if r.short>0 then t.missingUnpriced=t.missingUnpriced+1 end end
        if r.provisional then t.provisional=t.provisional+1 end
    end
    return t
end
function W.Ready(q,state,count)
    if not state.active[q.id] then return false end
    for _,item in ipairs(q.items) do local n,confirmed=W.Quantity(q,item,state)
        if not confirmed or (count(item.id) or 0)<n then return false end
    end
    return true
end
-- Separate continent corridors. Hub order is a reviewed geographic sweep,
-- not minutes or a live taxi graph. Same-map legs are refined by coordinates.
local function distance(a,b)
    if a.wx and b.wx and a.instance==b.instance then return math.sqrt((a.wx-b.wx)^2+(a.wy-b.wy)^2)/2000 end
    if a.map and a.map==b.map and a.x and b.x then
        return math.sqrt((a.x-b.x)^2+(a.y-b.y)^2)/100
    end
    return math.abs((a.order or 0)-(b.order or 0))+1
end
W.RouteDistance=distance
function W.Optimize(ids,continent,origin,reverse)
    local groups,unresolved,excluded={}, {},0
    for _,id in ipairs(ids) do local q=W.Catalog[id]
        if q then
            if q.continent~=continent then excluded=excluded+1
            elseif not q.hubID then unresolved[#unresolved+1]=id
            else local g=groups[q.hubID]
                if not g then local h=W.Hubs[q.hubID];g={id=h.id,order=h.order,map=h.map,title=h.title,zone=h.zone,access=h.access,priority=h.priority,ids={}};groups[q.hubID]=g end
                g.ids[#g.ids+1]=id
            end
        end
    end
    local stops={};for _,g in pairs(groups) do
        local n,sx,sy,nw,wx,wy=0,0,0,0,0,0
        for _,id in ipairs(g.ids) do local q=W.Catalog[id];if q.x then n=n+1;sx=sx+q.x;sy=sy+q.y end
            if q.wx then nw=nw+1;wx=wx+q.wx;wy=wy+q.wy;g.instance=q.instance end
        end
        if n>0 then g.x,g.y=sx/n,sy/n end
        if nw>0 then g.wx,g.wy=wx/nw,wy/nw end
        stops[#stops+1]=g
    end
    table.sort(stops,function(a,b)return a.order<b.order end)
    local start=origin and W.Copy(origin)
    if start then
        for _,s in ipairs(stops) do if s.map==start.map then start.order=s.order;break end end
        if not start.order and not start.wx then start=nil end
    end
    -- Evaluate both corridor directions and every cyclic start. O(hubs^2),
    -- Each candidate keeps clustered deliveries together within one continent.
    local best,bestCost
    for direction=1,2 do for offset=1,#stops do
        local candidate,cost,last={},0,start
        for j=0,#stops-1 do
            local k=((offset-1+(direction==1 and j or -j))%#stops)+1;local s=stops[k]
            if last then cost=cost+distance(last,s) end;candidate[#candidate+1]=s;last=s
        end
        if not bestCost or cost<bestCost then best,bestCost=candidate,cost end
    end end
    stops=best or {}
    if reverse then local r={};for i=#stops,1,-1 do r[#r+1]=stops[i] end;stops=r end
    local ordered,last={},origin
    for _,s in ipairs(stops) do
        local pending=W.Copy(s.ids);s.ids={}
        while #pending>0 do
            local k=1;local score
            for i,id in ipairs(pending) do local q=W.Catalog[id]
                local d=(last and last.map==q.map and last.x and q.x) and distance(last,q) or (q.x and 10 or 100)
                if not score or d<score or (d==score and id<pending[k]) then k=i;score=d end
            end
            local id=table.remove(pending,k);s.ids[#s.ids+1]=id;ordered[#ordered+1]=id
            if W.Catalog[id].x then last=W.Catalog[id] end
        end
    end
    return {ids=ordered,stops=stops,unresolved=unresolved,excluded=excluded,score=bestCost or 0,continent=continent}
end
function W.Suggest(continent,state,count,mode)
    local ids={}
    for id,q in pairs(W.Catalog) do
        local done=state.completed[id] and not state.active[id]
        if q.continent==continent and q.hubID and not done then
            local include=mode=='catalog' or (mode=='accepted' and state.active[id]) or (mode=='ready' and W.Ready(q,state,count))
            if mode=='short' then include=(q.priority=='A' or q.priority=='B') end
            if include then ids[#ids+1]=id end
        end
    end
    table.sort(ids);return ids
end
