-- Standalone LuaJIT regression suite. No client, game files or network required.
local p = require('vrprofiles')
local function detect(expected, id, skill, ammo, ammoSkill)
    assert(p.detect(id, skill, ammo or 0, ammoSkill or 0, {}) == expected)
end
detect('bow', 17152, 25)
detect('crossbow', 17244, 26, 17340)
detect('crossbow', 17211, 26)
detect('gun', 17210, 26)
detect('gun', 17222, 26, 17336)
detect('gun', 18704, 26)
detect('gun', 9999, 26, 17341)
detect('crossbow', 9999, 26, 18148)
detect('none', 9999, 26)
detect('none', 0, 0, 17340, 26)
detect('none', 1234, 42)
detect('throwing', 0, 0, 17301, 27)
detect('throwing', 17280, 27)
assert(p.detect(9999, 26, 0, 0, {['9999']='gun'}) == 'gun')
for _, b in pairs(p.bounds) do
    assert(p.evaluate(b[1], b) == 'inside' and p.evaluate(b[2], b) == 'inside')
    assert(p.evaluate(b[1] - 0.01, b) == 'near' and p.evaluate(b[2] + 0.01, b) == 'far')
end
assert(p.evaluate(4) == 'neutral' and p.evaluate(26) == 'neutral')
assert(p.evaluate(25, p.bounds.bow) == 'far')
assert(p.evaluate(22, p.bounds.bow, 21.5) == 'outside')
assert(p.evaluate(26, p.bounds.bow, 30) == 'far')
assert(p.evaluate(25.001, p.bounds.bow) == 'outside')
assert(p.evaluate(26, {20,30}) == 'outside')
assert(not p.distance(nil) and not p.distance({Distance = -1}) and not p.distance({Distance = 0/0}))
assert(p.distance({Distance = 25}) == 5)
local marker = {}
p.marker(marker, 4, 'a', 'near', 1, true)
local mid = p.marker(marker, 6, 'a', 'near', 1.03, true)
assert(mid > 4 and mid < 6)
assert(p.marker(marker, 8, 'a', 'inside', 1.05, true) == 8)
assert(p.marker(marker, 9, 'b', 'inside', 1.06, true) == 9)

local now, cfg, switch, saves, calls = 100, nil, nil, 0, 0
local events, frame = {}, {}
local function yes() return true end
local function noop() end
T = function(t) return t end
addon = {}
ashita = { events = {register = function(event, _, fn) events[event] = fn end} }
package.loaded.common = {}
package.loaded.socket = {gettime = function() return now end}
package.loaded.chat = {header = function() return {append = function(_, s) return s end} end, message = tostring}
local settings = {logged_in = true, load = function(c) cfg = c; return c end,
    save = function() saves = saves + 1 end, register = function(_, _, fn) switch = fn end}
package.loaded.settings = settings
local target = {ServerId = 333, Distance = 64}
local range, ammo = 17152, 0
local inventory = {
    GetEquippedItem = function(_, slot)
        assert(slot == 2 or slot == 3)
        return {Index = slot == 2 and 0x803 or 5}
    end,
    GetContainerItem = function(_, bag, slot)
        assert((bag == 8 and slot == 3) or (bag == 0 and slot == 5))
        return {Id = slot == 3 and range or ammo, Count = 1}
    end,
}
local mem = {GetInventory = function() return inventory end,
    GetTarget = function() return {GetTargetIndex = function() return target and 5 or 0 end} end,
    GetPlayer = noop, GetParty = noop, GetEntity = noop}
AshitaCore = { GetMemoryManager = function() return mem end,
    GetResourceManager = function() return { GetItemById = function(_, id)
        calls = calls + 1
        return {Skill = id == 17152 and 25 or 26}
    end } end }
GetEntity = function(i) assert(i == 5); return target end

local depth, group = 0, nil
local function push() depth = depth + 1 end
local function pop(n) depth = depth - (n or 1); assert(depth >= 0) end
local draw = {}
function draw:AddText(pos, color, s)
    frame[s] = color
    frame.positions = frame.positions or {}
    frame.positions[s] = pos
end
function draw:AddRectFilled(a,b)
    assert(a[1] < b[1] and a[2] < b[2])
    frame.bars = (frame.bars or 0) + 1
end
function draw:AddLine(a, _, color) frame.marker, frame.markerColor = a[1], color end
function draw:AddTriangleFilled() assert(frame.marker) end
for _, name in ipairs({'NoDecoration','NoMove','NoSavedSettings','NoFocusOnAppearing','NoNav','NoInputs'}) do
    _G['ImGuiWindowFlags_' .. name] = 0
