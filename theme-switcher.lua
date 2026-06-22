local DIR = mplug.plugin_dir .. "/dunsh/theme/"
local logic = dofile(DIR .. "logic.lua")
local helpers = dofile(DIR .. "helpers.lua")
local palette = dofile(DIR .. "palette.lua")
package.path = mplug.plugin_dir .. "/dunsh/?.lua;" .. package.path
local menu = require("menu")

local HOME = os.getenv("HOME")

local config = {
	latitude = 40.9293,
	longitude = -8.2447,
	tick_seconds = 60,
	state_path = (os.getenv("XDG_CACHE_HOME") or (HOME .. "/.cache")) .. "/mplug/theme-state",
}

os.execute("mkdir -p '" .. config.state_path:gsub("/[^/]*$", "") .. "'")

local deps = {
	spawn = function(prog, args)
		mplug.spawn(prog, { args = args })
	end,
	symlink = helpers.symlink_swap,
	read = helpers.read_file,
	write = helpers.write_file,
	reload_dunst = function()
		mplug.spawn("dunstctl", { args = { "reload" } })
	end,
	signal_foot = function()
		mplug.spawn("sh", { args = { "-c", "kill -USR1 $(pidof foot) 2>/dev/null || true" } })
	end,
	home = HOME,
	plugin_dir = mplug.plugin_dir,
	theme_dunst = helpers.theme_dunst,
	set_kv_line = helpers.set_kv_line,
}
local appliers = palette.build_appliers(deps)

local function tz_offset_hours()
	local now = os.time()
	local utc = os.time(os.date("!*t", now))
	return os.difftime(now, utc) / 3600
end

local function scheduled_now()
	local t = os.date("*t")
	local now_h = t.hour + t.min / 60
	local rise, set = logic.sun_times(t.year, t.month, t.day, config.latitude, config.longitude, tz_offset_hours())
	if not rise then
		-- polar day -> dawn, polar night -> moon
		return (set == "polar_day") and "dawn" or "moon"
	end
	return logic.decide(now_h, rise, set)
end

local function apply_theme(theme)
	for _, a in ipairs(appliers) do
		local ok, err = pcall(a.apply, theme)
		if not ok then
			mplug.log("theme: applier '" .. a.name .. "' failed: " .. tostring(err))
		end
	end
end

local function reconcile()
	local state = helpers.load_state(config.state_path)
	local res = logic.reconcile(scheduled_now(), state)
	if res.target ~= state.applied then
		apply_theme(res.target)
		res.state.applied = res.target
	end
	helpers.save_state(config.state_path, res.state)
end

local function set_override(pick)
	local state = helpers.load_state(config.state_path)
	helpers.save_state(config.state_path, logic.set_override(state, pick, scheduled_now()))
	reconcile()
end

local function clear_override()
	local state = helpers.load_state(config.state_path)
	helpers.save_state(config.state_path, logic.clear_override(state))
	reconcile()
end

local function show_menu()
	local state = helpers.load_state(config.state_path)
	menu.toggle({
		{ label = "Auto", checked = state.override == nil, on_select = clear_override },
		{
			label = "Dawn",
			checked = state.applied == "dawn",
			on_select = function()
				set_override("dawn")
			end,
		},
		{
			label = "Moon",
			checked = state.applied == "moon",
			on_select = function()
				set_override("moon")
			end,
		},
	}, { appname = "Theme", timeout_ms = 8000 })
end

mplug.add_listener(function(event)
	if event.type ~= "UserCommand" then
		return
	end
	if event.name == "theme_dawn" then
		set_override("dawn")
	elseif event.name == "theme_moon" then
		set_override("moon")
	elseif event.name == "theme_auto" then
		clear_override()
	elseif event.name == "theme_menu" then
		show_menu()
	end
end)

mplug.after(1500, reconcile)
mplug.every(config.tick_seconds * 1000, reconcile)
