-- ArcTouch 0.1. Fixed action slots. No network messages or frame polling.
local bus=CreateFrame("Frame")
local keys,handles,plates,tools={},{},{},{}
local prefs,editing,pending,selected,bank,menu,editor,gear,activeDrag
local layout,refresh,command
local gold={1,.73,.28}
local teal={.22,.81,.78}
local slate={.20,.36,.46}
local function clamp(v,a,b) return math.max(a,math.min(b,v)) end
local function notice(s)
    if UIErrorsFrame then UIErrorsFrame:AddMessage(s,1,.81,.38) else print(s) end
end
local function rect(frame,x,y,w,h)
    frame:ClearAllPoints()
    frame:SetWidth(w)
    frame:SetHeight(h)
    frame:SetPoint("CENTER",UIParent,"BOTTOMLEFT",x,y)
end
local function fill(parent,color,layer)
    local t=parent:CreateTexture(nil,layer or "BACKGROUND")
    t:SetAllPoints(parent)
    t:SetTexture(color[1],color[2],color[3],.95)
    return t
end
local function label(parent)
    local t=parent:CreateFontString(nil,"OVERLAY","GameFontNormal")
    t:SetPoint("CENTER",parent,"CENTER",0,0)
    t:SetTextColor(1,1,1)
    return t
end
local function button(name,parent,text,color,template,click)
    local b=CreateFrame("Button","ArcTouch"..name,parent,template)
    b:RegisterForClicks("LeftButtonUp")
    b.trim=fill(b,color)
    b.face=b:CreateTexture(nil,"ARTWORK")
    b.face:SetPoint("TOPLEFT",b,"TOPLEFT",2,-2)
    b.face:SetPoint("BOTTOMRIGHT",b,"BOTTOMRIGHT",-2,2)
    b.face:SetTexture(.035,.08,.13,.96)
    b.caption=label(b)
    b.caption:SetText(text)
    b:SetHighlightTexture("Interface\\Buttons\\ButtonHilight-Square","ADD")
    if click then b:SetScript("OnClick",click) end
    return b
end
local function sizeButton(b,x,y,w,h,font)
    rect(b,x,y,w,h)
    b.caption:SetFont(STANDARD_TEXT_FONT,math.max(7,math.floor(font)),"OUTLINE")
end
local function plate(unit)
    local f=CreateFrame("Frame","ArcTouch"..unit,UIParent)
    fill(f,{.03,.06,.1})
    f.hp=fill(f,unit=="player" and {.08,.47,.36} or {.52,.23,.21},"ARTWORK")
    f.mp=fill(f,{.15,.55,.96},"ARTWORK")
    for _,t in ipairs({f.hp,f.mp}) do t:ClearAllPoints() end
    f.hp:SetPoint("TOPLEFT",f,"TOPLEFT",2,-2)
    f.mp:SetPoint("BOTTOMLEFT",f,"BOTTOMLEFT",2,2)
    f.title=label(f)
    plates[unit]=f
end
local function meter(unit)
    local f=plates[unit]
    if not f then return end
    if prefs.hidden or not UnitExists(unit) then f:Hide() return end
    f:Show()
    local hp=clamp((UnitHealth(unit) or 0)/math.max(1,UnitHealthMax(unit) or 0),0,1)
    local power=UnitPower or UnitMana
    local maximum=UnitPowerMax or UnitManaMax
    local mp=clamp((power(unit) or 0)/math.max(1,maximum(unit) or 0),0,1)
    local w,h=f:GetWidth()-4,f:GetHeight()
    f.hp:SetWidth(math.max(.1,w*hp))
    f.hp:SetHeight(math.max(1,h*.78-4))
    f.mp:SetWidth(math.max(.1,w*mp))
    f.mp:SetHeight(math.max(1,h*.17))
    local kind=UnitPowerType(unit)
    if kind==1 then f.mp:SetTexture(.96,.27,.18,1)
    elseif kind==3 then f.mp:SetTexture(1,.79,.16,1)
    else f.mp:SetTexture(.18,.62,.98,1) end
    local name=UnitName(unit) or unit
    if #name>16 then name=name:sub(1,13):gsub("[\194-\244][\128-\191]*$","").."..." end
    f.title:SetText(name.."  "..math.floor(hp*100+.5).."%")
end
local function slot(i)
    local b=keys[i]
    local icon=GetActionTexture(i)
    if icon then
        b.face:SetTexture(icon)
        local ok,mana=IsUsableAction(i)
        if ok then b.face:SetVertexColor(1,1,1)
        elseif mana then b.face:SetVertexColor(.35,.48,1)
        else b.face:SetVertexColor(.45,.45,.45) end
        local s,d,e=GetActionCooldown(i)
        CooldownFrame_SetTimer(b.timer,s or 0,d or 0,e or 0)
        b.caption:SetText("")
    else
        b.face:SetVertexColor(1,1,1)
        b.face:SetTexture(.035,.08,.13,.96)
        CooldownFrame_SetTimer(b.timer,0,0,0)
        b.caption:SetText(tostring(i))
    end
