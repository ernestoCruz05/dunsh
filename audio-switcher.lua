local config = {
    command = "audio_switcher",
    timeout_ms = 8000,
}

package.path = mplug.plugin_dir .. "/dunsh/?.lua;" .. package.path
local menu = require("menu")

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

local function build_entries(sinks)
    local entries = {}
    for _, sink in ipairs(sinks) do
        local prefix = sink.is_active and "\u{25CF} " or "\u{25CB} "  -- ● / ○
        local sid, sname = sink.id, sink.name
        entries[#entries + 1] = {
            label = prefix .. sname,
            on_select = function()
                mplug.exec("wpctl set-default " .. sid)
                mplug.spawn("dunstify", {
                    args = {
                        "-a", "AudioSwitcher",
                        "-t", "1500",
                        "-h", "string:x-dunst-stack-tag:audsw_done",
                        "Audio Switcher", "\u{25CF} " .. sname,
                    },
                })
            end,
        }
    end
    return entries
end

mplug.add_listener(function(event)
    if event.type == "UserCommand" and event.name == config.command then
        if menu.is_open() then
            menu.close()
            return
        end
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
        menu.show(build_entries(sinks), { appname = "Audio Switcher", timeout_ms = config.timeout_ms })
    end
end)
