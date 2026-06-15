local config = {
    command = "audio_switcher",
    timeout_ms = 8000,
}

local notes = {}
local timer = nil

local function get_audio_sinks()
    local stdout, _ = mplug.exec("wpctl status")
    if stdout == "" then return {} end

    local sinks = {}
    local in_sinks_section = false

    for line in stdout:gmatch("[^\r\n]+") do
        if line:find("Sinks:") then
            in_sinks_section = true
        elseif in_sinks_section then
            if line:find("Sources:") or line:find("Filters:") or line:find("Streams:") or line:find("^[A-Z]") then
                in_sinks_section = false
            else
                local is_active = line:find("%*") ~= nil
                local id, name = line:match("(%d+)%.%s*(.-)%s*%[")
                if not id then
                    id, name = line:match("(%d+)%.%s*(.*)")
                end
                if id then
                    id = tonumber(id)
                    name = name:gsub("%s+$", "")
                    table.insert(sinks, {
                        id = id,
                        name = name,
                        is_active = is_active,
                    })
                end
            end
        end
    end
    return sinks
end

local function close_note(note)
    if note.id then
        mplug.spawn("dunstify", { args = { "-C", note.id } })
    elseif note.proc then
        note.proc:kill()
    end
end

local function close_all()
    for _, note in ipairs(notes) do close_note(note) end
    notes = {}
    if timer then timer:cancel(); timer = nil end
end

local render

render = function()
    close_all()
    local sinks = get_audio_sinks()
    if #sinks == 0 then
        mplug.spawn("dunstify", {
            args = {
                "-a", "AudioSwitcher",
                "-t", "2500",
                "-h", "string:x-dunst-stack-tag:audsw_empty",
                "Audio Switcher", "No output devices found",
            },
        })
        return
    end

    for _, sink in ipairs(sinks) do
        local prefix = sink.is_active and "\u{25CF} " or "\u{25CB} "  -- ● / ○
        local sid = sink.id
        local note = { proc = nil, id = nil }
        note.proc = mplug.spawn("dunstify", {
            args = {
                "-p",
                "-a", "AudioSwitcher",
                "-t", "0",
                "-h", "string:x-dunst-stack-tag:audsw_" .. sid,
                "--action=default,Select",
                prefix .. sink.name, "",
            },
            on_stdout = function(line)
                if line == "default" then
                    mplug.exec("wpctl set-default " .. sid)
                    close_all()
                    -- brief confirmation
                    mplug.spawn("dunstify", {
                        args = {
                            "-a", "AudioSwitcher",
                            "-t", "1500",
                            "-h", "string:x-dunst-stack-tag:audsw_done",
                            "Audio Switcher", "\u{25CF} " .. sink.name,
                        },
                    })
                elseif line:match("^%d+$") then
                    note.id = line  -- id printed by `dunstify -p`
                end
            end,
        })
        table.insert(notes, note)
    end
    timer = mplug.after(config.timeout_ms, close_all)
end

mplug.add_listener(function(event, state)
    if event.type == "UserCommand" and event.name == config.command then
        if #notes > 0 then close_all() else render() end
    end
end)
