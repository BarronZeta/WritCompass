Timers={};Frames={};UISpecialFrames={};SlashCmdList={};STANDARD_TEXT_FONT='font'
function print()end
function time() return 12345 end
function date() return 'Nov 18 14:00' end
function UnitName()return 'Test' end
function GetRealmName()return 'TestRealm' end
function UnitLevel()return 40 end
function UnitFactionGroup()return 'Alliance' end
function UnitClass()return 'Warrior','WARRIOR',1 end
function UnitRace()return 'Human','Human',1 end
function issecretvalue()return false end
MapNow=nil;MapParents={[2548]=1415,[2524]=1414}
C_Map={GetBestMapForUnit=function()return MapNow end,GetMapInfo=function(id)if MapParents[id] then return {parentMapID=MapParents[id]} end end}
C_Timer={After=function(_,fn) table.insert(Timers,fn) end}
C_SkillInfo={GetNumSkillLines=function()return 1 end,GetSkillLineInfo=function()return {name='Blacksmithing',rank=200,skillID=164} end}
Inventory={};Bind={};Requests={}
C_Item={GetItemCount=function(id,bank) return (Inventory[id] or 0)+(bank and 5 or 0) end,RequestLoadItemDataByID=function(id) Requests[id]=(Requests[id] or 0)+1 end,
 GetItemInfo=function(id) if id==999999 then return nil end;return 'Item '..id,'item:'..id,1,1,1,'','',20,'',1,0,7,0,Bind[id] or 0 end}
Log={};Done={};Objectives={}
C_QuestLog={GetNumQuestLogEntries=function()return #Log end,GetInfo=function(i)return Log[i] end,GetQuestObjectives=function(id)return Objectives[id] end,IsQuestFlaggedCompleted=function(id)return Done[id] end}
local methods={}
function methods:SetSize(w,h) self.w=w;self.h=h;if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,w,h) end end
function methods:SetWidth(w)self.w=w;if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,w,self.h or 0) end end
function methods:SetHeight(h)self.h=h;if self.scripts.OnSizeChanged then self.scripts.OnSizeChanged(self,self.w or 0,h) end end
function methods:GetHeight()return self.h or 20 end
function methods:GetWidth()return self.w or 100 end
function methods:SetPoint(point,a,b,c,d)
 local rel,rp,x,y
 if type(a)=='number' then rel=self.parent;rp=point;x=a;y=b or 0
 elseif type(a)=='table' then rel=a;rp=type(b)=='string' and b or point;x=c or 0;y=d or 0
 else rel=self.parent;rp=point;x=0;y=0 end
 self.anchors=self.anchors or {};self.anchors[point]={point=point,relative=rel,relativePoint=rp,x=x,y=y}
end
function methods:ClearAllPoints()self.anchors={} end
function methods:SetAllPoints(relative)
 self:ClearAllPoints();self:SetPoint('TOPLEFT',relative or self.parent,'TOPLEFT',0,0);self:SetPoint('BOTTOMRIGHT',relative or self.parent,'BOTTOMRIGHT',0,0)
end
function methods:SetFont(font,size,flags)
 -- SimpleEditBoxAPI requires flags; SimpleFontStringAPI permits nil.
 -- Keep this distinction: the old permissive stub hid native construction failure.
 if self.kind=='EditBox' then assert(type(flags)=='string','EditBox:SetFont requires explicit flags') end
 self.font=font;self.fontSize=size;self.fontFlags=flags
 return true