end
refresh=function()
    if prefs.hidden then return end
    for i=1,12 do slot(i) end
    meter("player")
    meter("target")
end
local looting=false
local function interact()
    if looting then
        for i=1,GetNumLootItems() do
            local _,name,_,_,locked=GetLootSlotInfo(i)
            if name and not locked then LootSlot(i) return end
        end
        notice("No unlocked loot. Check the loot window.")
    elseif ArcTouchUseTarget then
        local ok,accepted=pcall(ArcTouchUseTarget)
        if not ok or not accepted then notice("Select a friendly NPC, corpse or usable object.") end
    elseif not InteractUnit or not UnitExists("target") or not pcall(InteractUnit,"target") then
        notice("Tap the character or object in the world to interact.")
    end
end
local function jump()
    if ArcTouchJump then
        local ok,accepted=pcall(ArcTouchJump)
        if not ok or not accepted then notice("Jump unavailable right now.") end
        return
    end
    if JumpOrAscendStart and AscendStop then
        if pcall(JumpOrAscendStart) then pcall(AscendStop) return end
    end
    notice("Jump unavailable in this Lua runtime. Use the Space binding.")
end
-- All positions use the same bottom-right origin, in button widths.
local arc={{1.18,1.23,1.48},{2.62,.76},{2.62,1.91},{1.95,3.06},{.8,3.06},{3.78,.76}}
for i=7,12 do arc[i]={.74+(i-7)*1.06,4.23,.94} end
arc[13]={3.78,3.06}
arc[14]={4.94,1.91}
arc[15]={3.78,1.91}
arc[16]={4.94,.76}
arc[17]={4.94,3.06}
local names={"NEXT","ALLY","JUMP","USE","MORE"}
local function idText(i) return i<=12 and tostring(i) or names[i-12] end
local function locked() return InCombatLockdown and InCombatLockdown() end
local function safeCall(fn,...)
    if not fn or not pcall(fn,...) then notice("Open this panel from the standard menu.") end
end
local function createKeys()
    bank=CreateFrame("Frame","ArcTouchBank",UIParent)
    bank:SetAllPoints(UIParent)
    bank:Hide()
    for i=1,17 do
        local parent=(i>=7 and i<=12) and bank or UIParent
        local b
        if i<=14 then
            b=button("Key"..i,parent,idText(i),i==1 and gold or teal,"SecureActionButtonTemplate")
            if i<=12 then
                b:SetAttribute("type","action")
                b:SetAttribute("action",i)
                b.face:SetTexCoord(.075,.925,.075,.925)
                b.timer=CreateFrame("Cooldown","ArcTouchTimer"..i,b,"CooldownFrameTemplate")
                b.timer:SetAllPoints(b.face)
            else
                b:SetAttribute("type","macro")
                b:SetAttribute("macrotext",i==13 and "/targetenemy" or "/targetfriend")
            end
        elseif i==17 then
            b=button("Key17",parent,"MORE",gold,"SecureHandlerClickTemplate")
            local supported=SecureHandlerSetFrameRef and pcall(SecureHandlerSetFrameRef,b,"bank",bank)
            if supported then
                b:SetAttribute("_onclick",[[local f=self:GetFrameRef("bank")
                    if f:IsShown() then f:Hide() else f:Show() end]])
            else
                b:SetScript("OnClick",function()
                    if locked() then notice("Expand before combat on this client.") return end
                    if bank:IsShown() then bank:Hide() else bank:Show() end
                end)
            end
        else
            b=button("Key"..i,parent,idText(i),slate,nil,i==15 and jump or interact)
        end
        keys[i]=b
    end
    bank:SetScript("OnShow",function() keys[17].caption:SetText("LESS") end)
    bank:SetScript("OnHide",function() keys[17].caption:SetText("MORE") end)
end
local current,poses,margin,toolbar
local function valid(i,x,y,size)
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if x-size/2<margin or x+size/2>w-margin or y-size/2<margin or y+size/2>h-margin-toolbar then return false end
    for j,b in ipairs(poses) do
        if i~=j and math.max(math.abs(x-b.x),math.abs(y-b.y))<(size+b.s)/2+1 then return false end
    end
    return true