end
ImGuiColorEditFlags_NoPicker, ImGuiColorEditFlags_NoSmallPreview = 4, 16
ImGuiColorEditFlags_NoSidePreview, ImGuiColorEditFlags_NoLabel, ImGuiColorEditFlags_AlphaBar = 256, 128, 65536
local popup
local im = {
    ColorButton = function(label) return frame.color == group and frame.swatch == label end,
    BeginGroup = push, EndGroup = pop, OpenPopup = function() popup = group end,
    BeginPopup = function() return popup == group end, EndPopup = noop, ColorPicker4 = noop,
    Begin = yes, End = noop, BeginTabBar = yes, EndTabBar = noop, BeginTabItem = yes, EndTabItem = noop,
    PushStyleVar = push, PopStyleVar = pop, PushStyleColor = push, PopStyleColor = pop,
    PushID = function(k) group = k; push() end, PopID = function() group = nil; pop() end,
    PushFont = push, PopFont = pop, GetFont = noop, GetFontSize = function() return 14 end,
    GetTextLineHeight = function() return 14 end, CalcTextSize = function(s) return #s * 7,14 end,
    GetWindowDrawList = function() return draw end, GetColorU32 = function(c) assert(c[4]); return c end,
    SetNextWindowSize = noop, SetNextWindowPos = noop, GetCursorScreenPos = function() return 10,8 end,
    InvisibleButton = function(id) frame.item = id end, IsItemClicked = noop, IsAnyItemActive = noop,
    IsItemActive = function() return frame.drag and (not frame.only or frame.only == frame.item) end,
    GetMousePos = function() return frame.drag, frame.mouseY or 20 end,
    Separator = noop, SameLine = noop, SetNextItemWidth = noop, TextUnformatted = noop,
    InputText = function(_,buf) if frame.name then buf[1] = frame.name; return true end end,
    ColorEdit4 = noop, BeginCombo = function(s) return frame.combo == s end, EndCombo = noop,
    Selectable = function(s) return frame.pick == s end,
    Checkbox = function(s,v) if s == frame.toggle then v[1] = not v[1]; return true end end,
    SliderInt = noop, SliderFloat = function(label,v)
        if group == frame.key and label == frame.slider then v[1] = frame.value; return true end
    end,
    Button = function(s) return frame.key == group and frame.button == s end,
}
package.loaded.imgui = im
dofile('vanarange.lua')
events.load()
local function drawFrame(input)
    now, frame = now + 0.11, input or {}
    events.d3d_present()
    assert(depth == 0)
end
local function command(s)
    local e = {command = s}
    events.command(e)
    return e.blocked
