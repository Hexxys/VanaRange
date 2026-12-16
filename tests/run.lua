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
function draw:AddText(_, color, s) frame[s] = color end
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
    InvisibleButton = noop, IsItemClicked = noop, IsAnyItemActive = noop,
    IsItemActive = function() return frame.drag end, GetMousePos = function() return frame.drag,20 end,
    Separator = noop, SameLine = noop, SetNextItemWidth = noop, TextUnformatted = noop,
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
settings.logged_in = false
drawFrame()
assert(not frame.Gun)
settings.logged_in = true
events.unload()
assert(saves > 0)
print('VanaRange profiles, distances, gear swaps, HUD, preview, settings and character tests passed.')
