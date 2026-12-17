addon.name = 'vanarange'
addon.author = 'Hexxys'
addon.version = '1.1.1'
addon.desc = 'Target distance, sweet spots, action ranges and party buff coverage.'

require('common')
local settings = require('settings')
local chat = require('chat')
local im = require('imgui')
local clock = require('socket').gettime
local profiles = require('vrprofiles')
local hud = require('vrhud')
local context = require('vrcontext')
local visibility = require('visibility')
local cfg = settings.load(hud.defaults())
local ui = hud.new()

local function save()
    settings.save()
    ui.nextContext, ui.actions = nil, nil
    ui.dirty = false
end

settings.register('settings', 'vanarange_settings', function(nextCfg)
    cfg, ui = nextCfg, hud.new()
end)

local function readSlot(inv, slot)
    local equipped = inv:GetEquippedItem(slot)
    local index = equipped and equipped.Index
    if not index or index <= 0 or index >= 65535 or index % 256 == 0 then return 0 end
    local item = inv:GetContainerItem(math.floor(index / 256), index % 256)
    if item and item.Id > 0 and item.Id < 65535 and item.Count ~= 0 then return item.Id end
    return 0
end

local function skill(id)
    if id == 0 then return 0 end
    local item = AshitaCore:GetResourceManager():GetItemById(id)
    return item and item.Skill or nil
end

local function equipment(mem, now)
    if now < ui.nextPoll and ui.nextPoll - now < 1 then return end
    ui.nextPoll = now + 0.1
    local inv = mem:GetInventory()
    if not inv then return end
    local id, ammo = readSlot(inv, 2), readSlot(inv, 3)
    if id ~= ui.id or not ui.skill then ui.skill = skill(id) end
    if ammo ~= ui.ammo or not ui.ammoSkill then ui.ammoSkill = skill(ammo) end
    ui.id, ui.ammo = id, ammo
    ui.detected, ui.source = profiles.detect(id, ui.skill, ammo, ui.ammoSkill, cfg.overrides)
    profiles.update(ui.gear, ui.detected, now, cfg.delay)
end

local function message(s)
    print(chat.header('VanaRange'):append(chat.message(s)))
end

ashita.events.register('load', 'vanarange_load', visibility.InitPointers)
ashita.events.register('command', 'vanarange_command', function(e)
    local name, args = e.command:lower():match('^%s*(%S+)%s*(.-)%s*$')
    if name ~= '/vanarange' and name ~= '/vr' then return end
    e.blocked = true
    if not settings.logged_in then return end
    if args == '' or args == 'settings' then
        ui.open[1] = not ui.open[1]
        return
    elseif args == 'show' or args == 'hide' then cfg.visible = args == 'show'
    elseif args == 'lock' or args == 'unlock' then cfg.locked = args == 'lock'
    elseif args == 'resetpos' then cfg.x, cfg.y, cfg.visible = 30, 90, true; cfg.partyX, cfg.partyY = 30, 300
    elseif profiles.labels[args] and args ~= 'none' then
        cfg.profile = args
        message('Profile: ' .. profiles.labels[args])
    elseif args == 'status' then
        message(('Range #%d (skill %s), ammo #%d. Detected: %s (%s). Selection: %s.'):format(
            ui.id, tostring(ui.skill), ui.ammo, profiles.labels[ui.detected], ui.source, profiles.labels[cfg.profile]))
        return
    else
        message('/vr [settings | auto | bow | crossbow | gun | throwing | show | hide | lock | unlock | resetpos | status]')
        return
    end
    save()
end)

ashita.events.register('d3d_present', 'vanarange_present', function()
    if not settings.logged_in then return end
    local now = clock()
    local mem = AshitaCore:GetMemoryManager()
    equipment(mem, now)
    local profile = cfg.profile == 'auto' and (ui.gear.active or 'none') or cfg.profile
    local hidden = visibility.ShouldHide(cfg)
    local preview = ui.open[1] and ui.preview
    if not hidden or preview then context.poll(ui,cfg,mem,readSlot,now)
    else ui.nextContext = nil end
    local distance, targetId
    if preview then
        distance, targetId, profile = ui.sample, 'preview', ui.example
    elseif not hidden and (profile ~= 'none' or not cfg.hide_unknown or (ui.actions and #ui.actions > 0)) then
        local index = mem:GetTarget():GetTargetIndex(0)
        local target = index and index > 0 and GetEntity(index) or nil
        distance = profiles.distance(target)
        if distance then targetId = target.ServerId or index end
    end
    if distance then
        hud.draw(ui, cfg, distance, targetId, profile, now)
    else
        ui.marker.key, ui.drag = nil, nil
    end
    if preview and cfg.partyMode ~= 'Off' then
        local demo = context.previewParty(ui, cfg)
        hud.party(ui, cfg, demo)
    elseif not hidden and ui.radius and #ui.members > 0 then
        hud.party(ui, cfg)
    else ui.partyDrag = nil end
    if ui.open[1] then hud.settings(ui, cfg) else ui.preview = false end
    if ui.dirty and not ui.drag and not ui.partyDrag and (not ui.open[1] or not im.IsAnyItemActive()) then save() end
end)

ashita.events.register('unload', 'vanarange_unload', function()
    if settings.logged_in then save() end
end)