end
assert(not command('/vrtest'))
drawFrame()
assert(frame.Bow and frame['8.0 y'] and frame['Sweet spot'] == cfg.colors.inside and frame.bars == 2)
drawFrame()
assert(calls == 1 and saves == 0)
range = 0
drawFrame()
assert(frame.Bow)
range = 17222
drawFrame()
assert(frame.Bow)
now = now + 0.3
drawFrame()
assert(frame.Gun and frame['Too far'] == cfg.colors.near and frame['8.0 y'] == cfg.colors.near)
target.Distance = 9
drawFrame()
assert(frame['Too close'] == cfg.colors.near)
cfg.limit = 10
target.Distance = 625
drawFrame()
assert(frame['25.0 y'] == cfg.colors.near)
cfg.limit = 40
target.Distance = 26*26
drawFrame()
assert(frame['Out of range'] == cfg.colors.far and frame['26.0 y'] == cfg.colors.far)
cfg.limit, target.Distance = 25, 64
assert(command('/vr'))
cfg.colors.track[1] = 0.95
drawFrame({color = 'track', swatch = '##preview'})
drawFrame({color = 'track', swatch = 'Default'})
assert(cfg.colors.track[1] == 0.25)
drawFrame({color = 'track', swatch = 'Original'})
assert(cfg.colors.track[1] == 0.95)
popup = nil
drawFrame({toggle = 'Show distance'})
drawFrame({toggle = 'Show profile name'})
drawFrame()
assert(frame.marker and not frame.Gun and not frame['8.0 y'])
drawFrame({toggle = 'Show distance'})
drawFrame({toggle = 'Show profile name'})
drawFrame({combo = 'For item #17222', pick = 'Crossbow'})
assert(cfg.overrides['17222'] == 'crossbow')
drawFrame({key = 'gun', slider = 'Min', value = 7})
assert(cfg.bands.gun[2] == 7.1)
drawFrame({key = 'gun', button = 'Default'})
assert(frame.Gun)
drawFrame()
drawFrame()
assert(cfg.bands.gun[1] == 4.5 and cfg.bands.gun[2] == 5.5 and frame.Crossbow)
drawFrame({combo = 'Layout', pick = 'Compact'})
drawFrame()
assert(frame.marker and not frame.Crossbow)
drawFrame({toggle = 'Show distance'})
target.Distance = 26*26
drawFrame()
assert(frame.markerColor == cfg.colors.far)
target.Distance = 64
drawFrame({toggle = 'Show distance'})
drawFrame({combo = 'Layout', pick = 'Minimal'})
drawFrame()
assert(not frame.marker and frame['8.0 y'] == cfg.colors.inside)
target = nil
drawFrame({toggle = 'Preview with sample distance'})
assert(not frame.marker)
drawFrame()
assert(frame['Demo  8.5 y'])
assert(command('/vanarange settings'))
drawFrame()
assert(not frame['Demo  8.5 y'])
target = {ServerId=23, Distance=400}
drawFrame()
assert(frame['20.0 y'] and not frame['Demo  8.5 y'])
command('/vr lock')
drawFrame({drag=20})
drawFrame({drag=40})
assert(cfg.x == 30)
command('/vr unlock')
drawFrame({drag=20})
drawFrame({drag=40})
drawFrame()
assert(cfg.x == 50)
command('/vr resetpos')
assert(cfg.x == 30)
command('/vr hide')
drawFrame()
assert(not frame['20.0 y'])
command('/vr show')
command('/VR bow')
assert(cfg.profile == 'bow')
cfg = require('vrhud').defaults()
switch(cfg)
drawFrame()
assert(frame.Gun and not cfg.overrides['17222'])
-- Exercise the opt-in displays through the same present and settings handlers.
local ctx = require('vrcontext')
local main, sub = 17, 3
local roster = {
    {'Alice', 64}, {'Bob', 81}, {'Cara', 4}, {'Dave', 4}, {'Eve', 4},
}
local party = {
    GetMemberIsActive=function(_,slot) assert(slot>=1 and slot<=5); return roster[slot] and 1 or 0 end,
    GetMemberZone=function(_,slot) return slot==3 and 2 or 1 end,
    GetMemberName=function(_,slot) return roster[slot][1] end,
    GetMemberMainJob=function(_,slot) return ({1,3})[slot] or 0 end,
    GetMemberServerId=function(_,slot) return 100+slot end,
    GetMemberTargetIndex=function(_,slot) return 10+slot end,
}
mem.GetParty=function() return party end
mem.GetEntity=function() return {GetRenderFlags0=function(_,idx) return idx==15 and 0 or 0x200 end} end
mem.GetPlayer=function() return {GetLoginStatus=function() return 2 end,GetMainJob=function() return main end,GetSubJob=function() return sub end} end
local originalGet = GetEntity
GetEntity=function(idx)
    if idx == 5 then return originalGet(idx) end
    assert(idx~=13)
    return {ServerId=idx==14 and 999 or 90+idx, Distance=roster[idx-10][2]}
end
local equipped,container=inventory.GetEquippedItem,inventory.GetContainerItem
local ringSlot
inventory.GetEquippedItem=function(self,slot)
    if slot==13 or slot==14 then return {Index=ringSlot==slot and 7 or 0} end
    return equipped(self,slot)
end
inventory.GetContainerItem=function(self,bag,slot)
    if slot==7 then return {Id=15810,Count=1} end
    return container(self,bag,slot)
