local im = require('imgui')
local bit = require('bit')
local profiles = require('vrprofiles')
local hud = {}
local palette = {
    { 'background', 'Background', {0.045, 0.067, 0.105, 0.9} },
    { 'neutral', 'Text', {0.91, 0.94, 0.99, 1} },
    { 'track', 'Track', {0.25, 0.30, 0.38, 1} },
    { 'band', 'Preferred band', {0.24, 0.75, 0.63, 1} },
    { 'inside', 'Sweet spot', {0.46, 0.94, 0.76, 1} },
    { 'near', 'Outside sweet spot', {1, 0.75, 0.36, 1} },
    { 'far', 'Out of range', {1, 0.49, 0.48, 1} },
    { 'marker', 'Marker', {1, 1, 1, 1} },
}
local function copy(t) return T{ unpack(t) } end
function hud.defaults()
    local c = T{
        x = 30, y = 90, locked = false, visible = true, smooth = true,
        show_name = true, show_distance = true, width = 240, height = 6, scale = 1, layout = 'Standard', profile = 'auto',
        delay = 250, limit = 25, hide_unknown = false, hide_while_zoning = true,
        hide_while_cutscene = true, hide_while_map = true, hide_while_chat = false,
        bands = T{}, colors = T{}, overrides = T{},
    }
    for k, v in pairs(profiles.bounds) do c.bands[k] = copy(v) end
    for _, p in ipairs(palette) do c.colors[p[1]] = copy(p[3]) end
    return c
end
function hud.new()
    return { shown = {true}, open = {false}, nextPoll = 0, id = 0, ammo = 0, gear = {}, marker = {},
        detected = 'none', source = 'Waiting for equipment', sample = 8.5, example = 'bow' }
end

local flags = bit.bor(ImGuiWindowFlags_NoDecoration, ImGuiWindowFlags_NoMove,
    ImGuiWindowFlags_NoSavedSettings, ImGuiWindowFlags_NoFocusOnAppearing, ImGuiWindowFlags_NoNav)
local function text(draw, x, y, color, label)
    draw:AddText({x, y}, im.GetColorU32(color), label)
end
local function gauge(draw, cfg, x, y, width, band, value, markerColor)
    local c, h = cfg.colors, cfg.height
    local limit = math.max(cfg.limit, band and band[2] or 0)
    local unit = width / limit
    draw:AddRectFilled({x, y}, {x + width, y + h}, im.GetColorU32(c.track), h / 2)
    if band then
        draw:AddRectFilled({x + band[1] * unit, y}, {x + band[2] * unit, y + h}, im.GetColorU32(c.band), 1)
    end
    local mx = x + math.min(value, limit) * unit
    local col = im.GetColorU32(markerColor or c.marker)
    draw:AddLine({mx, y - 1}, {mx, y + h + 2}, col, 2)
    draw:AddTriangleFilled({mx - 4, y - 6}, {mx + 4, y - 6}, {mx, y - 1}, col)
end

-- Keep the existing palette keys so saved yellow and red swatches carry over.
local statusColors = {near='near', far='near', outside='far', inside='inside', neutral='neutral'}

