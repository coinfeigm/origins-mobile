-- Run from outputs with Lua 5.1+ or Fengari. Mock UI, no device or game required.
local frames,bus={},nil
local combat,target,health=false,false,75
local function noop() end
local methods={}
for name in ("SetAllPoints SetVertexColor SetTexCoord SetFont SetTextColor SetHighlightTexture SetFrameStrata SetMovable SetClampedToScreen RegisterForDrag RegisterForClicks ClearAllPoints RegisterEvent"):gmatch("%S+") do methods[name]=noop end
function methods:SetPoint(_,_,_,x,y) self.x=x self.y=y end
function methods:SetWidth(n) self.w=n end
function methods:SetHeight(n) self.h=n end
function methods:GetWidth() return self.w end
function methods:GetHeight() return self.h end
function methods:GetCenter() return self.x,self.y end
function methods:SetScript(k,v) self.scripts[k]=v end
function methods:SetAttribute(k,v) self.attrs[k]=v end
function methods:GetFrameRef(k) return self.refs[k] end
function methods:SetTexture(v) self.texture=v end
function methods:SetText(v) self.text=v end
function methods:StartMoving() self.moving=true end
function methods:StopMovingOrSizing() self.moving=false end
function methods:IsShown() return self.visible end
function methods:Hide()
 if self.visible then self.visible=false if self.scripts.OnHide then self.scripts.OnHide(self) end end
end
function methods:Show()
 if not self.visible then self.visible=true if self.scripts.OnShow then self.scripts.OnShow(self) end end
end
function methods:CreateFontString() return CreateFrame("Font") end
function methods:CreateTexture() return CreateFrame("Texture") end
function CreateFrame(kind,name,parent,template)
 local b=setmetatable({visible=true,attrs={},refs={},scripts={},parent=parent,template=template},{__index=methods})
 if name then assert(not frames[name],name) frames[name]=b end
 if not name and kind=="Frame" then bus=b end
 return b
end
UIParent=CreateFrame("Root")
UIParent.w,UIParent.h=1280,720
SlashCmdList={}
function InCombatLockdown() return combat end
function SecureHandlerSetFrameRef(b,k,v) b.refs[k]=v end
function UnitExists(u) return u=="player" or target end
function UnitName(u) return u end
function UnitHealth() return health end
function UnitHealthMax() return 100 end
function UnitPower() return 40 end
function UnitPowerMax() return 80 end
function UnitPowerType() return 0 end
local reads=0
function GetActionTexture(i) reads=reads+1 if i~=3 then return "spell"..i end end
function IsUsableAction(i) return i==1,i==2 end
function GetActionCooldown(i) return i,2,1 end
function CooldownFrame_SetTimer(b,s,d,e) b.start=s b.duration=d end
local function fire(ev,unit) bus.scripts.OnEvent(bus,ev,unit) end
local function frame(id) return assert(frames["ArcTouch"..id],id) end
local function key(i) return frame("Key"..i) end
local function click(id)
 local b=frame(id)
 if b.scripts.OnClick then b.scripts.OnClick(b)
 elseif b.attrs._onclick then
  local loadchunk=loadstring or load
  assert(loadchunk("return function(self) "..b.attrs._onclick.." end"))()(b)
 else error(id) end
end
local function login()
 frames={}
 dofile("ArcTouch/ArcTouch.lua")
 fire("PLAYER_LOGIN")
 assert(not bus.scripts.OnUpdate)
end
ArcTouchPrefs={scale=1,inset=.04}
login()
local cmd=SlashCmdList.ARCTOUCH
for i=1,12 do
 assert(key(i).attrs.action==i and key(i).attrs.type=="action")
 if i~=3 then assert(key(i).timer.start==i and key(i).face.texture=="spell"..i) end
end
assert(key(3).caption.text=="3")
assert(key(13).attrs.macrotext=="/targetenemy" and key(14).attrs.macrotext=="/targetfriend")
assert(not frame("Bank").visible and key(7).parent==frame("Bank"))
combat=true click("Key17") assert(frame("Bank").visible and key(17).caption.text=="LESS")
click("Key17") assert(not frame("Bank").visible) combat=false
cmd("more") assert(frame("Bank").visible) cmd("more") assert(not frame("Bank").visible)
local count=0
local function bounds()
 for i=1,17 do
  local a=key(i)
  assert(a.x-a.w/2>=0 and a.x+a.w/2<=UIParent.w and a.y-a.h/2>0 and a.y+a.h/2<UIParent.h,"bounds "..i)
  if UIParent.w>=UIParent.h then assert(a.x-a.w/2>UIParent.w/2) end
  for j=1,i-1 do
   local b=key(j)
   assert(math.max(math.abs(a.x-b.x),math.abs(a.y-b.y))>=(a.w+b.w)/2,"overlap "..i.." "..j)
  end
 end
 count=count+1
