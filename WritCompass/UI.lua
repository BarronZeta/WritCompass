local _,W=...
local ink={.055,.07,.085};local panel={.085,.105,.12};local edge={.30,.35,.37};local gold={.84,.72,.45};local cream={.93,.94,.89};local muted={.62,.69,.71};local good={.44,.79,.69}
local font='Fonts\\FRIZQT__.TTF'
local darkInk={.19,.115,.055}
local warmInk={.34,.22,.12}
local forest={.14,.26,.13}
local paperBorder={.54,.40,.23}
local paperFill={.94,.865,.70}
local function paper(f)
    while f do
        if f.atlasPaper then return true end
        f=f:GetParent()
    end
end
local function paint(f,color)
    f:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8',edgeFile='Interface\\Buttons\\WHITE8X8',edgeSize=1})
    if paper(f) then
        f:SetBackdropColor(.91,.83,.66,color==panel and .70 or 1)
        f:SetBackdropBorderColor(.49,.36,.20,.70)
    else f:SetBackdropColor(unpack(color or ink));f:SetBackdropBorderColor(unpack(edge)) end
end
local function label(parent,size,color)
    if paper(parent) then color=color==muted and warmInk or color==good and forest or darkInk end
    local s=parent:CreateFontString(nil,'OVERLAY');s:SetFont(font,size,'');s:SetTextColor(unpack(color or cream));s:SetJustifyH('LEFT');s:SetJustifyV('TOP');s:SetWordWrap(true);return s
end
local function text(parent,value,x,y,w,h,size,color)
    local s=label(parent,size or 12,color);s:SetPoint('TOPLEFT',x,-y);s:SetSize(w,h);s:SetText(value);return s
end
-- Keep the engraved corners the same width on narrow filters and wide actions.
local function buttonSkin(b, face, cap)
    b.skin={}
    for i,uv in ipairs({{0,.0625},{.0625,.9375},{.9375,1}}) do
        local part=b:CreateTexture(nil,'BORDER')
        part:SetTexture(W.AtlasMedia..face);part:SetTexCoord(uv[1],uv[2],0,1)
        if i==2 then
            part:SetPoint('TOPLEFT',cap,0);part:SetPoint('BOTTOMRIGHT',-cap,0)
        else
            local side=i==1 and 'LEFT' or 'RIGHT'
            part:SetPoint('TOP'..side);part:SetPoint('BOTTOM'..side);part:SetWidth(cap)
        end
        b.skin[i]=part
    end
    b.restFace=face
end
local function button(parent,value,x,y,w,fn,ornament)
    local b=CreateFrame('Button',nil,parent,'BackdropTemplate');b:SetPoint('TOPLEFT',x,-y);b:SetSize(w,26)
    if paper(parent) then
        if ornament then
            buttonSkin(b,'Tab',8)
        else
            b.restFace='Control'
            b:SetBackdrop({bgFile=W.AtlasMedia..'Control'})
            b:SetBackdropColor(1,1,1,1)
        end
        local function tint(self,r,g,b)
            if self.skin then
                for _,part in ipairs(self.skin) do part:SetVertexColor(r,g,b) end
            else self:SetBackdropColor(r,g,b,1) end
        end
        local function rest(self)tint(self,.96,.94,.90)end
        local function hover(self)if self:IsEnabled() then tint(self,1,1,1)end end
        b:SetScript('OnEnter',hover)
        b:SetScript('OnMouseDown',function(self)if self:IsEnabled() then tint(self,.80,.76,.68)end end)
        b:SetScript('OnMouseUp',hover);b:SetScript('OnHide',rest);b:SetScript('OnLeave',rest)
        rest(b)
    else
        paint(b,panel)
        b:SetScript('OnEnter',function(self)self:SetBackdropBorderColor(unpack(gold))end)
        b:SetScript('OnLeave',function(self)self:SetBackdropBorderColor(unpack(edge))end)
    end
    b.caption=label(b,12,cream);b.caption:SetPoint('CENTER');b.caption:SetSize(w-12,17);b.caption:SetJustifyV("MIDDLE");b.caption:SetJustifyH('CENTER');b.caption:SetText(value)
    b:SetScript('OnClick',fn)
    function b:SetText(s)self.caption:SetText(s)end
    return b
end
local function edit(parent,x,y,w,value)
    local backing=CreateFrame('Frame',nil,parent,'BackdropTemplate');backing:SetPoint('TOPLEFT',x,-y);backing:SetSize(w,25);paint(backing,panel)
    local e=CreateFrame('EditBox',nil,backing);e:SetPoint('TOPLEFT',8,0);e:SetSize(w-16,25);e:SetAutoFocus(false);e:SetFont(font,13,'');if paper(parent) then e:SetTextColor(unpack(darkInk)) end;e:SetText(value or '');e:SetMaxLetters(120);e:SetScript('OnEscapePressed',function(self)self:ClearFocus()end);return e
end
local function tip(frame,lines)
    GameTooltip:SetOwner(frame,'ANCHOR_RIGHT');GameTooltip:SetText(lines[1] or '')
    for i=2,#lines do GameTooltip:AddLine(lines[i],.82,.85,.82,true) end;GameTooltip:Show()
end
local function enable(b,available)
    b:SetEnabled(available)
    b:SetAlpha(available and 1 or .42)
end
local function selectButton(b,selected)
    if b.index then
        b.selected=selected
        b.mark:SetShown(selected)
        b.caption:SetTextColor(unpack(selected and forest or darkInk))
        return
    end
    if b.restFace then
        local face=selected and 'Seal' or b.restFace
        if b.currentFace~=face then
            if b.skin then
                for _,part in ipairs(b.skin) do part:SetTexture(W.AtlasMedia..face) end
            else
                b:SetBackdrop({bgFile=W.AtlasMedia..face})
                b:SetBackdropColor(.96,.94,.90,1)
            end
            b.currentFace=face
            b.caption:SetTextColor(unpack(selected and cream or darkInk))
        end
        return
    end
    b:SetBackdropColor(unpack(selected and {.20,.18,.13} or panel))
    b.caption:SetTextColor(unpack(selected and gold or cream))
end
local function setTab(f,name)
    if f.menu then f.menu:Hide() end
    f.tab=name
    f.offset=0
    W.Focus=nil
    f.searchBox:ClearFocus()
    if f.search~='' then f.searchBox:SetText('') else W.RefreshUI() end
end
local function amount(n,unknown) return (unknown>0 and '>=' or '')..W.Money(n)..(unknown>0 and ' + '..unknown..' unpriced' or '') end
local function adjustedRep(t) return math.floor(t.rep*(1+W.DB.repBonus/100)+.5) end
local function availableWrit(id)
    return W.State.active[id] or not W.State.completed[id]
end
local function showDetail(q)
    W.Focus=q.id;W.RefreshUI()
end
local function toggleGuidance()
    local route=W.DB.route
    if not route then return end
    route.paused=not route.paused
    W.NavigateNext()
    W.RefreshUI()
end
local function plate(parent,x,y,w,h,color)
    local f=CreateFrame('Frame',nil,parent,'BackdropTemplate')
    f:SetPoint('TOPLEFT',x,-y);f:SetSize(w,h);paint(f,panel)
    f:SetBackdropColor(unpack(color or paperFill))
    return f
end
local function rowStyle(row,position,selected,nextStop)
    if nextStop or selected then
        row:SetBackdropColor(.42,.52,.23,nextStop and .28 or .16)
    elseif position%2==0 then
        row:SetBackdropColor(.48,.31,.13,.07)
    else
        row:SetBackdropColor(1,.94,.78,.15)
    end
    row.indicator:SetShown(nextStop or selected)