function hud.draw(ui, cfg, distance, target, profile, now)
    local c, band = cfg.colors, cfg.bands[profile]
    local status, caption = profiles.evaluate(distance, band)
    local color = c[statusColors[status]]
    local value = profiles.marker(ui.marker, distance, tostring(target) .. profile, status, now, cfg.smooth)
    local label = ('%.1f y'):format(distance)
    local standard, minimal = cfg.layout == 'Standard', cfg.layout == 'Minimal'
    local preview = target == 'preview'
    if not cfg.show_distance and not minimal then label = '' end
    if preview and not standard then label = 'Demo  ' .. label end
    im.PushFont(im.GetFont(), im.GetFontSize() * cfg.scale)
    local line, labelWidth = im.GetTextLineHeight(), im.CalcTextSize(label)
    local title = (preview and 'Demo / ' or '') .. (cfg.show_name and profiles.labels[profile] or '')
    local limits = band and ('%.1f - %.1f y'):format(band[1], band[2]) or ''
    local reserve = label == '' and 0 or math.max(labelWidth, (im.CalcTextSize('00.0 y'))) + 14
    local w = math.max(cfg.width, reserve + 60)
    local h = math.max(line, cfg.height + 10)
    local header = (title == '' and label == '') and 0 or line
    if standard then
        w = math.max(w, im.CalcTextSize(title) + labelWidth + 18,
            im.CalcTextSize(caption) + im.CalcTextSize(limits) + 18)
        h = header + 12 + cfg.height + (band and line + 6 or 0)
    elseif minimal then
        w, h = im.CalcTextSize(preview and 'Demo  000.0 y' or '000.0 y'), line
        w = math.max(w, labelWidth)
    end
    im.PushStyleColor(ImGuiCol_WindowBg, c.background)
    im.PushStyleVar(ImGuiStyleVar_WindowPadding, {10, 8})
    im.PushStyleVar(ImGuiStyleVar_WindowRounding, 7)
    im.PushStyleVar(ImGuiStyleVar_WindowBorderSize, 0)
    im.SetNextWindowPos({cfg.x, cfg.y}, ImGuiCond_Always)
    im.SetNextWindowSize({math.ceil(w + 20), math.ceil(h + 16)}, ImGuiCond_Always)
    if im.Begin('VanaRange##distance', ui.shown, cfg.locked and bit.bor(flags, ImGuiWindowFlags_NoInputs) or flags) then
        local x, y = im.GetCursorScreenPos()
        local draw = im.GetWindowDrawList()
        local row = standard and y or y + (h - line) / 2
        if label ~= '' then text(draw, x + w - labelWidth, row, color, label) end
        if standard then
            if title ~= '' then text(draw, x, y, c.neutral, title) end
            gauge(draw, cfg, x, y + header + 9, w, band, value)
            if band then
                text(draw, x, y + h - line, color, caption)
                text(draw, x + w - im.CalcTextSize(limits), y + h - line, c.neutral, limits)
            end
        elseif not minimal then
            gauge(draw, cfg, x, y + (h - cfg.height) / 2 + 2, w - reserve, band, value, label == '' and band and color or nil)
        end
        im.InvisibleButton('##move', {w, h})
        if not cfg.locked and im.IsItemClicked(1) then ui.open[1] = true end
        if not cfg.locked and im.IsItemActive() then
            local mx, my = im.GetMousePos()
            if not ui.drag then ui.drag = {mx - cfg.x, my - cfg.y} end
            cfg.x, cfg.y = math.max(0, math.floor(mx - ui.drag[1])), math.max(0, math.floor(my - ui.drag[2]))
            ui.dirty = true
        else ui.drag = nil end
    else ui.drag = nil end
    im.End()
    im.PopStyleVar(3)
    im.PopStyleColor()
    im.PopFont()
end

local function check(ui, obj, key, label)
    local v = {obj[key]}
    if im.Checkbox(label, v) then
        obj[key] = v[1]
        if obj ~= ui then ui.dirty = true end
    end
end

local function slider(ui, obj, key, label, low, high, format, float)
    local v = {obj[key]}
    local control = float and im.SliderFloat or im.SliderInt
    im.SetNextItemWidth(190)
    if control(label, v, low, high, format, ImGuiSliderFlags_AlwaysClamp) then
        obj[key] = v[1]
        if obj ~= ui then ui.dirty = true end
    end
end

local function selectOne(label, current, keys)
    local result = current
    im.SetNextItemWidth(190)
    if im.BeginCombo(label, profiles.labels[current] or current) then
        for _, k in ipairs(keys) do
            if im.Selectable(profiles.labels[k] or k, current == k) then result = k end
        end
        im.EndCombo()
    end
    return result
end
local modes = { 'auto', 'bow', 'crossbow', 'gun', 'throwing' }
local layouts = { 'Standard', 'Compact', 'Minimal' }
local function choose(ui, cfg, key, label, keys)
    local selected = selectOne(label, cfg[key], keys)
    if selected ~= cfg[key] then cfg[key], ui.dirty = selected, true end
end

local function ranges(ui, cfg)
    im.TextUnformatted('Preferred distances in yalms')
    for _, key in ipairs(profiles.keys) do
        im.PushID(key)
        local band = cfg.bands[key]
        im.TextUnformatted(profiles.labels[key])
        local low, high = {band[1]}, {band[2]}
        im.SetNextItemWidth(120)
        local a = im.SliderFloat('Min', low, 0, 49.9, '%.1f', ImGuiSliderFlags_AlwaysClamp)
        im.SameLine()
        im.SetNextItemWidth(120)
        local b = im.SliderFloat('Max', high, 0.1, 50, '%.1f', ImGuiSliderFlags_AlwaysClamp)
        if a or b then
            local lo, hi = math.floor(low[1]*10+0.5), math.floor(high[1]*10+0.5)
            if a then hi = math.max(lo+1, hi) else lo = math.min(hi-1, lo) end
            cfg.bands[key], ui.dirty = T{lo/10, hi/10}, true
        end
        im.SameLine()
        if im.Button('Default') then cfg.bands[key], ui.dirty = copy(profiles.bounds[key]), true end
        im.PopID()
    end
    im.TextUnformatted('Historical estimates. No target size adjustment.')
end

