-- Showcase for the dunsh menu library: nested submenus + Back navigation.
--   Menu 1 / Menu 2
--     -> Submenu 1 / Submenu 2
--          -> Item 1 / Item 2   (leaf: shows the full chosen path)
-- Back appears automatically on every nested level

package.path = mplug.plugin_dir .. "/dunsh/?.lua;" .. package.path
local menu = require("menu")

local LABELS = { [2] = "Menu", [1] = "Submenu", [0] = "Item" }

local function notify(path)
	mplug.spawn(
		"dunstify",
		{
			args = {
				"-a",
				"MenuDemo",
				"-t",
				"3500",
				"-h",
				"string:x-dunst-stack-tag:menu_demo_result",
				"Menu demo \u{2713}",
				"You picked:\n" .. path,
			},
		}
	)
end

local function build(n, path, depth)
	local label = LABELS[depth] .. " " .. n
	local full = (path == "") and label or (path .. " \u{203A} " .. label)
	if depth == 0 then
		return {
			label = label,
			on_select = function()
				notify(full)
			end,
		}
	end
	return { label = label, submenu = { build(1, full, depth - 1), build(2, full, depth - 1) } }
end

local function open_demo()
	menu.toggle({ build(1, "", 2), build(2, "", 2) }, { appname = "List of menus!", timeout_ms = 12000 })
end

mplug.add_listener(function(event)
	if event.type == "UserCommand" and event.name == "menu_demo" then
		open_demo()
	end
end)