end
for _,p in ipairs({{640,360},{1280,720},{2340,1080},{2400,1080},{1600,1200},{900,900},{360,800},{720,1280},{280,320},{2208,1840}}) do
 UIParent.w,UIParent.h=p[1],p[2]
 fire("DISPLAY_SIZE_CHANGED")
 for _,scale in ipairs({"0.75","1","1.4"}) do
  cmd(scale)
  for n=1,2 do cmd("inset") bounds() end
 end
end
UIParent.w,UIParent.h=1280,720
cmd("reset")
assert(not frame("target").visible)
target=true fire("PLAYER_TARGET_CHANGED")
assert(frame("target").title.text=="target  75%")
health=32 fire("UNIT_HEALTH","player")
assert(frame("player").title.text=="player  32%")
reads=0 fire("ACTIONBAR_SLOT_CHANGED",8) assert(reads==1)
local used,jumps,stops,loot,bags=0,0,0,0,0
function InteractUnit(u) assert(u=="target") used=used+1 end
function JumpOrAscendStart() jumps=jumps+1 end
function AscendStop() stops=stops+1 end
function GetNumLootItems() return 3 end
function GetLootSlotInfo(i) return "texture","item",1,1,i==1 end
function LootSlot(i) assert(i==2) loot=loot+1 end
function ToggleAllBags() bags=bags+1 end
click("Key15") click("Key16") assert(jumps==1 and stops==1 and used==1)
fire("LOOT_OPENED") assert(key(16).caption.text=="LOOT")
click("Key16") assert(loot==1 and used==1)
fire("LOOT_CLOSED") assert(key(16).caption.text=="USE")
local nativeJump,nativeUse=0,0
function ArcTouchJump() nativeJump=nativeJump+1 return true end
function ArcTouchUseTarget() nativeUse=nativeUse+1 return true end
click("Key15") click("Key16")
assert(nativeJump==1 and nativeUse==1 and jumps==1 and used==1)
fire("LOOT_OPENED") click("Key16") fire("LOOT_CLOSED")
assert(nativeUse==1 and loot==2)
ArcTouchJump=nil ArcTouchUseTarget=nil
click("Menu") click("Bags") assert(bags==1 and not frame("Panel").visible)
click("Menu") click("Edit")
local drag=frame("Drag1")
assert(frame("Editor").visible and drag.visible and not drag.attrs.action)
local function move(x,y)
 drag.scripts.OnDragStart(drag) assert(drag.moving)
 drag.x,drag.y=x,y
 drag.scripts.OnDragStop(drag) assert(not drag.moving)
end
move(700,430)
assert(key(1).x==700 and key(1).y==430)
local size=key(1).w
click("Larger") assert(key(1).w>size)
move(key(2).x,key(2).y) assert(key(1).x==700)
click("Done") assert(not drag.visible and not frame("Bank").visible)
login() cmd=SlashCmdList.ARCTOUCH
assert(key(1).x==700 and key(1).w>size)
UIParent.w=720 fire("DISPLAY_SIZE_CHANGED") bounds()
UIParent.w=1280 fire("DISPLAY_SIZE_CHANGED") assert(key(1).x==700)
cmd("edit") combat=true fire("PLAYER_REGEN_DISABLED")
assert(not frame("Editor").visible and not frame("Drag1").visible)
cmd("hide") assert(key(1).visible)
combat=false fire("PLAYER_REGEN_ENABLED") assert(not key(1).visible)
cmd("reset") assert(key(1).visible and key(1).x~=700)
SecureHandlerSetFrameRef=nil
JumpOrAscendStart=nil InteractUnit=nil
login() click("Key17") assert(frame("Bank").visible)
click("Key15") click("Key16")
print("PASS",count,"layout checks plus bindings, bank, events, menus, loot, editor, restore, combat and missing APIs")
-- Exercise the supplied 3.3.5a secure click dispatcher against mock engine calls.
if arg and arg[1]=="framexml" then
 local xml="../work/Data/expansions/wotlk/interface/framexml/"
 IsShiftKeyDown=noop IsControlKeyDown=noop IsAltKeyDown=noop
 SpellCanTargetItem=noop securecall=noop
 function methods:GetID() return 0 end
 function methods:GetAttribute(a,b,c) return self.attrs[b or a] end
 local fired
 function UseAction(n) fired=n end
 function RunMacroText(text) fired=text end
 dofile(xml.."actionbutton.lua")
 dofile(xml.."securetemplates.lua")
 for i=1,14 do
  fired=nil
  SecureActionButton_OnClick(key(i),"LeftButton",false)
  assert(fired==(i<=12 and i or key(i).attrs.macrotext),"dispatch "..i)
 end
 print("PASS 14 secure clicks through original client FrameXML")
end