local function gear(ui, cfg)
    im.TextUnformatted(('Range #%d    Ammo #%d'):format(ui.id, ui.ammo))
    im.TextUnformatted(('Detected: %s  (%s)'):format(profiles.labels[ui.detected], ui.source))
    slider(ui, cfg, 'delay', 'Swap delay', 0, 1000, '%d ms')
    if ui.id > 0 then
        local k = tostring(ui.id)
        local before = cfg.overrides[k] or 'auto'
        local pick = selectOne('For item #' .. k, before, modes)
        if pick ~= before then
            if pick == 'auto' then cfg.overrides[k] = nil else cfg.overrides[k] = pick end
            ui.nextPoll, ui.dirty = 0, true
        end
        im.TextUnformatted('Item overrides apply in Automatic mode.')
    end
    check(ui, cfg, 'hide_unknown', 'Hide when no profile matches')
end

local function swatch(label, color, flags)
    im.BeginGroup()
    im.TextUnformatted(label)
    local clicked = im.ColorButton(label, color, flags, { 88, 28 })
    im.EndGroup()
    return clicked
end

local function editColor(ui, colors, entry)
    local key, label, default = unpack(entry)
    local flags = ImGuiColorEditFlags_AlphaBar
    -- Ashita may share newly merged settings with its defaults. Replace on edit.
    local value = copy(colors[key])
    im.PushID(key)
    if im.ColorButton('##preview', value, flags) then
        ui.original = copy(value)
        im.OpenPopup('picker')
    end
    im.SameLine()
    im.SetNextItemWidth(175)
    local changed = im.ColorEdit4(label, value, bit.bor(flags, ImGuiColorEditFlags_NoPicker,
        ImGuiColorEditFlags_NoSmallPreview))
    if im.BeginPopup('picker') then
        im.TextUnformatted(label)
        im.SetNextItemWidth(280)
        if im.ColorPicker4('##picker', value, bit.bor(flags, ImGuiColorEditFlags_NoSidePreview,
            ImGuiColorEditFlags_NoLabel, ImGuiColorEditFlags_NoSmallPreview)) then
            changed = true
        end
        swatch('Current', value, flags)
        im.SameLine()
        if swatch('Original', ui.original, flags) then value, changed = copy(ui.original), true end
        im.SameLine()
        if swatch('Default', default, flags) then value, changed = copy(default), true end
        im.EndPopup()
    end
    if changed then colors[key], ui.dirty = value, true end
    im.PopID()
end

function hud.settings(ui, cfg)
    if im.Begin('VanaRange  /  Settings###vanarange_settings', ui.open, ImGuiWindowFlags_AlwaysAutoResize) then
        choose(ui, cfg, 'profile', 'Profile', modes)
        check(ui, ui, 'preview', 'Preview with sample distance')
        if ui.preview then
            ui.example = selectOne('Sample profile', ui.example, profiles.keys)
            slider(ui, ui, 'sample', 'Sample distance', 0, 50, '%.1f y', true)
        end
        im.Separator()
        if im.BeginTabBar('##tabs') then
            if im.BeginTabItem('Display') then
                choose(ui, cfg, 'layout', 'Layout', layouts)
                check(ui, cfg, 'visible', 'Show HUD')
                check(ui, cfg, 'locked', 'Lock position and ignore clicks')
                check(ui, cfg, 'smooth', 'Smooth marker movement')
                if cfg.layout ~= 'Minimal' then
                    check(ui, cfg, 'show_distance', 'Show distance')
                    if cfg.layout == 'Standard' then check(ui, cfg, 'show_name', 'Show profile name') end
                    slider(ui, cfg, 'width', 'Width', 150, 600, '%d px')
                    slider(ui, cfg, 'height', 'Track height', 3, 18, '%d px')
                    slider(ui, cfg, 'limit', 'Scale end', 5, 50, '%d y')
                end
                slider(ui, cfg, 'scale', 'Font scale', 0.8, 2, '%.2fx', true)
                if im.Button('Reset position') then cfg.x, cfg.y, ui.dirty = 30, 90, true end
                im.EndTabItem()
            end
            if im.BeginTabItem('Ranges') then ranges(ui, cfg); im.EndTabItem() end
            if im.BeginTabItem('Equipment') then gear(ui, cfg); im.EndTabItem() end
            if im.BeginTabItem('Colors') then
                for _, entry in ipairs(palette) do editColor(ui, cfg.colors, entry) end
                im.EndTabItem()
            end
            if im.BeginTabItem('Hide rules') then
                check(ui, cfg, 'hide_while_zoning', 'While zoning')
                check(ui, cfg, 'hide_while_cutscene', 'During cutscenes')
                check(ui, cfg, 'hide_while_map', 'While viewing the map')
                check(ui, cfg, 'hide_while_chat', 'While chat is expanded')
                im.EndTabItem()
            end
            im.EndTabBar()
        end
    end
    im.End()
    if not ui.open[1] then ui.preview = false end
end
return hud