end
local function save(i,x,y,ratio)
    if locked() then pending=true return end
    local size=poses[i].base*ratio
    if valid(i,x,y,size) then
        current[i]={x=x/UIParent:GetWidth(),y=y/UIParent:GetHeight(),r=ratio}
    else notice("Leave space between controls and screen edges.") end
    layout()
end
local function makeHandle(i)
    local b=button("Drag"..i,UIParent,idText(i),gold,nil,function() selected=i layout() end)
    b:SetFrameStrata("DIALOG")
    b:SetMovable(true)
    b:SetClampedToScreen(true)
    b:RegisterForDrag("LeftButton")
    b:SetScript("OnDragStart",function(self)
        if not editing or locked() then return end
        selected=i
        activeDrag=self
        self:StartMoving()
    end)
    b:SetScript("OnDragStop",function(self)
        if activeDrag~=self then return end
        self:StopMovingOrSizing()
        activeDrag=nil
        local x,y=self:GetCenter()
        if x and y then save(i,x,y,poses[i].r) else layout() end
    end)
    handles[i]=b
end
local function resize(delta)
    local p=poses[selected]
    save(selected,p.x,p.y,clamp(p.r+delta,.65,1.5))
end
local function createMenus()
    gear=button("Menu",UIParent,"MENU",teal,nil,function()
        if editing then command("done") elseif menu:IsShown() then menu:Hide() else menu:Show() end
    end)
    menu=CreateFrame("Frame","ArcTouchPanel",UIParent)
    editor=CreateFrame("Frame","ArcTouchEditor",UIParent)
    menu:SetFrameStrata("DIALOG")
    editor:SetFrameStrata("FULLSCREEN_DIALOG")
    menu:Hide()
    editor:Hide()
    local function tool(parent,name,fn)
        local b=button(name,parent,name,slate,nil,function() menu:Hide() fn() end)
        tools[#tools+1]=b
    end
    tool(menu,"Bags",function() safeCall(ToggleAllBags) end)
    tool(menu,"Quests",function() safeCall(ToggleQuestLog) end)
    tool(menu,"Spells",function() safeCall(ToggleSpellBook,"spell") end)
    tool(menu,"Hero",function() safeCall(ToggleCharacter,"PaperDollFrame") end)
    tool(menu,"Edit",function() command("edit") end)
    tool(editor,"Smaller",function() resize(-.1) end)
    tool(editor,"Larger",function() resize(.1) end)
    tool(editor,"Inset",function() command("inset") end)
    tool(editor,"Reset",function() command("reset") end)
    tool(editor,"Done",function() command("done") end)
    for i=1,17 do makeHandle(i) end
end
local restoreBank=false
layout=function()
    if locked() then pending=true return end
    pending=false
    local w,h=UIParent:GetWidth(),UIParent:GetHeight()
    if w<1 or h<1 then return end
    local short=math.min(w,h)
    margin=math.max(5,short*prefs.inset)
    local row=math.min(45,short*.075,w*.105)
    toolbar=row*2.45
    local floorY=math.min(112,h*.15)
    local u=math.min(96,short*.1*prefs.scale,(w*(w>=h and .49 or .91)-margin)/6.62,
                     (h-floorY-margin*2-toolbar)/4.92)
    u=math.max(1,u)
    local aspect=w/h
    local profile=aspect>=1.5 and "wide" or aspect>=1 and "square" or "tall"
    prefs.layouts[profile]=prefs.layouts[profile] or {}
    current=prefs.layouts[profile]
    poses={}
    for i,p in ipairs(arc) do
        local base=u*(p[3] or 1)
        poses[i]={x=w-margin-p[1]*u,y=floorY+margin+p[2]*u,s=base,base=base,r=1}
    end
    -- Restore only placements that still fit after a resize.
    for i,p in ipairs(poses) do
        local v=current[i]
        if v and valid(i,v.x*w,v.y*h,v.r*p.base) then
            p.x,p.y,p.r,p.s=v.x*w,v.y*h,v.r,v.r*p.base
        end
    end
    for i,p in ipairs(poses) do
        local b,handle=keys[i],handles[i]
        sizeButton(b,p.x,p.y,p.s,p.s,p.s*(i>12 and .22 or .28))
        if prefs.hidden then b:Hide() else b:Show() end
        if editing then
            sizeButton(handle,p.x,p.y,p.s,p.s,p.s*.22)
            if i==selected then handle.trim:SetTexture(1,.74,.19,1)
            else handle.trim:SetTexture(.18,.74,.76,1) end
            handle:Show()
        else handle:Hide() end
    end
    local y=h-margin-row/2
    sizeButton(gear,w/2,y,row*1.65,row,row*.3)
    gear.caption:SetText(editing and "DONE" or "MENU")
    for unit,f in pairs(plates) do
        local width=math.min(row*5,(w-row*1.9-2*margin)/2)
        rect(f,w/2+(unit=="player" and -1 or 1)*(row*.94+width/2),y,width,row)
        f.title:SetFont(STANDARD_TEXT_FONT,math.max(7,math.floor(math.min(row*.32,width/13))),"OUTLINE")
        f.title:SetWidth(width-5)
    end
    local step=math.min((w-2*margin)/5,row*2.2)
    for i,b in ipairs(tools) do
        sizeButton(b,w/2+((i-1)%5-2)*step,y-row*1.2,step-3,row,math.min(row*.32,step*.19))
    end
    if editing then editor:Show() bank:Show() else editor:Hide() end
    if prefs.hidden then
        gear:Hide() menu:Hide() plates.player:Hide() plates.target:Hide()
    else gear:Show() end
    refresh()
end
command=function(cmd)
    if not prefs then return end
    if cmd=="edit" then
        if locked() then notice("Edit after combat.") return end
        if not editing then restoreBank=bank:IsShown() end
        editing=true
        prefs.hidden=false
        selected=1
        menu:Hide()
    elseif cmd=="more" then
        if locked() or editing then notice("Leave combat and edit mode first.") return end
        if bank:IsShown() then bank:Hide() else bank:Show() end
    elseif cmd=="done" or cmd=="hide" then
        if editing and not locked() and not restoreBank then bank:Hide() end
        editing=false
        prefs.hidden=cmd=="hide"
    elseif cmd=="show" then prefs.hidden=false
    elseif cmd=="reset" then
        prefs.scale,prefs.inset,prefs.hidden=1,.04,false
        prefs.layouts={}
    elseif cmd=="inset" then prefs.inset=prefs.inset==.04 and .09 or .04
    elseif tonumber(cmd) then prefs.scale=clamp(tonumber(cmd),.75,1.4)
    else print("/arc edit | done | more | show | hide | inset | reset | 0.75-1.4") return end
    layout()
end
SLASH_ARCTOUCH1="/arc"
SlashCmdList["ARCTOUCH"]=command
bus:SetScript("OnEvent",function(_,ev,unit)
    if ev=="PLAYER_LOGIN" and not prefs then
        ArcTouchPrefs=ArcTouchPrefs or {}
        prefs=ArcTouchPrefs
        prefs.scale=clamp(tonumber(prefs.scale) or 1,.75,1.4)
        prefs.inset=prefs.inset==.09 and .09 or .04
        prefs.layouts=prefs.layouts or {}
        createKeys()
        plate("player")
        plate("target")
        createMenus()
        layout()
    elseif not prefs then return
    elseif ev=="PLAYER_REGEN_DISABLED" and editing then
        if activeDrag then activeDrag:StopMovingOrSizing() activeDrag=nil end
        for _,b in ipairs(handles) do b:Hide() end
        editor:Hide()
        gear.caption:SetText("MENU")
        editing=false
        pending=true
    elseif ev=="PLAYER_REGEN_ENABLED" then
        if pending then layout() end
    elseif ev=="DISPLAY_SIZE_CHANGED" or ev=="UI_SCALE_CHANGED" or ev=="PLAYER_ENTERING_WORLD" then layout()
    elseif ev=="LOOT_OPENED" or ev=="LOOT_CLOSED" then
        looting=ev=="LOOT_OPENED"
        keys[16].caption:SetText(looting and "LOOT" or "USE")
    elseif ev=="PLAYER_TARGET_CHANGED" then meter("target")
    elseif ev:sub(1,5)=="UNIT_" then
        if unit=="player" or unit=="target" then meter(unit) end
    elseif not prefs.hidden then
        if ev=="ACTIONBAR_SLOT_CHANGED" and type(unit)=="number" and unit>0 then
            if unit<=12 then slot(unit) end
        else for i=1,12 do slot(i) end end
    end
end)
for _,ev in ipairs({"PLAYER_LOGIN","PLAYER_ENTERING_WORLD","PLAYER_REGEN_ENABLED","PLAYER_REGEN_DISABLED",
    "DISPLAY_SIZE_CHANGED","UI_SCALE_CHANGED","ACTIONBAR_SLOT_CHANGED","ACTIONBAR_UPDATE_COOLDOWN",
    "ACTIONBAR_UPDATE_USABLE","PLAYER_TARGET_CHANGED","LOOT_OPENED","LOOT_CLOSED","UNIT_HEALTH",
    "UNIT_MAXHEALTH","UNIT_MANA","UNIT_MAXMANA","UNIT_ENERGY","UNIT_RAGE","UNIT_RUNIC_POWER",
    "UNIT_DISPLAYPOWER","UNIT_NAME_UPDATE"}) do bus:RegisterEvent(ev) end
