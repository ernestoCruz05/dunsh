local config = {
    command = "systray",
    hide_passive = false,
    timeout_ms = 8000,
    tile_appname = "Systray",
    menu_appname = "SystrayMenu",
}

local tiles = {}        -- key -> note
local tile_info = {}    -- key -> tray item fields
local shown = false
local tray_timer = nil
local ctx = { key = nil, notes = {} }

local on_tile_click
local render_menu
local hide_all
local reset_timer

local function should_show(info)
    if config.hide_passive and info.status == "Passive" then return false end
    return true
end

local function close_note(note)
    if not note then return end
    if note.id then
        mplug.spawn("dunstify", { args = { "-C", note.id } })
    elseif note.proc then
        note.proc:kill()
    end
end

reset_timer = function()
    if tray_timer then tray_timer:cancel() end
    tray_timer = mplug.after(config.timeout_ms, hide_all)
end

local function close_tiles()
    for _, note in pairs(tiles) do close_note(note) end
    tiles = {}
end

local function spawn_note(args, on_click)
    local note = { proc = nil, id = nil }
    note.proc = mplug.spawn("dunstify", {
        args = args,
        on_stdout = function(line)
            if line == "default" then
                on_click()
            elseif line:match("^%d+$") then
                note.id = line
            end
        end,
    })
    return note
end

local function spawn_tile(info)
    local urgency = (info.status == "NeedsAttention") and "critical" or "normal"
    local note = spawn_note({
        "-p",
        "-a", config.tile_appname,
        "-i", info.icon,
        "-t", "0",
        "-u", urgency,
        "-h", "string:x-dunst-stack-tag:tray_" .. info.key,
        "--action=default,Open",
        info.title ~= "" and info.title or info.id,
        "",
    }, function() on_tile_click(info.key) end)
    tiles[info.key] = note
    tile_info[info.key] = info
end

local function show_all(state)
    local items = state and state.tray_items or {}
    local visible = {}
    for _, info in pairs(items) do
        if should_show(info) then table.insert(visible, info) end
    end

    if #visible == 0 then
        mplug.spawn("dunstify", {
            args = {
                "-a", config.tile_appname,
                "-t", "2000",
                "-h", "string:x-dunst-stack-tag:tray_empty",
                "System Tray", "No tray items",
            },
        })
        return
    end

    shown = true
    tile_info = {}
    close_tiles()
    for _, info in ipairs(visible) do spawn_tile(info) end
    reset_timer()
end

local function collapse_menu()
    for _, note in ipairs(ctx.notes) do close_note(note) end
    ctx.notes = {}
    ctx.key = nil
end

hide_all = function()
    shown = false
    collapse_menu()
    close_tiles()
    tile_info = {}
    if tray_timer then tray_timer:cancel(); tray_timer = nil end
end

render_menu = function(key, items)
    collapse_menu()
    ctx.key = key
    for _, e in ipairs(items) do
        if e.visible and not e.separator then
            local label = e.label
            if e.toggle_state == 1 then label = "\u{2713} " .. label end
            if e.has_submenu then label = label .. " \u{25B8}" end
            if not e.enabled then label = label .. " (disabled)" end
            local entry = e  -- capture
            local note = spawn_note({
                "-p",
                "-a", config.menu_appname,
                "-t", "0",
                "-h", "string:x-dunst-stack-tag:tray_ctx_" .. key .. "_" .. e.id,
                "--action=default,Pick",
                label, "",
            }, function()
                reset_timer()
                if entry.has_submenu then
                    mplug.tray_request_menu(key, entry.id)
                elseif entry.enabled then
                    mplug.tray_menu_event(key, entry.id)
                    hide_all()
                end
            end)
            table.insert(ctx.notes, note)
        end
    end
    reset_timer()
end

on_tile_click = function(key)
    local info = tile_info[key]
    reset_timer()
    close_tiles()
    if info and info.has_menu then
        mplug.tray_request_menu(key)
    else
        if info then mplug.tray_activate(key) end
        hide_all()
    end
end

mplug.add_listener(function(event, state)
    if event.type == "UserCommand" and event.name == config.command then
        if shown then hide_all() else show_all(state) end
    elseif event.type == "TrayMenuReady" then
        if shown and (ctx.key == nil or event.key == ctx.key) then
            render_menu(event.key, event.items)
        end
    end
end)
