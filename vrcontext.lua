-- Distance estimates only. No target changes, action requests or packet hooks.
local bit = require('bit')
local profiles = require('vrprofiles')
local M = {}
M.jobs = {'WAR','MNK','WHM','BLM','RDM','THF','PLD','DRK','BST','BRD','RNG',
    'SAM','NIN','DRG','SMN','BLU','COR','PUP','DNC','SCH','GEO','RUN'}
M.filters = {'Always','Off'}
for _, job in ipairs(M.jobs) do table.insert(M.filters, job) end

-- The key is stable across renames. The short label identifies each gauge tick.
M.actions = {
    {'Ranged attack','RA',25,'RNG COR'},
    {'Quick Draw','QD',22,'COR'},
    {'Eagle Eye Shot','EES',20,'RNG'},
    {'Spellcasting','MA',21.8,'WHM BLM RDM PLD DRK NIN SMN BLU SCH GEO RUN'},
    {'Provoke','Pro',16.8,'WAR'},
    {'Pet commands','Pet',16.8,'BST DRG SMN PUP'},
    {'Requiem','Req',16.8,'BRD'},
}
for i=1,4 do table.insert(M.actions, {'Custom '..i,'C'..i,15}) end
M.keys = {}
for _, entry in ipairs(M.actions) do table.insert(M.keys, entry[1]) end

function M.defaults(c)
    c.indicators, c.actions = 'Off', T{}
    for _, a in ipairs(M.actions) do
        c.actions[a[1]] = T{name=a[1], limit=a[3], filter=a[4] and 'Auto' or 'Off'}
    end
    c.partyMode, c.partyX, c.partyY = 'Off', 30, 300
    c.rollRadius, c.ringRadius, c.songRadius, c.stringRadius, c.customRadius = 8, 16, 10, 10, 10
    c.ringMode = 'Auto'
    c.partyHideOut, c.partyHideUnknown = false, false
end

function M.matches(entry, rule, main, sub)
    if rule.filter == 'Always' then return true end
    if rule.filter == 'Off' then return false end
    local jobs = rule.filter == 'Auto' and entry[4] or rule.filter
    if not jobs then return false end
    return (main and jobs:find(main,1,true) ~= nil) or (sub and jobs:find(sub,1,true) ~= nil) or false
end

function M.collect(cfg, main, sub)
    local list = {}
    if cfg.indicators == 'Off' then return list end
    for _, a in ipairs(M.actions) do
        local rule = cfg.actions[a[1]]
        if M.matches(a, rule, main, sub) then
            list[#list+1] = {name=rule.name:find('%S') and rule.name or a[1], short=a[2], limit=rule.limit}
        end
    end
    table.sort(list, function(a,b)
        if a.limit == b.limit then return a.short < b.short end
        return a.limit < b.limit
    end)
    return list
end

local function jobMode(job)
    if job == 'COR' then return 'Phantom Roll' end
    if job == 'BRD' then return 'Songs' end
end

function M.radius(cfg, main, sub, skill, hasRing)
    local mode = cfg.partyMode
    if mode == 'Auto' then mode = jobMode(main) or jobMode(sub) end
    if mode == 'Phantom Roll' then
        if cfg.ringMode == 'On' or (cfg.ringMode == 'Auto' and hasRing) then
            return cfg.ringRadius, 'Roll + ring'
        end
        return cfg.rollRadius, 'Phantom Roll'
    elseif mode == 'Songs' then
        if skill == 41 then return cfg.stringRadius, 'String songs' end
        return cfg.songRadius, 'Songs'
    elseif mode == 'Custom' then
        return cfg.customRadius, 'Custom'
    end
end

-- Keep demo rows separate from the live roster, even between polls.
function M.previewParty(ui, cfg)
    local radius, buff = ui.radius, ui.buff
    if not radius then
        -- Auto can be previewed without changing to a buff job.
        radius, buff = M.radius(cfg, 'COR')
    end
    local demo = ui.partyDemo
    if demo and demo.radius == radius and demo.source == buff
        and demo.hideOut == cfg.partyHideOut and demo.hideUnknown == cfg.partyHideUnknown then
        return demo
    end
    local rows = {
        {name='PLD  Rowan', distance=radius * 0.5},
        {name='WAR  Mira', distance=radius * 0.8},
        {name='RNG  Kai', distance=radius},
    }
    if not cfg.partyHideOut then rows[#rows+1] = {name='WHM  Iris', distance=radius + 3} end
    if not cfg.partyHideUnknown then rows[#rows+1] = {name='BLM  Sol'} end
    ui.partyDemo = {radius=radius, buff='Demo / ' .. buff, source=buff, members=rows,
        hideOut=cfg.partyHideOut, hideUnknown=cfg.partyHideUnknown}
    return ui.partyDemo
end

-- The indices are for the local party only. A slot can outlive its entity during
-- zoning, so require the same zone, matching server ID and a rendered entity.
function M.members(party, entities, getEntity, cfg, radius)
    local rows = {}
    if not party then return rows end
    local zone = party:GetMemberZone(0)
    for slot=1,5 do
        if party:GetMemberIsActive(slot) == 1 then
            local id, idx = party:GetMemberServerId(slot), party:GetMemberTargetIndex(slot)
            local row = {name=party:GetMemberName(slot) or ('Party '..slot)}
            local job = M.jobs[party:GetMemberMainJob(slot)]
            if job then row.name = job .. '  ' .. row.name end
            if entities and zone and zone > 0 and party:GetMemberZone(slot) == zone
                and id and id > 0 and idx and idx > 0 and idx < 0x900 then
                local entity = getEntity(idx)
                if entity and entity.ServerId == id then
                    local flags = entities:GetRenderFlags0(idx) or 0
                    if bit.band(flags,0x4200) == 0x200 then row.distance = profiles.distance(entity) end
                end
            end
            if row.distance == nil then
                if not cfg.partyHideUnknown then rows[#rows+1] = row end
            elseif not cfg.partyHideOut or row.distance <= radius then
                rows[#rows+1] = row
            end
        end
    end
    return rows
end

function M.poll(ui, cfg, mem, readSlot, now)
    if cfg.indicators == 'Off' and cfg.partyMode == 'Off' then
        ui.actions, ui.radius, ui.nextContext = nil, nil, nil
        return
    end
    if ui.nextContext and now < ui.nextContext and ui.nextContext-now < 1 then return end
    ui.nextContext = now + 0.1
    local player = mem:GetPlayer()
    local main = player and M.jobs[player:GetMainJob()]
    local sub = player and M.jobs[player:GetSubJob()]
    if not ui.actions or ui.main ~= main or ui.sub ~= sub or ui.dirty then
        ui.actions = M.collect(cfg, main, sub)
        ui.main, ui.sub = main, sub
    end
    local inv = mem:GetInventory()
    local roll = cfg.partyMode == 'Phantom Roll' or (cfg.partyMode == 'Auto' and (main == 'COR' or sub == 'COR'))
    local ring = roll and cfg.ringMode == 'Auto' and inv
        and (readSlot(inv,13) == 15810 or readSlot(inv,14) == 15810)
    ui.radius, ui.buff = M.radius(cfg, main, sub, ui.skill, ring)
    if ui.radius then ui.members = M.members(mem:GetParty(), mem:GetEntity(), GetEntity, cfg, ui.radius) end
end
return M