end
assert(cfg.indicators=='Off' and cfg.partyMode=='Off')
assert(command('/vr'))
drawFrame({combo='Target indicators',pick='Rows'})
target.Distance=22*22
drawFrame()
assert(frame['Quick Draw'] and frame.Spellcasting and not frame['Eagle Eye Shot'])
assert(frame['In  22.0 y']==cfg.colors.inside and frame['Out  21.8 y']==cfg.colors.far)
drawFrame({combo='Target indicators',pick='Ticks'})
drawFrame()
assert(frame.QD==cfg.colors.inside and frame.MA==cfg.colors.far and frame.RA and frame.marker)
assert(frame.positions.QD[2] ~= frame.positions.MA[2])
drawFrame({combo='Layout',pick='Compact'})
drawFrame()
assert(frame.QD and frame.marker and not frame.Gun)
drawFrame({combo='Layout',pick='Standard'})
drawFrame({combo='Edit action',pick='Custom 1'})
drawFrame({name='Pull', combo='Show for',pick='COR'})
drawFrame({key='Custom 1',slider='Maximum',value=12.5})
drawFrame()
assert(frame.C1==cfg.colors.far)
drawFrame({combo='Layout',pick='Minimal'})
drawFrame()
assert(frame.Pull and frame['Out  12.5 y'] and not frame.marker)
drawFrame({combo='Layout',pick='Standard'})
drawFrame({combo='Party coverage',pick='Auto'})
target=nil
drawFrame()
assert(frame['Phantom Roll   8.0 y'] and frame['WAR  Alice'] and frame['WHM  Bob'] and frame.Unknown and not frame.marker)
assert(frame['In  8.0 y']==cfg.colors.inside and frame['Out  9.0 y']==cfg.colors.far)
local members=ctx.members(party,mem:GetEntity(),GetEntity,cfg,8)
assert(#members==5 and not members[3].distance and not members[4].distance and not members[5].distance)
assert(not cfg.partyHideOut and not cfg.partyHideUnknown)
drawFrame({toggle='Hide out of range'})
drawFrame()
assert(frame['WAR  Alice'] and not frame['WHM  Bob'] and frame.Unknown)
drawFrame({toggle='Hide unknown'})
drawFrame()
assert(frame['WAR  Alice'] and not frame['WHM  Bob'] and not frame.Unknown)
roster[1][2]=100
drawFrame()
assert(not frame['Phantom Roll   8.0 y'])
roster[1][2]=64
drawFrame()
assert(frame['In  8.0 y'])
drawFrame({toggle='Hide out of range'})
drawFrame()
assert(frame['WAR  Alice'] and frame['WHM  Bob'] and not frame.Unknown)
drawFrame({toggle='Hide unknown'})
drawFrame()
assert(frame['WHM  Bob'] and frame.Unknown)
ringSlot=14
drawFrame()
assert(frame['Roll + ring   16.0 y'] and frame['In  9.0 y'])
main,sub=10,17
drawFrame()
assert(frame['Songs   10.0 y'])
cfg.stringRadius=18
assert(ctx.radius(cfg,'BRD','COR',41,true)==18)
assert(ctx.radius(cfg,'BRD','COR',42,true)==10)
ringSlot=13
main,sub=17,10
drawFrame()
assert(frame['Roll + ring   16.0 y'])
cfg.ringMode='Off'
drawFrame()
assert(frame['Phantom Roll   8.0 y'])
cfg.ringMode='Auto'
main,sub=11,1
target={ServerId=888,Distance=81}
drawFrame()
assert(frame.EES and frame.Pro and not frame.QD and not frame.C1 and not frame['WAR  Alice'])
drawFrame({combo='Party coverage',pick='Custom'})
drawFrame()
assert(frame['WAR  Alice'])
command('/vr hide')
drawFrame()
assert(not frame['WAR  Alice'] and not frame.Gun)
command('/vr show')
cfg = require('vrhud').defaults()
switch(cfg)
drawFrame()
assert(not frame['WAR  Alice'] and not frame.RA and frame.Gun)
main,sub=3,0
cfg.indicators, cfg.hide_unknown, cfg.delay = 'Rows',true,0
range=0
drawFrame()
assert(frame.Spellcasting and frame.Distance and not frame['Sweet spot'])
cfg.partyMode='Songs'
local savedRoster=roster
roster={}
drawFrame()
assert(not frame['Songs   10.0 y'])
-- Preview uses the same party hitbox and saved coordinates while solo.
target=nil
command('/vr')
drawFrame({toggle='Preview with sample distance'})
drawFrame()
assert(frame['Demo / Songs   10.0 y'] and frame['PLD  Rowan'] and frame['Out  13.0 y'] and frame.Unknown)
local function dragParty()
    drawFrame({drag=40, mouseY=310, only='##moveParty'})
    drawFrame({drag=100, mouseY=330, only='##moveParty'})
    drawFrame()
end
command('/vr lock')
dragParty()
assert(cfg.partyX==30 and cfg.partyY==300)
command('/vr unlock')
local before=saves
dragParty()
assert(cfg.partyX==90 and cfg.partyY==320 and cfg.x==30 and cfg.y==90 and saves==before+1)
drawFrame({toggle='Hide out of range'})
drawFrame({toggle='Hide unknown'})
drawFrame({combo='Party coverage',pick='Auto'})
drawFrame()
assert(frame['Demo / Phantom Roll   8.0 y'])
assert(frame['PLD  Rowan'] and not frame['WHM  Iris'] and not frame.Unknown)
drawFrame({combo='Party coverage',pick='Off'})
drawFrame()
assert(not frame['PLD  Rowan'])
drawFrame({combo='Party coverage',pick='Songs'})
roster=savedRoster
drawFrame()
assert(frame['PLD  Rowan'] and not frame['WAR  Alice'])
command('/vr')
drawFrame()
assert(frame['Songs   10.0 y'] and frame['WAR  Alice'] and not frame['PLD  Rowan'])
assert(cfg.partyX==90 and cfg.partyY==320)
settings.logged_in=false
drawFrame()
assert(not frame['Songs   10.0 y'] and not frame.Spellcasting and not frame.Gun)
settings.logged_in = true
events.unload()
assert(saves > 0)
print('VanaRange profiles, gear, HUD, settings, action indicators, party coverage and character tests passed.')
