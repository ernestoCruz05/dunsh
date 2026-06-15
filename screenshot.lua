local FRAME_MS = 600
local DONE_MS = 2500

local anim_timer = nil
local capturing = false

local function show_frame(frame, title, body, timeout)
    local icon = mplug.plugin_dir .. "/dunsh/assets/screenshot/base" .. frame .. ".png"
    mplug.spawn("dunstify", {
        args = {
            "-t", tostring(timeout),
            "-h", "string:x-dunst-stack-tag:screenshot",
            "-a", "Screenshot",
            "-i", icon,
            title,
            body
        }
    })
end

local function stop_animation()
    if anim_timer then
        anim_timer:cancel()
        anim_timer = nil
    end
end

local function start_selection_animation()
    stop_animation()
    local frame = 1
    show_frame(frame, "Screenshot", "Select a region…", FRAME_MS + 500)
    anim_timer = mplug.every(FRAME_MS, function()
        frame = frame % 3 + 1
        show_frame(frame, "Screenshot", "Select a region…", FRAME_MS + 500)
    end)
end

local capture_script = [[
DIR="$HOME/Pictures/Screenshots"
FILE="$DIR/Screenshot_$(date +'%Y-%m-%d_%H-%M-%S').png"
mkdir -p "$DIR"
GEOM=$(slurp) || exit 1
grim -g "$GEOM" - | tee "$FILE" | wl-copy
echo "$FILE"
]]

mplug.add_listener(function(event, state)
    if event.type == "UserCommand" and event.name == "screenshot" then
        if capturing then
            return
        end
        capturing = true
        local saved_file = ""

        start_selection_animation()

        mplug.spawn("sh", {
            args = { "-c", capture_script },
            on_stdout = function(line)
                saved_file = line
            end,
            on_exit = function(code)
                capturing = false
                stop_animation()
                if code == 0 then
                    local name = saved_file:match("([^/]+)$") or ""
                    local body = "Saved to Pictures/Screenshots\nand copied to clipboard."
                    if name ~= "" then
                        body = name .. "\nSaved and copied to clipboard."
                    end
                    show_frame(4, "Screenshot Captured", body, DONE_MS)
                else
                    show_frame(1, "Screenshot", "Cancelled", 400)
                end
            end
        })
    end
end)
