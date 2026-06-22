local config = {
	command = "systray",
	hide_passive = false,
	timeout_ms = 8000,
	appname = "Systray",
}

package.path = mplug.plugin_dir .. "/dunsh/?.lua;" .. package.path
local menu = require("menu")

local pending_resolve = nil

local function should_show(info)
	if config.hide_passive and info.status == "Passive" then
		return false
	end
	return true
end

local map_items -- forward decl (recursive: submenus contain more menus)

map_items = function(key, items)
	local entries = {}
	for _, it in ipairs(items) do
		if it.visible and not it.separator then
			local id = it.id
			if it.has_submenu then
				entries[#entries + 1] = {
					label = it.label,
					checked = it.toggle_state == 1,
					enabled = it.enabled ~= false,
					lazy = function(resolve)
						pending_resolve = function(child)
							resolve(map_items(key, child))
						end
						mplug.tray_request_menu(key, id)
					end,
				}
			else
				entries[#entries + 1] = {
					label = it.label,
					checked = it.toggle_state == 1,
					enabled = it.enabled ~= false,
					on_select = function()
						mplug.tray_menu_event(key, id)
					end,
				}
			end
		end
	end
	return entries
end

local function tile_entries(state)
	local items = state and state.tray_items or {}
	local entries = {}
	for _, info in pairs(items) do
		if should_show(info) then
			local key = info.key
			local urgency = (info.status == "NeedsAttention") and "critical" or nil
			local label = (info.title ~= nil and info.title ~= "") and info.title or info.id
			if info.has_menu then
				entries[#entries + 1] = {
					label = label,
					icon = info.icon,
					urgency = urgency,
					lazy = function(resolve)
						pending_resolve = function(child)
							resolve(map_items(key, child))
						end
						mplug.tray_request_menu(key)
					end,
				}
			else
				entries[#entries + 1] = {
					label = label,
					icon = info.icon,
					urgency = urgency,
					on_select = function()
						mplug.tray_activate(key)
					end,
				}
			end
		end
	end
	return entries
end

mplug.add_listener(function(event, state)
	if event.type == "UserCommand" and event.name == config.command then
		if menu.is_open() then
			menu.close()
			return
		end
		local entries = tile_entries(state)
		if #entries == 0 then
			mplug.spawn("dunstify", {
				args = {
					"-a",
					config.appname,
					"-t",
					"2000",
					"-h",
					"string:x-dunst-stack-tag:tray_empty",
					"System Tray",
					"No tray items",
				},
			})
			return
		end
		menu.show(entries, { appname = config.appname, timeout_ms = config.timeout_ms })
	elseif event.type == "TrayMenuReady" then
		local r = pending_resolve
		pending_resolve = nil
		if r then
			r(event.items)
		end
	end
end)