end
local function questTooltip(self,q)
    local t=W.Totals({q.id},W.State,W.Price,W.Count,W.DB.pouches)
    local lines={q.name,q.tier..' | '..(q.rep or '?')..' base rep',q.npc..' - '..q.zone,q.evidence,'Access notes are Alliance-focused.',q.access,'Full purchase estimate: '..amount(t.full,t.unpriced),'Missing supplies estimate: '..amount(t.missing,t.missingUnpriced)}
    if t.provisional>0 then lines[#lines+1]='Unaccepted quantities assume one each. Live quest objectives override this.' end
    for _,r in ipairs(t.rows) do lines[#lines+1]=r.need..' x '..r.name..' | bags '..r.have..', bank '..r.bank end
    tip(self,lines)
end
local function updateGPS(h)
    local q=W.Current()
    h.gps:SetShown(q~=nil)
    if not q then return end
    local angle,message=W.GPS(q)
    h.needle:SetShown(angle~=nil)
    if angle then h.needle:SetRotation(angle) end
    h.distance:SetText(message)
end
local function arrangeCard(h)
    local width=W.DB.width
    local body=h.body
    body:SetWidth(width)
    local margin=math.floor(width*.052)
    local header=math.floor(width*.10+.5)
    local active=W.Current()~=nil
    h.header:SetHeight(header)
    local badgeH=math.floor(header*.52)
    local badgeW=math.max(math.floor(badgeH*1.82),#(h.stop:GetText() or '')*7+8)
    h.badge:SetSize(badgeW,badgeH)
    h.badge:ClearAllPoints();h.badge:SetPoint('LEFT',h.header,'LEFT',math.floor(width*.080),-1)
    local titleX=active and math.floor(width*.080)+badgeW+17 or margin
    h.destination:ClearAllPoints();h.destination:SetPoint('LEFT',h.header,'LEFT',titleX,-1)
    h.destination:SetSize(width-titleX-margin,header-7)
    local y=header+4
    for _,line in ipairs({h.recipient,h.quest,h.coords,h.rewards}) do
        local reserve=(line==h.recipient or line==h.quest) and width*.22 or 0
        line:SetWidth(width-2*margin-reserve)
        line:ClearAllPoints();line:SetPoint('TOPLEFT',margin,-y)
        line:SetHeight(0)
        local height=math.ceil(line:GetStringHeight())
        line:SetHeight(height)
        if (line:GetText() or '')~='' then y=y+height+2 end
    end
    local buttonH=math.max(22,math.floor(width*.07))
    local bottom=math.floor(width*.04)
    local buttons=active and h.tripButtons or h.idleButtons
    local gap=math.floor(width*.015)
    local buttonW=(width-2*margin-(#buttons-1)*gap)/#buttons
    for i,b in ipairs(buttons) do
        b:ClearAllPoints();b:SetPoint('BOTTOMLEFT',margin+(i-1)*(buttonW+gap),bottom)
        b:SetSize(buttonW,buttonH);b.caption:SetWidth(buttonW-6)
    end
    body:SetHeight(y+bottom+buttonH+4)
    local size=math.min(width*.35,body:GetHeight()-header-bottom-buttonH)
    h.scene:SetSize(size,size)
    h.scene:ClearAllPoints();h.scene:SetPoint('RIGHT',h.body,'TOPRIGHT',-width*.018,-(header+size*.5))
    local x=h:GetCenter()
    local right=x and x*h:GetEffectiveScale()>UIParent:GetWidth()*UIParent:GetEffectiveScale()/2
    local side=right and 'RIGHT' or 'LEFT'
    body:ClearAllPoints();body:SetPoint('TOP'..side,h,'BOTTOM'..side,0,-4)
    if h.SetClampRectInsets then
        local spread=W.DB.collapsed and 0 or width-h:GetWidth()
        local drop=W.DB.collapsed and 0 or body:GetHeight()+4+(active and h.gps:GetHeight()+3 or 0)
        h:SetClampRectInsets(right and -spread or 0,right and 0 or spread,0,-drop)
    end
end
local function hudTexture(parent,asset,layer)
    local region=parent:CreateTexture(nil,layer or 'ARTWORK')
    region:SetTexture(W.AtlasMedia..'HUD'..asset)
    return region
end
local function hudButton(parent,title,action,primary)
    local b=CreateFrame('Button',nil,parent)
    local face=hudTexture(b,primary and 'Planner' or 'Button','BACKGROUND')
    face:SetAllPoints()
    b.caption=label(b,12,cream);b.caption:SetPoint('CENTER');b.caption:SetJustifyH('CENTER')
    b.caption:SetJustifyV('MIDDLE');b.caption:SetWordWrap(false)
    function b:SetText(value)self.caption:SetText(value)end
    b:SetText(title)
    b:SetScript('OnEnter',function()face:SetVertexColor(1,1,.83)end)
    b:SetScript('OnLeave',function()face:SetVertexColor(1,1,1)end)
    b:SetScript('OnMouseDown',function()face:SetVertexColor(.8,.76,.68)end)
    b:SetScript('OnMouseUp',function()face:SetVertexColor(1,1,1)end)
    b:SetScript('OnClick',action)
    return b
end
function W.ApplyHUD()
    local h=W.HUD
    h:SetScale(W.DB.scale);h:SetAlpha(W.DB.opacity)
    h:ClearAllPoints();local p=W.DB.position
    if p then h:SetPoint(p.point,UIParent,p.relative,p.x,p.y) else h:SetPoint('RIGHT',UIParent,'RIGHT',-60,40) end
    h.body:SetShown(not W.DB.collapsed)
    arrangeCard(h)
    if not W.DB.collapsed then updateGPS(h) end
end
function W.Minimize()
    if W.Planner then W.Planner:Hide() end
    W.DB.collapsed=true;W.DB.hidden=false;W.ApplyHUD();W.HUD:Show()
end
local function buildHUD()
    local h=CreateFrame('Button','WritCompassHUD',UIParent);W.HUD=h
    h:SetSize(44,44);h:SetFrameStrata('MEDIUM');h:SetClampedToScreen(true);h:SetMovable(true)
    h:RegisterForClicks('LeftButtonUp','RightButtonUp');h:RegisterForDrag('LeftButton')
    local face=hudTexture(h,'Compass');face:SetPoint('BOTTOMRIGHT');face:SetSize(34,34)
    h:SetScript('OnEnter',function(self)
        face:SetVertexColor(1,.96,.80)
        tip(self,{'Writ Compass','Click for stop details. Right-click for the planner.',
            W.DB.locked and 'Position locked.' or 'Drag to move.'})
    end)
    h:SetScript('OnLeave',function()face:SetVertexColor(1,1,1);GameTooltip:Hide()end)
    h:SetScript('OnDragStart',function(self)if not W.DB.locked then self:StartMoving() end end)
    h:SetScript('OnDragStop',function(self)
        self:StopMovingOrSizing()
        local p,_,r,x,y=self:GetPoint();W.DB.position={point=p,relative=r,x=x,y=y}
        arrangeCard(self)
    end)
    h:SetScript('OnClick',function(_,mouse)
        GameTooltip:Hide()
        if mouse=='RightButton' then W.ShowPlanner(W.Current() and 'active' or nil);return end
        W.DB.collapsed=not W.DB.collapsed;W.ApplyHUD()
    end)
    local body=CreateFrame('Frame',nil,h);h.body=body
    h.header=hudTexture(body,'Header','BACKGROUND')
    h.header:SetPoint('TOPLEFT');h.header:SetPoint('TOPRIGHT')
    local vellum=hudTexture(body,'Body','BACKGROUND')
    vellum:SetPoint('TOPLEFT',h.header,'BOTTOMLEFT');vellum:SetPoint('BOTTOMRIGHT')
    h.badge=hudTexture(body,'Badge')
    h.stop=label(body,12,{1,.91,.69});h.stop:SetPoint('CENTER',h.badge,'CENTER');h.stop:SetJustifyV('MIDDLE')
    h.rule=body:CreateTexture(nil,'ARTWORK');h.rule:SetColorTexture(.79,.60,.29)
    h.rule:SetSize(1,15);h.rule:SetPoint('LEFT',h.badge,'RIGHT',8,0)
    h.destination=label(body,15,{1,.87,.56});h.destination:SetJustifyV('MIDDLE')
    h.scene=hudTexture(body,'Destinations','BORDER')
    h.recipient=label(body,12,darkInk);h.quest=label(body,14,darkInk)
    h.coords=label(body,10,darkInk);h.rewards=label(body,10,darkInk)
    h.map=hudButton(body,'Map',function()W.NavigateNext(true)end)
    h.pause=hudButton(body,'Pause',toggleGuidance)
    h.later=hudButton(body,'Later',function()W.Defer()end)
    h.planner=hudButton(body,'Planner',function()W.ShowPlanner('active')end,true)
    h.myWrits=hudButton(body,'My Writs',function()W.ShowPlanner('mine')end)
    h.browse=hudButton(body,'Browse Catalog',function()W.ShowPlanner('browse')end,true)
    h.tripButtons={h.map,h.pause,h.later,h.planner}
    h.idleButtons={h.myWrits,h.browse}
    body:EnableMouse(true)
    body:SetScript('OnEnter',function(self)local q=W.Current();if q then questTooltip(self,q)end end)
    body:SetScript('OnLeave',function()GameTooltip:Hide()end)
    local gps=CreateFrame('Frame',nil,body);h.gps=gps
    gps:SetPoint('TOP',body,'BOTTOM',0,-3);gps:SetSize(210,66)
    h.needle=hudTexture(gps,'Needle');h.needle:SetSize(49,49);h.needle:SetPoint('TOP')
    h.distance=label(gps,11,cream);h.distance:SetPoint('TOP',h.needle,'BOTTOM',0,-1)
    h.distance:SetWidth(210);h.distance:SetJustifyH('CENTER');h.distance:SetFont(font,13,'OUTLINE')
    local elapsed=0
    gps:SetScript('OnUpdate',function(_,dt)
        elapsed=elapsed+dt
        if elapsed>=.12 then elapsed=0;updateGPS(h) end
    end)
    W.ApplyHUD();h:SetShown(not W.DB.hidden)
end
local function folio(parent,asset,x,y,w,h)
    local t=parent:CreateTexture(nil,'BACKGROUND',nil,1)
    t:SetTexture(W.AtlasMedia..asset);t:SetPoint('TOPLEFT',x,-y);t:SetSize(w,h)
    return t
end

local function shoppingWindow(summary,compact,detailed)
    local f=W.TextWindow
    if not f then
        f=CreateFrame('Frame','WritCompassText',UIParent,'BackdropTemplate');W.TextWindow=f;f.atlasPaper=true
        f:SetSize(640,470);f:SetClampedToScreen(true);f:SetFrameStrata('FULLSCREEN_DIALOG');f:EnableMouse(true);paint(f)
        text(f,'Shopping List',20,17,447,33,24,gold)
        local card=plate(f,20,55,600,36)
        folio(card,'FolioBand',-6,-5,612,47)
        folio(f,'FolioLedger',13,93,613,310)
        f.summary=text(card,'',10,9,580,24,13,cream)
        f.close=button(f,'Back to Supplies',478,15,142,function()f:Hide()end)
        local scroll=CreateFrame('ScrollFrame',nil,f,'UIPanelScrollFrameTemplate');f.scroll=scroll
        scroll:SetPoint('TOPLEFT',22,-101);scroll:SetSize(566,292)
        local e=CreateFrame('EditBox',nil,scroll);f.edit=e
        e:SetMultiLine(true);e:SetAutoFocus(false);e:SetFont(font,13,'');e:SetWidth(560);e:SetTextColor(unpack(darkInk))
        e:SetScript('OnEscapePressed',function()f:Hide()end);scroll:SetScrollChild(e)
        local function wheelList(_,delta)
            local offset=scroll:GetVerticalScroll()-delta*39
            scroll:SetVerticalScroll(math.max(0,math.min(scroll:GetVerticalScrollRange(),offset)))
        end
        scroll:EnableMouseWheel(true);scroll:SetScript('OnMouseWheel',wheelList)
        e:EnableMouseWheel(true);e:SetScript('OnMouseWheel',wheelList)
        local measure=label(f,13,cream);measure:SetWidth(552);measure:Hide()
        function f:display(details)
            self.details=details
            local value=details and self.detailed or self.compact
            measure:SetText(value);e:SetHeight(math.max(scroll:GetHeight(),measure:GetStringHeight()+32))
            e:SetText(value);e:SetCursorPosition(0);e:ClearFocus();scroll:SetVerticalScroll(0)
            self.toggle:SetText(details and 'Simple List' or 'Item Details')
        end
        f.toggle=button(f,'Item Details',20,412,120,function()f:display(not f.details)end)
        text(f,'Use Ctrl+C after selecting the text.',158,419,264,25,11,muted)
        f.copy=button(f,'Select All',478,412,142,function()e:SetFocus();e:HighlightText()end)
        f:SetScript('OnHide',function()e:ClearFocus();if f.returnToPlanner then f.returnToPlanner=false;W.ShowPlanner()end end)
        table.insert(UISpecialFrames,'WritCompassText')
    end
    f.compact,f.detailed=compact,detailed;f.summary:SetText(summary)
    f:SetScale(W.Planner:GetScale());f:ClearAllPoints();f:SetPoint('CENTER',W.Planner,'CENTER')
    f.returnToPlanner=W.Planner:IsShown();W.Planner:Hide();f:Show();f:display(false)
end
local function supplyIDs(f)
    if f.tab=='Supplies' and f.activeSupplies and W.DB.route then
        return W.DB.route.ids,W.DB.route.continent
    end
    return W.SelectedIDs(),W.DB.continent
end
local function shoppingExport()
    local ids,continent=supplyIDs(W.Planner)
    local t=W.Totals(ids,W.State,W.Price,W.Count,W.DB.pouches)
    local compact,detailed={},{}
    local previous,hasProvisional,n=nil,false,0
    for _,r in ipairs(t.rows) do
        if r.short>0 then
            local section=r.writ and 'WRITS' or 'MATERIALS'
            if previous~=section then
                if previous then compact[#compact+1]='';detailed[#detailed+1]='' end
                compact[#compact+1]=section;detailed[#detailed+1]=section;previous=section
            end
            n=n+1
            local line=r.short..' x '..r.name..(r.provisional and ' *' or '')
            compact[#compact+1]=line;detailed[#detailed+1]=line
            detailed[#detailed+1]='    '..(r.price and W.Money(r.price)..' each' or 'Price unknown')..
                (r.bank>0 and '   /   Bank (last seen): '..r.bank or '')..'   /   [item '..r.id..']'
            hasProvisional=hasProvisional or r.provisional
        end
    end
    if hasProvisional then
        local note='\n* Estimated quantity. Confirm in your quest log.'
        compact[#compact+1]=note;detailed[#detailed+1]=note
    end
    local summary=continent..'   /   '..n..' missing item types   /   Est. '..amount(t.missing,t.missingUnpriced)
    shoppingWindow(summary,table.concat(compact,'\n'),table.concat(detailed,'\n'))
end

local function optionCaption(s)return (s:gsub('%a+',function(word)return word:sub(1,1):upper()..word:sub(2)end))end
local sortOptions={'Travel grade','Most reputation','Lowest supply cost'}
local gradeOptions={'All travel grades','Grade A','Grade B','Grade C','Grade D'}

local function choice(f,labelText,x,width,options,key,y)
    local control
    control=button(f,'',x,y or 212,width,function()
        local menu=f.menu
        if menu:IsShown() and menu.owner==control then menu:Hide();return end
        local values=type(options)=='function' and options() or options
        local count=math.min(#values,#menu.options)
        local limit=#values-count
        menu.owner=control;menu:ClearAllPoints();menu:SetPoint('TOPLEFT',control,'BOTTOMLEFT',0,-2)
        menu:SetSize(width,count*28+4)
        local function draw(offset)
            for i,b in ipairs(menu.options) do
                local option=values[offset+i]
                b:SetShown(option~=nil)
                if option then
                    local w=width-(limit>0 and 22 or 4)
                    b:SetWidth(w);b.caption:SetWidth(w-8)
                    b:SetText(key=='catalogZone' and option or optionCaption(option))
                    selectButton(b,f[key]==option)
                    b:SetScript('OnClick',function()f[key]=option;menu:Hide();f.offset=0;W.Focus=nil;W.RefreshUI()end)
                end
            end
        end
        local start=0
        for i,value in ipairs(values) do if value==f[key] then start=math.min(i-1,limit);break end end
        menu.scroll:SetScript('OnValueChanged',nil)
        menu.scroll:SetMinMaxValues(0,math.max(1,limit));menu.scroll:SetValue(start)
        menu.scroll:SetHeight(count*28);menu.scroll:SetShown(limit>0)
        menu.scroll:SetScript('OnValueChanged',function(_,v)draw(math.floor(v+.5))end)
        menu:SetScript('OnMouseWheel',function(_,delta)
            if limit>0 then menu.scroll:SetValue(math.max(0,math.min(limit,menu.scroll:GetValue()-delta)))end
        end)
        draw(start);menu:Show()
    end)
    control.prefix=labelText
    return control
end

local function zonesByContinent()
    local lists,seen={},{}
    for _,q in pairs(W.Catalog) do
        local c=q.continent
        lists[c]=lists[c] or {};seen[c]=seen[c] or {}
        if not seen[c][q.zone] then
            seen[c][q.zone]=true;table.insert(lists[c],q.zone)
        end
    end
    for _,zones in pairs(lists) do table.sort(zones);table.insert(zones,1,'All Zones') end
    return lists
end

local function updateScroll(f,count,visible,draw)
    local limit=math.max(0,count-visible)
    f.offset=math.max(0,math.min(limit,f.offset))
    f.paintRows=nil
    f.scroll:SetMinMaxValues(0,math.max(1,limit));f.scroll:SetValue(f.offset)
    f.scroll:SetShown(limit>0);f.limit=limit
    f.paintRows=function()
        draw(f.offset)
        f.range:SetText(count>visible and ((f.offset+1)..'-'..(f.offset+visible)..' of '..count) or '')
    end
    f.paintRows()
end

local function eligibleHubIDs(hub)
    local ids={}
    for _,id in ipairs(hub.ids) do if availableWrit(id) then ids[#ids+1]=id end end
    return ids
end
local function pendingHubs(f,apply)
    local count=0
    for id in pairs(f.pending) do
        local hub=W.Hubs[id]
        if hub.continent==W.DB.continent then
            local ids=eligibleHubIDs(hub)
            if #ids>0 then
                count=count+1
                if apply then for _,qid in ipairs(ids) do W.DB.selected[qid]=true end end
            end
            if apply or #ids==0 then f.pending[id]=nil end
        end
    end
    return count
end

local function suggestionRows(f)
    local rows={}
    for _,hub in pairs(W.Hubs) do
        if hub.continent==W.DB.continent and (f.grade==gradeOptions[1] or f.grade=='Grade '..hub.priority) then
            local ids=eligibleHubIDs(hub)
            if #ids>0 then
                local reward=W.Totals(ids,W.State,W.Price,W.Count,W.DB.pouches)
                if not f.budget or (reward.missingUnpriced==0 and reward.missing<=f.budget) then
                    local recipients={}
                    for _,id in ipairs(ids) do recipients[#recipients+1]=W.Catalog[id].npc end
                    rows[#rows+1]={id=hub.id,name=hub.title,zone=hub.zone,priority=hub.priority,order=hub.order,
                        access=hub.access,ids=ids,reward=reward,npc=table.concat(recipients,' ')}
                end
            end
        end
    end
    table.sort(rows,function(a,b)
        local left,right=a.reward,b.reward
        if f.sort=='Most reputation' then
            if left.rep~=right.rep then return left.rep>right.rep end
        elseif f.sort=='Lowest supply cost' then
            local unknownA,unknownB=left.missingUnpriced>0,right.missingUnpriced>0
            if unknownA~=unknownB then return not unknownA end
            if left.missing~=right.missing then return left.missing<right.missing end
        end
        if a.priority~=b.priority then return a.priority<b.priority end
        if #a.ids~=#b.ids then return #a.ids>#b.ids end
        return a.order<b.order
    end)
    return rows
end

local function navigationTab(parent,name,index)
    local tab=CreateFrame('Button',nil,parent)
    tab.index=index
    tab:SetSize(156,31);tab:SetPoint('TOPLEFT',155+(index-1)*172,-84)
    tab.caption=label(tab,17);tab.caption:SetText(name);tab.caption:SetJustifyH('CENTER')
    tab.caption:SetPoint('CENTER',14,0)
    tab.symbol=tab:CreateTexture(nil,'ARTWORK')
    tab.symbol:SetTexture(W.AtlasMedia..'Symbols');tab.symbol:SetSize(22,22)
    tab.symbol:SetTexCoord((index-1)/8,index/8,0,.5)
    tab.symbol:SetPoint('RIGHT',tab.caption,'LEFT',-7,0)
    tab.mark=tab:CreateTexture(nil,'BORDER')
    tab.mark:SetPoint('BOTTOMLEFT',14,0);tab.mark:SetPoint('BOTTOMRIGHT',-14,0)
    tab.mark:SetHeight(2);tab.mark:SetColorTexture(.29,.36,.16,.92)
    tab:SetScript('OnEnter',function(self)self.caption:SetTextColor(.49,.29,.08);self.mark:Show()end)
    tab:SetScript('OnMouseDown',function(self)self.symbol:SetAlpha(.65)end)
    tab:SetScript('OnMouseUp',function(self)self.symbol:SetAlpha(1)end)
    tab:SetScript('OnLeave',function(self)self.symbol:SetAlpha(1);selectButton(self,self.selected)end)
    tab:SetScript('OnClick',function()
        parent.activeSupplies=false;parent.activeRoute=false;setTab(parent,name)
    end)
    return tab
end

local function windowIcon(parent,name,x,action)
    local b=CreateFrame('Button',nil,parent)
    b:SetPoint('TOPLEFT',x,-11);b:SetSize(36,36)
    local icon=b:CreateTexture(nil,'ARTWORK');icon:SetAllPoints();icon:SetTexture(W.AtlasMedia..name)
    b:SetScript('OnEnter',function(self)icon:SetVertexColor(1,1,1);tip(self,{name})end)
    local function rest()icon:SetVertexColor(.91,.87,.80);GameTooltip:Hide()end
    b:SetScript('OnLeave',rest)
    b:SetScript('OnMouseDown',function()icon:SetVertexColor(.72,.66,.55)end)
    b:SetScript('OnMouseUp',function()icon:SetVertexColor(1,1,1)end)
    b:SetScript('OnClick',function()GameTooltip:Hide();action()end)
    icon:SetVertexColor(.91,.87,.80)
    return b
end

local function buildPlanner()
    local f=CreateFrame('Frame','WritCompassPlanner',UIParent,'BackdropTemplate');W.Planner=f;f.atlasPaper=true;f:SetSize(1216,780);f:SetPoint('CENTER');f:SetFrameStrata('DIALOG');f:SetClampedToScreen(true);f:EnableMouse(true);f:SetMovable(true)
    f:RegisterForDrag('LeftButton');f:SetScript('OnDragStart',function()f:StartMoving()end);f:SetScript('OnDragStop',function()f:StopMovingOrSizing()end)
    for i,name in ipairs({'FrameLeft','FrameRight'}) do
        local layer=f:CreateTexture(nil,'BACKGROUND');local seam=1216*2/3
        layer:SetTexture(W.AtlasMedia..name);layer:SetPoint('TOPLEFT',i==1 and 0 or seam,0)
        layer:SetSize(i==1 and seam or 1216-seam,780)
    end
    f.heading=text(f,'',28,136,798,34,27)
    f.atlas=W.BuildAtlas(f)
    f.minimize=windowIcon(f,'Minimize',1127,W.Minimize)
    f.close=windowIcon(f,'Close',1166,function()f:Hide()end)
    f.toolsSheet=folio(f,'FolioBand',12,169,827,82)
    f.ledgerSheet=folio(f,'FolioLedger',14,322,825,334)
    f.tab='Suggestions';f.offset=0;f.search='';f.filter='all';f.rows={};f.matches={}
    f.pending={};f.sort=sortOptions[1];f.grade=gradeOptions[1]
    f.menu=CreateFrame('Frame',nil,f,'BackdropTemplate');f.menu:SetFrameLevel(f:GetFrameLevel()+20);f.menu:EnableMouse(true);paint(f.menu);f.menu.options={}
    for i=1,#gradeOptions do f.menu.options[i]=button(f.menu,'',2,2+(i-1)*28,170,function()end) end
    f.menu:EnableMouseWheel(true)
    local menuScroll=CreateFrame('Slider',nil,f.menu,'BackdropTemplate')
    f.menu.scroll=menuScroll;menuScroll:SetPoint('TOPRIGHT',-2,-2);menuScroll:SetWidth(14)
    menuScroll:SetOrientation('VERTICAL');menuScroll:SetValueStep(1);menuScroll:SetObeyStepOnDrag(true);paint(menuScroll,panel)
    local grip=menuScroll:CreateTexture(nil,'ARTWORK');grip:SetSize(10,22);grip:SetColorTexture(unpack(gold));menuScroll:SetThumbTexture(grip)
    f.menu:Hide()
    f:SetScript('OnHide',function()
        f.menu:Hide()
        f.searchBox:ClearFocus()
        f.budgetBox:ClearFocus()
    end)
    f.sortButton=choice(f,'Sort',20,208,sortOptions,'sort');f.gradeButton=choice(f,'Filter',240,188,gradeOptions,'grade')
    local zones=zonesByContinent()
    f.catalogGrade='All Grades';f.catalogZone='All Zones'
    local catalogGrades={'All Grades','Grade A','Grade B','Grade C','Grade D'}
    local unrated={'All Grades','Unrated'}
    f.catalogGradeButton=choice(f,'Grade',425,108,function()
        return W.DB.continent=='Unresolved' and unrated or catalogGrades
    end,'catalogGrade',179)
    f.catalogZoneButton=choice(f,'Zone',539,176,function()return zones[W.DB.continent]end,'catalogZone',179)
    f.budgetLabel=text(f,'Max Spend (Gold)',452,219,135,18,11,muted);f.budgetBox=edit(f,584,212,96,'')
    f.budgetBox:SetScript('OnTextChanged',function(self)
        local value=self:GetText():match('^%s*(.-)%s*$')
        local n=tonumber(value)
        f.badBudget=value~='' and (not W.Number(n) or n<0 or n>10000000)
        f.budget=not f.badBudget and n and math.floor(n*10000+.5) or nil
        f.offset=0;W.RefreshUI()
    end)
    f.budgetBox:SetScript('OnEnterPressed',function(self)self:ClearFocus()end)
    f.tabs={}
    for i,name in ipairs({'Catalog','Suggestions','Route','Supplies','Favorites','Settings'}) do
        f.tabs[i]=navigationTab(f,name,i)
    end
    f.continent=button(f,'',20,179,200,function()
        local n=1;for i,c in ipairs(W.Continents)do if c==W.DB.continent then n=i end end;W.DB.continent=W.Continents[n%#W.Continents+1];W.Focus=nil;f.offset=0;W.RefreshUI()
    end)
    f.searchBox=edit(f,234,180,474,'');f.searchBox:SetScript('OnTextChanged',function(self)f.search=self:GetText():lower();f.offset=0;W.RefreshUI()end)
    f.searchLabel=text(f.searchBox:GetParent(),'Search by name, zone or recipient',8,4,445,20,13,muted)
    f.searchBox:SetScript('OnEditFocusGained',function()f.searchFocused=true;f.searchLabel:Hide()end)
    f.searchBox:SetScript('OnEditFocusLost',function()f.searchFocused=false;f.searchLabel:SetShown(f.search=='')end)
    f.clearSearch=button(f,'Clear Search',722,179,108,function()f.searchBox:SetText('');f.searchBox:ClearFocus()end)
    f.actions={}
    for i,entry in ipairs({{'All Writs','all'},{'My Writs','accepted'},{'Ready Now','ready'},{'Short Hops','short'}}) do
        local mode=entry[2]
        local b=button(f,entry[1],20+(i-1)*102,212,96,function()f.filter=mode;f.offset=0;W.Focus=nil;W.RefreshUI()end)
        b.filter=mode;f.actions[i]=b
    end
    f.add=button(f,'Add Matches',436,212,132,function()
        for _,q in ipairs(f.matches)do
            if availableWrit(q.id) then W.DB.selected[q.id]=true end
        end
        W.RefreshUI()
    end)
    f.clear=button(f,'Clear Picks',580,212,108,function()
        for _,id in ipairs(W.SelectedIDs())do W.DB.selected[id]=nil end
        W.RefreshUI()
    end)
    f.reverse=button(f,'Reverse Route',700,212,130,function()W.DB.reverse=not W.DB.reverse;W.RefreshUI()end)
    f.shortages=button(f,'',20,212,200,function()f.missingOnly=not f.missingOnly;f.offset=0;W.RefreshUI()end)
    f.routeMode=button(f,'Active Route',20,179,200,function()f.activeRoute=not f.activeRoute;f.offset=0;W.Focus=nil;W.RefreshUI()end)
    f.summaryPanel=CreateFrame('Frame',nil,f);f.summaryPanel:SetSize(804,69)
    folio(f.summaryPanel,'FolioBand',-10,-3,825,76)
    f.summary=text(f.summaryPanel,'',13,9,778,20,15)
    f.cost=text(f.summaryPanel,'',13,35,778,31,13,muted)
    f.columns=plate(f,24,331,786,24,{.24,.25,.16,.96})
    f.columnNames=text(f.columns,'Writ',93,5,354,19,13)
    f.columnRep=text(f.columns,'Reputation',451,5,125,19,13)
    f.columnCost=text(f.columns,'Missing Supplies (Est.)',567,5,204,19,13)
    for _,heading in ipairs({f.columnNames,f.columnRep,f.columnCost}) do heading:SetTextColor(1,.92,.73) end
    f.columnCost:SetJustifyH('RIGHT')
    f.content=CreateFrame('Frame',nil,f);f.content:SetPoint('TOPLEFT',24,-361);f.content:SetSize(806,290)
    f.scroll=CreateFrame('Slider',nil,f.content,'BackdropTemplate');f.scroll:SetSize(14,286);f.scroll:SetPoint('TOPRIGHT')
    f.scroll:SetOrientation('VERTICAL');f.scroll:SetValueStep(1);f.scroll:SetObeyStepOnDrag(true);paint(f.scroll,panel)
    local thumb=f.scroll:CreateTexture(nil,'ARTWORK');thumb:SetColorTexture(unpack(gold));thumb:SetSize(10,26);f.scroll:SetThumbTexture(thumb)
    f.scroll:SetFrameLevel(f.content:GetFrameLevel()+5)
    f.scroll:SetScript('OnValueChanged',function(_,v)
        if not f.paintRows then return end
        local offset=math.max(0,math.min(f.limit,math.floor(v+.5)))
        if f.offset~=offset then f.offset=offset;f.paintRows() end
    end)
    f.content:EnableMouseWheel(true)
    f.content:SetScript('OnMouseWheel',function(_,delta)
        if f.limit and f.limit>0 then f.scroll:SetValue(math.max(0,math.min(f.limit,f.offset-delta))) end
    end)
    for i=1,6 do
        local r=CreateFrame('Button',nil,f.content,'BackdropTemplate');r:SetPoint('TOPLEFT',0,-(i-1)*48);r:SetSize(786,46)
        r:SetBackdrop({bgFile='Interface\\Buttons\\WHITE8X8'})
        local lip=r:CreateTexture(nil,'BORDER');lip:SetPoint('TOPLEFT',6,0);lip:SetPoint('TOPRIGHT',-6,0)
        lip:SetHeight(1);lip:SetColorTexture(1,.94,.77,.65)
        local rule=r:CreateTexture(nil,'BORDER');rule:SetPoint('BOTTOMLEFT',6,0);rule:SetPoint('BOTTOMRIGHT',-6,0)
        rule:SetHeight(1);rule:SetColorTexture(.39,.26,.12,.36)
        r:SetHighlightTexture('Interface\\Buttons\\WHITE8X8','ADD');r:GetHighlightTexture():SetAlpha(.12)
        r.indicator=r:CreateTexture(nil,'ARTWORK');r.indicator:SetPoint('TOPLEFT',0,0);r.indicator:SetSize(4,46);r.indicator:SetColorTexture(unpack(forest))
        r.badge=plate(r,13,8,43,29,{.83,.75,.55})
        r.badge:SetBackdropBorderColor(.46,.32,.17,.35)
        r.badgeText=text(r.badge,'',0,0,43,29,16);r.badgeText:SetJustifyH('CENTER');r.badgeText:SetJustifyV('MIDDLE')
        r.box=CreateFrame('CheckButton',nil,r);r.box:SetSize(25,25)
        r.box:SetNormalTexture(W.AtlasMedia..'Unchecked');r.box:SetCheckedTexture(W.AtlasMedia..'Checked')
        r.box:SetScript('OnClick',function()
            if r.hub then f.pending[r.hub]=not f.pending[r.hub] or nil
            elseif r.quest and (W.DB.selected[r.quest.id] or availableWrit(r.quest.id)) then
                W.DB.selected[r.quest.id]=not W.DB.selected[r.quest.id] or nil
            end
            W.RefreshUI()
        end)
        r.view=CreateFrame('Button',nil,r);r.view:SetSize(27,27)
        r.view:SetNormalTexture(W.AtlasMedia..'Spyglass')
        r.view:SetHighlightTexture('Interface\\Buttons\\WHITE8X8','ADD');r.view:GetHighlightTexture():SetAlpha(.13)
        r.view:SetScript('OnClick',function()W.PreviewWrit(r.quest)end)
        r.view:SetScript('OnEnter',function(self)
            if r.quest then tip(self,{'View on Map',r.quest.zone..' / '..r.quest.npc,
                r.quest.x and string.format('Turn-In: %.1f, %.1f',r.quest.x,r.quest.y)
                or (r.quest.map and 'Only the zone is recorded.' or 'Look for a turn-in marker in your quest log.')})end
        end)
        r.view:SetScript('OnLeave',function()GameTooltip:Hide()end)
        r.stamp=r:CreateTexture(nil,'ARTWORK');r.stamp:SetPoint('TOPLEFT',40,-4);r.stamp:SetSize(41,37)
        r.icon=r:CreateTexture(nil,'ARTWORK');r.icon:SetPoint('TOPLEFT',17,-6);r.icon:SetSize(34,34)
        r.main=text(r,'',93,4,410,22,16);r.main:SetWordWrap(false)
        r.sub=text(r,'',93,27,415,17,13,muted);r.sub:SetWordWrap(false)
        r.rep=text(r,'',454,11,125,29,14,good)
        r.right=text(r,'',540,8,234,32,13,gold);r.right:SetJustifyH('RIGHT');r.right:SetJustifyV('MIDDLE')
        r:SetScript('OnLeave',function()GameTooltip:Hide()end);f.rows[i]=r
    end
    f.empty=text(f.content,'',20,60,770,100,14,muted)
    f.detail=text(f,'',26,661,800,39,13,muted)
    f.range=text(f,'',26,718,212,21,13,muted)
    f.context=text(f,'',244,718,582,39,12,muted)
    f.apply=button(f,'Apply',852,702,328,function()
        if pendingHubs(f,true)>0 then f.activeRoute=false;setTab(f,'Route') end
    end,true)
    f.export=button(f,'Shopping List',852,702,328,shoppingExport,true)
    f.nextStatus=plate(f,20,209,453,30,{.93,.86,.69})
    f.nextStatusText=text(f.nextStatus,'',9,6,435,20,13)
    f.nextStatusText:SetWordWrap(false)
    f.pause=button(f,'Pause',487,212,115,toggleGuidance)
    f.replan=button(f,'Replan Remaining Stops',614,212,216,function()W.RefreshRoute()end)
    f.nextSupplies=button(f,'View Route Supplies',852,658,328,function()W.ShowPlanner('supplies')end)
    f.nextMap=button(f,'Open Next Stop on Map',852,702,328,function()W.NavigateNext(true)end,true)
    f.start=button(f,'Start Route',852,702,328,function()if W.Start() then f.activeRoute=true;setTab(f,'Route');f:Hide() end end,true)
    for _,primary in ipairs({f.apply,f.start,f.export,f.nextMap}) do
        primary:SetHeight(43);primary.caption:SetFont(font,18,'');primary.caption:SetHeight(26);selectButton(primary,true)
    end
    f.nextSupplies:SetHeight(34)
    table.insert(UISpecialFrames,'WritCompassPlanner');f:Hide()
end
local function settingsPanel(f)
    if f.settings then return f.settings end
    local p=CreateFrame('Frame',nil,f.content);p:SetAllPoints();f.settings=p
    folio(p,'FolioBand',-9,-12,825,117)
    folio(p,'FolioBand',-9,107,825,143)
    local entries={{'Stop Card Width',280,440,'width'},{'UI Scale',.6,1.5,'scale'},{'Opacity',.35,1,'opacity'},{'Rep Bonus %',0,100,'repBonus'}}
    p.inputs={}
    for i,v in ipairs(entries) do
        local x=(i-1)*200;text(p,v[1],x,0,180,20,12,gold);local e=edit(p,x+6,25,176,tostring(W.DB[v[4]]));p.inputs[v[4]]=e
        e:SetScript('OnEnterPressed',function(self)local n=tonumber(self:GetText());if W.Number(n) then W.DB[v[4]]=math.max(v[2],math.min(v[3],n));W.ApplyHUD();W.RefreshUI()end;self:ClearFocus()end)
    end
    p.lock=button(p,'',0,68,180,function()W.DB.locked=not W.DB.locked;W.RefreshUI();W.ApplyHUD()end)
    p.price=button(p,'',200,68,280,function()W.DB.priceSource=W.DB.priceSource=='dbmarket' and 'dbminbuyout' or 'dbmarket';W.PriceCache={};W.RefreshUI()end)
    button(p,'Reset HUD Position',500,68,190,function()W.DB.position=nil;W.ApplyHUD()end)
    text(p,'Pouch Estimates in Gold',0,114,800,24,12,gold)
    for i,tier in ipairs({'Journeyman','Expert','Artisan'}) do
        local x=(i-1)*267;text(p,tier,x,146,250,18,11,muted);local e=edit(p,x+6,171,244,tostring(W.DB.pouches[tier]/10000));p.inputs[tier]=e
        e:SetScript('OnEnterPressed',function(self)local n=tonumber(self:GetText());if W.Number(n) and n>=0 and n<=100000 then W.DB.pouches[tier]=math.floor(n*10000+.5);W.RefreshUI()end;self:ClearFocus()end)
    end
    text(p,'Pouch values are low-confidence estimates. Press Enter to save a value. Bank counts reflect your last visit.',0,214,800,35,10,muted)
    return p
end
local function favoritesPanel(f)
    if f.fav then return f.fav end
    local p=CreateFrame('Frame',nil,f.content);p:SetAllPoints();f.fav=p
    folio(p,'FolioBand',-9,-13,825,53)
    folio(p,'FolioLedger',-9,39,825,202)
    p.name=edit(p,6,0,310,'');button(p,'Save Selected Route',330,0,190,function()W.SaveFavorite(p.name:GetText())end)
    p.rows={}
    for i=1,4 do
        local y=44+(i-1)*48;local r={};p.rows[i]=r
        r.name=text(p,'',0,y,490,18,12,cream);r.info=text(p,'',0,y+20,490,17,10,muted)
        r.load=button(p,'Load',540,y,118,function()W.LoadFavorite(r.key);f.activeRoute=false;setTab(f,'Route')end)
        r.delete=button(p,'Delete',674,y,118,function()if r.key then W.DB.favorites[r.key]=nil;W.RefreshUI()end end)
    end
    return p
end
local function priceDialog(row)
    local f=W.PriceDialog
    if not f then
        f=CreateFrame('Frame','WritCompassQuote',UIParent,'BackdropTemplate');W.PriceDialog=f;f.atlasPaper=true;f:SetSize(410,190);f:SetPoint('CENTER');f:SetFrameStrata('FULLSCREEN_DIALOG');f:EnableMouse(true);paint(f)
        folio(f,'FolioBand',9,54,392,81)
        f.title=text(f,'',18,16,374,38,13,gold);text(f,'Unit price in GOLD. Blank restores TSM pricing.',18,64,374,28,11,muted);f.input=edit(f,24,100,362,'')
        local function save()if W.SetPrice(f.itemID,f.input:GetText())then f:Hide()else W.Tell('Enter a non-negative gold amount.')end end
        f.input:SetScript('OnEnterPressed',save);button(f,'Save',204,145,86,save);button(f,'Cancel',300,145,86,function()f:Hide()end);table.insert(UISpecialFrames,'WritCompassQuote')
    end
    f.itemID=row.id;f.title:SetText(row.name);local override=W.DB.prices[row.id];f.input:SetText(override and tostring(override.value/10000) or '');f:Show();f.input:SetFocus()
end
local function nextSupply(q)
    if not W.State.active[q.id] then return 'Accept this writ to confirm the requirements.' end
    local provisional=false
    for _,item in ipairs(q.items) do
        local need,confirmed=W.Quantity(q,item,W.State)
        if confirmed then
            local deficit=need-W.Count(item.id)
            if deficit>0 then return 'Need '..deficit..' more: '..item.name end
        else
            provisional=true
        end
    end
    return provisional and 'Check the quantities in your quest log.' or 'Ready to turn in'
end
local function catalogMatch(q,filter)
    if filter=='accepted' then return W.State.active[q.id] end
    if filter=='ready' then return W.Ready(q,W.State,W.Count) end
    if filter=='short' then return q.hubID and (q.priority=='A' or q.priority=='B') and availableWrit(q.id) end
    return true
end
function W.RefreshUI()
    W.MapPlans=nil
    if not W.HUD then return end
    local h=W.HUD;local q=W.Current();local route=W.DB.route
    h.badge:SetShown(q~=nil);h.stop:SetShown(q~=nil);h.rule:SetShown(q~=nil)
    local hub=q and q.hubID
    h.scene:SetShown(hub~=nil)
    if hub then
        local col=(hub-1)%8;local row=math.floor((hub-1)/8)
        h.scene:SetTexCoord(col/8,(col+1)/8,row/8,(row+1)/8)
    end
    h.myWrits:SetShown(not q);h.browse:SetShown(not q)
    for _,b in ipairs({h.map,h.pause,h.later,h.planner}) do b:SetShown(q~=nil) end
    if q then
        local remaining=#route.ids
        local visit=math.max(1,(route.total or remaining)-remaining+1)
        h.stop:SetText('#'..visit);h.destination:SetText(q.zone)
        h.recipient:SetText(q.npc)
        local packed=true
        for _,item in ipairs(q.items) do
            if not item.writ and W.Count(item.id)<(W.Quantity(q,item,W.State) or 1) then packed=false;break end
        end
        h.quest:SetTextColor(unpack(packed and forest or {.53,.16,.094}))
        h.quest:SetText(q.name)
        h.coords:SetText(q.zone..' · '..(q.x and q.y and string.format('%.1f, %.1f',q.x,q.y) or 'Coordinates unavailable'))
        local rep=0
        for _,id in ipairs(route.ids) do rep=rep+(W.Catalog[id].rep or 0) end
        h.rewards:SetText('Stops Remaining: '..remaining..'  |  Route Rep Remaining: '..adjustedRep({rep=rep}))
        enable(h.map,not route.paused and q.map~=nil and q.x~=nil)
        enable(h.later,remaining>1)
        h.pause:SetText(route.paused and 'Resume' or 'Pause')
    else
        h.destination:SetText(route and 'Route Complete' or 'No Active Route')
        h.recipient:SetText('');h.stop:SetText('')
        h.quest:SetText('');h.coords:SetText('');h.rewards:SetText('')
    end
    arrangeCard(h)
    if not W.DB.collapsed then updateGPS(h) end
    local f=W.Planner;if not f or not f:IsShown() then return end
    local catalog=f.tab=='Catalog'
    local supplies=f.tab=='Supplies'
    local routeView=f.tab=='Route'
    local activeRoute=routeView and f.activeRoute and route~=nil
    local activeSupplies=supplies and f.activeSupplies and route~=nil
    local suggestions=f.tab=='Suggestions'
    local searchable=catalog or supplies or routeView or f.tab=='Suggestions'
    local ids,continent=supplyIDs(f)
    if activeRoute then ids,continent=route.ids,route.continent end
    local t=W.Totals(ids,W.State,W.Price,W.Count,W.DB.pouches);local plan=W.Plan()
    local titles={Suggestions='Suggested Routes',Catalog='Writ Catalog',Route=activeRoute and 'Active Itinerary' or 'Planned Itinerary',Supplies='Route Supplies',Favorites='Saved Routes',Settings='Planner Settings'}
    f.heading:SetText(titles[f.tab])
    f.routeMode:SetShown(routeView and route~=nil);f.routeMode:SetText(activeRoute and 'View Planned Route' or 'View Active Route')
    f.routeMode:ClearAllPoints();f.routeMode:SetPoint('TOPLEFT',20,activeRoute and -179 or -212)
    if f.filterContinent~=W.DB.continent then
        f.catalogZone='All Zones';f.catalogGrade='All Grades';f.filterContinent=W.DB.continent
        f.menu:Hide()
    end
    local grouped=catalog and f.filter=='all'
    f.catalogGradeButton:SetShown(catalog);f.catalogZoneButton:SetShown(catalog)
    f.catalogGradeButton:SetText(f.catalogGrade);f.catalogZoneButton:SetText(f.catalogZone)
    local searchWidth=catalog and 185 or 474
    f.searchBox:GetParent():SetWidth(searchWidth);f.searchBox:SetWidth(searchWidth-16);f.searchLabel:SetWidth(searchWidth-14)
    f.toolsSheet:SetShown(searchable);f.ledgerSheet:SetShown(searchable)
    f.summaryPanel:ClearAllPoints();f.summaryPanel:SetPoint('TOPLEFT',24,searchable and -251 or -174)
    f.content:ClearAllPoints();f.content:SetPoint('TOPLEFT',24,searchable and -361 or -273)
    f.scroll:SetHeight(f.tab=='Favorites' and 232 or 286)
    f.columns:SetShown(searchable)
    f.columnNames:ClearAllPoints();f.columnNames:SetPoint('TOPLEFT',grouped and 240 or 93,-5)
    f.columnRep:ClearAllPoints();f.columnRep:SetPoint('TOPLEFT',grouped and 12 or 451,-5)
    f.columnRep:SetText(grouped and 'Zone' or 'Reputation')
    f.columnNames:SetText(suggestions and 'Destination' or supplies and 'Item' or routeView and 'Delivery' or 'Writ')
    f.columnRep:SetShown(suggestions or grouped)
    f.columnCost:SetText(suggestions and 'Missing Supplies (Est.)' or supplies and 'Shortage / Unit Price' or grouped and 'Reward / Grade' or 'Reward / Location')
    local preview=plan.ids
    local previewIDs=ids
    if activeRoute or activeSupplies then preview=route.ids
    elseif suggestions then
        local combined,seen=W.Copy(ids),{}
        for _,id in ipairs(ids) do seen[id]=true end
        for hubID in pairs(f.pending) do
            local hub=W.Hubs[hubID]
            if hub and hub.continent==continent then
                for _,id in ipairs(eligibleHubIDs(hub)) do
                    if not seen[id] then seen[id]=true;combined[#combined+1]=id end
                end
            end
        end
        if #combined>#ids then
            table.sort(combined);previewIDs=combined
            preview=W.Optimize(combined,continent,W.Origin(),W.DB.reverse).ids
        end
    end
    W.DrawAtlas(f.atlas,continent,preview,activeRoute or activeSupplies,route and route.paused)
    f.continent:SetText(continent);f.continent:SetShown(searchable and not activeSupplies and not activeRoute)
    f.searchBox:GetParent():SetShown(searchable)
    f.searchLabel:SetShown(searchable and f.search=='' and not f.searchFocused)
    f.searchLabel:SetText(supplies and 'Search supplies' or catalog and 'Search Writs or Recipients' or 'Search by name, zone or recipient')
    f.clearSearch:SetShown(searchable and f.search~='')
    for _,b in ipairs(f.tabs)do selectButton(b,b.caption:GetText()==f.tab)end
    for _,b in ipairs(f.actions)do b:SetShown(catalog);selectButton(b,b.filter==f.filter)end
    f.sortButton:SetShown(suggestions);f.gradeButton:SetShown(suggestions)
    f.budgetLabel:SetShown(suggestions);f.budgetBox:GetParent():SetShown(suggestions)
    f.apply:SetShown(suggestions)
    if suggestions then
        f.sortButton:SetText('Sort: '..optionCaption(f.sort));f.gradeButton:SetText(optionCaption(f.grade))
        local pending=pendingHubs(f,false);f.apply:SetText('Apply ('..pending..')');enable(f.apply,pending>0)
    end
    f.add:SetShown(catalog);f.clear:SetShown(catalog or (routeView and not activeRoute));enable(f.clear,#ids>0)
    f.reverse:SetShown(routeView and not activeRoute);selectButton(f.reverse,W.DB.reverse)
    f.shortages:SetShown(supplies);f.shortages:SetText(f.missingOnly and 'Show All Supplies' or 'Show Missing Only')
    f.export:SetShown(supplies);enable(f.export,t.short>0)
    f.replan:SetShown(activeRoute and q~=nil)
    f.pause:SetShown(activeRoute and q~=nil)
    f.pause:SetText(h.pause.caption:GetText())
    f.nextStatus:SetShown(activeRoute and q~=nil)
    if activeRoute and q then
        local ready=W.Ready(q,W.State,W.Count)
        f.nextStatusText:SetText(nextSupply(q))
        f.nextStatus:SetBackdropColor(unpack(ready and {.80,.84,.63} or paperFill))
    end
    f.nextMap:SetShown(activeRoute and q~=nil)
    f.nextSupplies:SetShown(activeRoute and q~=nil)
    enable(f.nextMap,activeRoute and q~=nil and not route.paused and q.map~=nil and q.x~=nil)
    f.start:SetShown(catalog or (routeView and not activeRoute));enable(f.start,#plan.ids>0)
    f.start:SetText('Start Route'..(#plan.ids>0 and ' ('..#plan.ids..')' or ''))
    f.summary:SetText(#ids..' Selected   /   '..#plan.stops..' Route Hubs   /   '..adjustedRep(t)..' Estimated Rep')
    f.cost:SetText('Missing from Bags: '..amount(t.missing,t.missingUnpriced)..'   /   Buy All: '..amount(t.full,t.unpriced)..'   /   Pouches: ~'..W.Money(t.gold))
    if suggestions then
        local stagedTotals=previewIDs==ids and t or W.Totals(previewIDs,W.State,W.Price,W.Count,W.DB.pouches)
        f.summary:SetText(#preview..' Deliveries in Preview   /   '..adjustedRep(stagedTotals)..' Estimated Rep')
        f.cost:SetText('Missing from Bags: '..amount(stagedTotals.missing,stagedTotals.missingUnpriced)..'   /   Pouch Estimate: ~'..W.Money(stagedTotals.gold))
    elseif activeRoute or activeSupplies then
        f.summary:SetText(#ids..' Remaining   /   '..continent..(route.paused and '   /   Paused' or ''))
        f.cost:SetText('Missing from Bags: '..amount(t.missing,t.missingUnpriced)..'   /   '..adjustedRep(t)..' Estimated Rep Remaining')
    end
    f.context:SetText(t.provisional>0 and 'Some quantities are estimated until confirmed in your quest log.' or '')
    f.detail:SetText('')
    if catalog or routeView then f.detail:SetText('Select a delivery to see its travel notes.') end
    if (catalog or routeView) and W.Focus and W.Catalog[W.Focus] then local fq=W.Catalog[W.Focus];f.detail:SetText(fq.npc..' / '..fq.zone..': '..fq.access)end
    if f.settings then f.settings:Hide()end;if f.fav then f.fav:Hide()end
    for _,r in ipairs(f.rows)do r:Hide()end;f.empty:Hide()
    local rows,visitNumbers={},{}
    if f.tab=='Settings' then
        local p=settingsPanel(f);p:Show();p.lock:SetText(W.DB.locked and 'HUD Locked: Yes' or 'HUD Locked: No');p.price:SetText('Cost Source: '..W.DB.priceSource)
        f.summary:SetText('HUD and Travel Estimates')
        f.cost:SetText('Press Enter after editing a value to save it.')
        f.context:SetText('Click a Supplies row to enter a manual unit quote.')
    elseif f.tab=='Favorites' then
        local p=favoritesPanel(f);p:Show();local names={};for n in pairs(W.DB.favorites)do names[#names+1]=n end;table.sort(names)
        updateScroll(f,#names,4,function(offset)
            for i,r in ipairs(p.rows)do local name=names[offset+i];r.key=name;r.name:SetText(name or '');local fav=name and W.DB.favorites[name];r.info:SetText(fav and (fav.continent..' / '..#fav.ids..' writs / shopping list recalculated on load')or '');r.load:SetShown(name~=nil);r.delete:SetShown(name~=nil)end
        end)
        f.summary:SetText(#names..(#names==1 and ' Saved Route' or ' Saved Routes'))
        f.cost:SetText('Name the current selection to save it for a later trip.')
        f.context:SetText('Saving under an existing name replaces that favorite.')
    else
        if supplies then
            for _,item in ipairs(t.rows) do
                if not f.missingOnly or item.short>0 then rows[#rows+1]=item end
            end
            f.detail:SetText('Select an item to edit its unit price. Bank counts are from your last visit.')
        elseif suggestions then
            rows=f.badBudget and {} or suggestionRows(f)
            f.detail:SetText('Check destinations to preview the trip. Apply adds them to the planned route.')
        else
            local candidates=routeView and (activeRoute and route.ids or plan.ids) or nil
            if candidates then for visit,id in ipairs(candidates)do rows[#rows+1]=W.Catalog[id];visitNumbers[id]=visit end
            else for _,item in pairs(W.Catalog)do if item.continent==W.DB.continent and catalogMatch(item,f.filter)
                    and (f.catalogZone=='All Zones' or item.zone==f.catalogZone)
                    and (f.catalogGrade=='All Grades' or 'Grade '..item.priority==f.catalogGrade or (f.catalogGrade=='Unrated' and item.priority=='?')) then rows[#rows+1]=item end end
                table.sort(rows,function(a,b)if a.zone~=b.zone then return a.zone<b.zone end;if a.name==b.name then return a.id<b.id end;return a.name<b.name end)
            end
        end
        local filtered={};for _,row in ipairs(rows)do local hay=(row.name..' '..(row.zone or '')..' '..(row.npc or '')):lower();if f.search=='' or hay:find(f.search,1,true)then filtered[#filtered+1]=row end end;rows=filtered
        if catalog then
            f.matches=rows
            local addable=0
            for _,item in ipairs(rows) do
                if not W.DB.selected[item.id] and availableWrit(item.id) then addable=addable+1 end
            end
            enable(f.add,addable>0);f.add:SetText('Add Matches ('..addable..')')
            if t.provisional==0 then f.context:SetText(#rows..' matching writs') end
        end
        updateScroll(f,#rows,#f.rows,function(offset)
            for i,r in ipairs(f.rows)do local row=rows[offset+i]
                r:SetShown(row~=nil)
                if row then
                    r.box:ClearAllPoints();r.box:SetPoint('LEFT',grouped and 151 or 10,0)
                    r.view:SetShown(catalog);r.view:ClearAllPoints();r.view:SetPoint('LEFT',grouped and 189 or 49,0)
                    enable(r.view,catalog and (row.map or W.State.active[row.id]))
                    local textX=grouped and 240 or 93
                    r.main:ClearAllPoints();r.main:SetPoint('TOPLEFT',textX,-4)
                    r.sub:ClearAllPoints();r.sub:SetPoint('TOPLEFT',textX,-27)
                    r.sub:SetWidth(grouped and 306 or 415)
                    r.rep:ClearAllPoints();r.rep:SetPoint('TOPLEFT',grouped and 12 or 454,grouped and -5 or -9)
                    r.rep:SetSize(grouped and 135 or 125,grouped and 38 or 29)
                    if grouped then r.rep:SetText((i==1 or rows[offset+i-1].zone~=row.zone) and row.zone or '') end
                    r.stamp:SetShown(suggestions);r.rep:SetShown(suggestions or grouped)
                    r.badge:SetShown(activeRoute);r.icon:SetShown(supplies)
                    r.main:SetWidth(suggestions and 343 or grouped and 309 or 410)
                    r.right:SetWidth(suggestions and 170 or 234)
                    r.right:ClearAllPoints();r.right:SetPoint('TOPRIGHT',-12,-10)
                    r.main:SetText(routeView and not activeRoute and (visitNumbers[row.id]..'. '..row.name) or row.name);r.box:SetShown(suggestions or catalog or (routeView and not activeRoute));enable(r.box,true);r.hub=suggestions and row.id or nil
                    local isNext=activeRoute and visitNumbers[row.id]==1
                    if activeRoute then
                        r.badgeText:SetText(visitNumbers[row.id])
                        r.badge:SetBackdropColor(unpack(isNext and forest or {.83,.75,.55,.27}))
                        r.badgeText:SetTextColor(unpack(isNext and cream or darkInk))
                    end
                    local selected=(suggestions and f.pending[row.id]) or ((catalog or routeView) and W.Focus==row.id)
                    rowStyle(r,offset+i,selected,isNext)
                    if suggestions then
                        r.quest=nil;r.box:SetChecked(f.pending[row.id]==true)
                        local reward=row.reward
                        r.sub:SetText(row.zone..' / '..#row.ids..' writs / grade '..row.priority)
                        r.rep:SetText('+'..adjustedRep(reward))
                        r.right:SetText(amount(reward.missing,reward.missingUnpriced))
                        local n=row.name:lower()
                        local stamp
                        if n:find('chapel') or n:find('abbey') then stamp='Chapel'
                        elseif n:find('keep') or n:find('hold') or n:find('fort') or n:find('karazhan') then stamp='Fort'
                        elseif n:find('camp') or n:find('point') or n:find('post') or row.priority=='C' then stamp='Camp'
                        else stamp='Village' end
                        r.stamp:SetTexture(W.AtlasMedia..stamp)
                        r:SetScript('OnClick',function()f.detail:SetText(row.zone..' / '..row.access)end)
                        r:SetScript('OnEnter',function(self)tip(self,{row.name,row.access,'Missing supplies: '..amount(reward.missing,reward.missingUnpriced),
                            reward.provisional>0 and 'Some required quantities are provisional.' or 'Quantities confirmed.'})end)
                    elseif f.tab=='Supplies' then
                        local icon=C_Item and C_Item.GetItemIconByID and C_Item.GetItemIconByID(row.id)
                        r.icon:SetTexture(icon or 'Interface\\Icons\\INV_Misc_QuestionMark')
                        r.quest=nil;r.sub:SetText('Need '..row.need..' / bags '..row.have..' / bank '..row.bank..(row.provisional and ' / provisional qty' or ''));r.right:SetText((row.short>0 and ('Missing '..row.short) or 'In bags')..'  /  '..(row.price and W.Money(row.price)..' each' or 'Unpriced'))
                        r:SetScript('OnClick',function()priceDialog(row)end);r:SetScript('OnEnter',function(self)tip(self,{row.name,row.provider or 'No price','Missing from Bags: '..row.short,'Click to enter or clear a manual quote.'})end)
                    else
                        r.quest=row;r.box:SetChecked(W.DB.selected[row.id]==true)
                        enable(r.box,W.DB.selected[row.id] or availableWrit(row.id))
                        local status=W.State.active[row.id] and (W.Ready(row,W.State,W.Count)and 'READY' or 'ACCEPTED') or (W.State.completed[row.id]and 'TURNED IN' or (W.DB.selected[row.id] and 'PLANNED' or 'NOT ACCEPTED'))
                        if activeRoute then
                            r.sub:SetText(row.npc..'  /  '..row.zone)
                            r.right:SetText((isNext and 'Next Stop  /  ' or '')..(row.rep or '?')..' rep'..(row.x and '' or '  /  Area only'))
                        elseif grouped then
                            local grade=row.priority and row.priority~='?' and ('Grade '..row.priority) or 'Unrated'
                            r.sub:SetText(status..' / '..row.npc)
                            r.right:SetText((row.rep or '?')..' rep  /  '..grade)
                        else
                            r.sub:SetText(status..' / '..row.zone..' / Grade '..(row.priority or '?'))
                            r.right:SetText((row.rep or '?')..' rep'..(row.x and '' or '  /  Area only'))
                        end
                        r:SetScript('OnClick',function()showDetail(row)end);r:SetScript('OnEnter',function(self)questTooltip(self,row)end)
                    end
                end
            end
        end)
        if #rows==0 then
            local message
            if suggestions and f.badBudget then message='Enter a maximum in gold from 0 to 10000000, or clear the field.'
            elseif suggestions then message='No matching routes. Try another grade, clear the search or budget, or change continent.'
            elseif f.search~='' then message='No matches. Clear Search or try a shorter name.'
            elseif catalog and (f.catalogZone~='All Zones' or f.catalogGrade~='All Grades') then message='No writs match these filters. Choose All Zones or All Grades to broaden the list.'
            elseif catalog and f.filter=='accepted' then message='No accepted writs on this continent. Choose All Writs to plan ahead, or change continent.'
            elseif catalog and f.filter=='ready' then message='No confirmed turn-ins here. My Writs shows accepted deliveries even when supplies are missing.'
            elseif supplies and #ids>0 and f.missingOnly then message=t.provisional>0 and 'All estimated quantities are in your bags. Confirm provisional amounts in your quest log.' or 'All required supplies are in your bags.'
            elseif supplies then message=activeSupplies and 'Your active route is complete.' or 'Add writs in Catalog to see the supplies for your picks.'
            elseif routeView and W.DB.continent=='Unresolved' then message='These writs have no confirmed route. Choose a mapped continent to plan deliveries.'
            elseif routeView then message='Your route is empty. Open Catalog and add writs, or choose a cluster in Suggestions.'
            else message='No matches on this continent. Try another continent or choose All Writs.' end
            f.empty:SetText(message);f.empty:Show()
        end
    end
    if f.tab=='Settings' then updateScroll(f,0,0,function()end) end
end
function W.ShowPlanner(view)
    if W.TextWindow and W.TextWindow:IsShown() then
        W.TextWindow.returnToPlanner=false;W.TextWindow:Hide()
    end
    if not W.Planner then buildPlanner()end
    local f=W.Planner
    f:Show()
    if view=='mine' or view=='browse' then
        f.filter=view=='mine' and 'accepted' or 'all'
        if view=='mine' then
            local continents={}
            for id in pairs(W.State.active) do local q=W.Catalog[id];if q then continents[q.continent]=true end end
            if not continents[W.DB.continent] then
                for _,c in ipairs(W.Continents)do if continents[c] then W.DB.continent=c;break end end
            end
        end
        setTab(f,'Catalog')
    elseif view=='active' then
        f.activeRoute=true;setTab(f,'Route')
    elseif view=='supplies' then
        f.activeSupplies=true;f.missingOnly=true;setTab(f,'Supplies')
    else W.RefreshUI() end
    -- Fit smaller displays without introducing a second independently sized layout.
    W.Planner:SetScale(math.min(.85,(UIParent:GetWidth()-30)/1216,(UIParent:GetHeight()-30)/780))
end
function W.BuildUI()buildHUD();buildPlanner()end
