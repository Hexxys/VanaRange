-- Distance profiles and item classification. No game API dependencies.
local M = {}
M.keys = { 'bow', 'crossbow', 'gun', 'throwing' }
M.labels = { auto = 'Automatic', bow = 'Bow', crossbow = 'Crossbow', gun = 'Gun',
    throwing = 'Throwing', none = 'Distance' }
M.bounds = { bow = {7.5, 10.5}, crossbow = {6, 10}, gun = {4.5, 5.5}, throwing = {0, 1} }

-- Marksmanship covers several item families. Only use these IDs for the
-- indicated slot. Never infer a family from an English name or item delay.
local ranged, ammo = {}, {}
local function add(map, kind, entries)
    for _, id in ipairs(entries) do
        if type(id) == 'number' then map[id] = kind
        else
            for n = id[1], id[2] do map[n] = kind end
        end
    end
end
add(ranged, 'crossbow', { 17211, {17213,17221}, {17223,17239}, {17242,17247}, 18684,
    18718, 18981, 19001, 19070, 19090, 19189, 19190, 19208, {19230,19233} })
add(ranged, 'gun', { 17210, 17222, {17248,17275}, 18146, 18147, {18332,18337}, 18649, 18663, 18677, 18686,
    18687, {18702,18706}, 18710, 18711, 18715, 18716, 18720, 18727, 18737,
    18987, 19007, 19076, 19096, 19191, 19192, 19217, 19218, 19221, {19224,19227}, 19234, 19235 })
add(ammo, 'crossbow', { 17328, {17335,17339}, {18148,18153}, {18189,18194},
    18739, 19183, 19194, 19196, 19197, 19200 })
add(ammo, 'gun', { 17276, 17278, 17300, 17312, {17340,17343}, 18160, 18195,
    18235, 18713, 18723, 19180, 19184, 19198, 19199, 19201, 19214, 19228, 19229, 19236 })

function M.detect(id, skill, ammoId, ammoSkill, overrides)
    local key = tostring(id)
    if id ~= 0 and overrides[key] then return overrides[key], 'Item override' end
    if skill == 25 then return 'bow', 'Archery' end
    if skill == 26 then
        if ranged[id] then return ranged[id], 'Item ID' end
        if ammo[ammoId] then return ammo[ammoId], 'Ammo estimate' end
        return 'none', 'Unknown marksmanship item'
    end
    if skill == 27 or (id == 0 and ammoSkill == 27) then return 'throwing', 'Throwing' end
    return 'none', 'No matching profile'
end

-- A swap must settle before it changes the display. First sample is immediate.
function M.update(state, candidate, now, delay)
    if state.pending ~= candidate then
        state.pending, state.since = candidate, now
    end
    if not state.active or now - state.since >= delay / 1000 then
        state.active = candidate
    end
end

-- HorizonXI's ranged attack limit is independent of the gauge scale.
local maxRange = 25
function M.evaluate(distance, band, maximum)
    if not band then return 'neutral', '' end
    if distance > (maximum or maxRange) then return 'outside', 'Out of range' end
    if distance < band[1] then return 'near', 'Too close' end
    if distance > band[2] then return 'far', 'Too far' end
    return 'inside', 'Sweet spot'
end

function M.distance(entity)
    local d = entity and entity.Distance
    if type(d) == 'number' and d >= 0 and d < math.huge then return math.sqrt(d) end
end

-- Smooth short movements only. Never trail across a boundary or a target swap.
function M.marker(state, distance, key, status, now, smooth)
    local dt = now - (state.time or now)
    if smooth and state.key == key and state.status == status and dt > 0 and dt < 0.25 then
        distance = distance + (state.value - distance) * math.exp(-dt * 24)
    end
    state.value, state.time, state.key, state.status = distance, now, key, status
    return distance
end
return M