end
function methods:GetFont()return self.font or STANDARD_TEXT_FONT,self.fontSize or 12,self.fontFlags or '' end
function methods:SetFontObject(font)self.fontSize=font and font.size or 12 end
function methods:SetTextColor(r,g,b,a)self.textColor={r,g,b,a or 1} end
function methods:SetJustifyH(value)self.justifyH=value end
function methods:SetJustifyV(value)self.justifyV=value end
function methods:SetWordWrap(value)self.wordWrap=value end
function methods:GetStringWidth()
 if MeasureTextWidth then return MeasureTextWidth(self.value or '',self.fontSize or 12,self.font or '') end
 local width=0;for line in ((self.value or '')..'\n'):gmatch('(.-)\n') do width=math.max(width,#line*(self.fontSize or 12)*0.55) end
 return self.w and math.min(self.w,width) or width
end
function methods:GetStringHeight()
 if MeasureText then return MeasureText(self.value or '',self.w or 0,self.fontSize or 12,self.wordWrap~=false,self.font or '') end
 local height=0;local size=self.fontSize or 12
 for line in ((self.value or '')..'\n'):gmatch('(.-)\n') do
  local chars=self.w and math.max(1,math.floor(self.w/(size*0.55))) or math.max(1,#line)
  height=height+math.max(1,(self.wordWrap==false and 1 or math.ceil(#line/chars)))*math.ceil(size*1.25)
 end
 return height
end
function methods:SetScript(k,v)self.scripts[k]=v end
function methods:HookScript(k,v)
 local previous=self.scripts[k]
 self.scripts[k]=function(...) if previous then previous(...) end;v(...) end
end
function methods:SetText(t)self.value=tostring(t);if self.fontString then self.fontString.value=self.value end;if self.scripts.OnTextChanged then self.scripts.OnTextChanged(self) end end
function methods:GetText()return self.value or '' end
function methods:SetNormalTexture(t)self.normalAsset=t end
function methods:SetCheckedTexture(t)self.checkedAsset=t end
function methods:SetChecked(v)self.checked=v end
function methods:GetChecked()return self.checked end
function methods:Show()local before=self.visible;self.visible=true;if before==false and self.scripts.OnShow then self.scripts.OnShow(self) end end
function methods:Hide()local before=self.visible;self.visible=false;if before and self.scripts.OnHide then self.scripts.OnHide(self) end end
function methods:IsShown()return self.visible end
function methods:GetParent()return self.parent end
function methods:SetEnabled(value)self.enabled=not not value end
function methods:IsEnabled()return self.enabled~=false end
function methods:RegisterEvent(e)self.events[e]=true end
function methods:SetScrollChild(c)self.child=c end
function methods:GetVerticalScroll()return self.scroll or 0 end
function methods:GetVerticalScrollRange()return math.max(0,self.child:GetHeight()-self:GetHeight()) end
function methods:SetVerticalScroll(n)self.scroll=n end
function methods:SetMinMaxValues(lo,hi)self.minimum=lo;self.maximum=hi end
function methods:SetValue(v)
 assert(type(v)=='number')
 if self.kind=='Slider' then
  v=math.max(self.minimum or 0,math.min(self.maximum or 1,v))
  if self.progressValue==v then return end
  self.progressValue=v
  if self.scripts.OnValueChanged then self.scripts.OnValueChanged(self,v)end
 else assert(v>=0 and v<=1);self.progressValue=v end
end
function methods:GetValue()return self.progressValue end
function methods:SetOrientation(v)self.orientation=v end
function methods:SetValueStep(v)self.step=v end
function methods:SetObeyStepOnDrag(v)self.stepOnDrag=v end
function methods:SetThumbTexture(v)self.thumb=v end
function methods:EnableMouseWheel(v)self.wheel=v end
function methods:SetCursorPosition(v)self.cursor=v end
function methods:SetFocus()self.focused=true end
function methods:ClearFocus()self.focused=false end
function methods:HighlightText()self.highlighted=self:GetText() end
function methods:SetTexture(v)self.textureValue=v end
function methods:SetRotation(value)self.rotation=value end
function methods:SetTexCoord(...)self.uv={...};for _,n in ipairs(self.uv) do assert(n>=0 and n<=1) end end
function methods:SetColorTexture(r,g,b,a)self.fill={r,g,b,a or 1};self.textureValue=nil end
function methods:SetVertexColor(r,g,b,a)self.vertex={r,g,b,a or 1} end
function methods:SetAlpha(a)self.alpha=a end
function methods:SetScale(s)self.scale=s end
function methods:GetScale()return self.scale or 1 end
function methods:GetEffectiveScale()return self:GetScale()*(self.parent and self.parent:GetEffectiveScale() or 1) end
function methods:GetCenter()return self.cx or 0,self.cy or 0 end
function methods:GetFrameLevel()return self.frameLevel or (self.parent and self.parent:GetFrameLevel()+1 or 0) end
function methods:SetFrameLevel(value)self.frameLevel=value end
function methods:RegisterForClicks(...)self.clicks={...} end
function methods:SetHighlightTexture(path)self.highlightTexture=self:CreateTexture(nil,'HIGHLIGHT');self.highlightTexture:SetTexture(path) end
function methods:SetPushedTexture(path)self.pushedTexture=self:CreateTexture(nil,'ARTWORK');self.pushedTexture:SetTexture(path) end
function methods:SetTextInsets(...)self.textInsets={...} end
function methods:GetFontString()return self.fontString end
function methods:GetNormalTexture()return self.normalTexture end
function methods:GetPushedTexture()return self.pushedTexture end
function methods:GetHighlightTexture()return self.highlightTexture end
function methods:GetDisabledTexture()return self.disabledTexture end
function methods:SetStatusBarTexture(t)
 self.barTexture=t
 if not self.barTextureRegion then self.barTextureRegion=self:CreateTexture(nil,'ARTWORK');self.barTextureRegion.pantryStatusFill=true end
 self.barTextureRegion:SetTexture(t)
end
function methods:GetStatusBarTexture()return self.barTextureRegion end
function methods:SetFrameStrata(value)self.strata=value end
function methods:SetStatusBarColor(r,g,b)self.color={r,g,b} end
function methods:CreateLine(name,layer)
 local line=CreateFrame('Line',name,self);line.layer=layer;return line
end
function methods:SetStartPoint(anchor,owner,x,y)assert(self.kind=='Line' and self.parent==owner);self.start={x,y}end
function methods:SetEndPoint(anchor,owner,x,y)assert(self.kind=='Line' and self.parent==owner);self.finish={x,y}end
function methods:SetThickness(n)self.thickness=n end
function methods:CreateFontString(name,layer,template)local f=CreateFrame('Font',name,self,template);f.layer=layer;return f end
function methods:CreateTexture(name,layer,template,sublevel)local f=CreateFrame('Texture',name,self,template);f.layer=layer;f.sublevel=sublevel or 0;return f end
local noop=function()end
for _,name in ipairs({'SetBackdrop','SetBackdropColor','SetClampedToScreen','SetMovable','RegisterForDrag','StartMoving','StopMovingOrSizing','SetMultiLine','SetAutoFocus','SetMaxLetters','SetShadowColor','SetShadowOffset','SetPushedTextOffset'}) do methods[name]=noop end
function methods:EnableMouse(value)self.mouse=value end
function CreateFrame(kind,name,parent,template)
 local f=setmetatable({visible=true,scripts={},events={},kind=kind,name=name,template=template,parent=parent,anchors={}},{__index=methods});table.insert(Frames,f);f.order=#Frames
 if kind=='Button' and template=='UIPanelButtonTemplate' then
  f.fontString=f:CreateFontString(nil,'OVERLAY');f.fontString:SetPoint('CENTER');f.fontString:SetFont(STANDARD_TEXT_FONT,12)
  f.normalTexture=f:CreateTexture(nil,'ARTWORK');f.pushedTexture=f:CreateTexture(nil,'ARTWORK');f.highlightTexture=f:CreateTexture(nil,'HIGHLIGHT');f.disabledTexture=f:CreateTexture(nil,'ARTWORK')
 end
 return f
end
UIParent=CreateFrame('Frame');UIParent:SetSize(1600,1000);ChatFontNormal={size=12};GameTooltip={SetOwner=noop,AddLine=noop,Show=noop,Hide=noop,SetHyperlink=function(self,link)self.link=link end}
Minimap=CreateFrame('Frame',nil,UIParent);Minimap:SetSize(160,160);Minimap:SetPoint('TOPRIGHT',UIParent,'TOPRIGHT',-20,-20);Minimap.cx=1500;Minimap.cy=900
function GetCursorPosition()return CursorX or 0,CursorY or 0 end
