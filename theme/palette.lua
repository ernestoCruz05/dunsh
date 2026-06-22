local M = {}

M.mango = {
	moon = {
		rootcolor = "0x232136ff", -- base
		bordercolor = "0x44415aff", -- highlight med (inactive)
		focuscolor = "0xc4a7e7ff", -- iris (active)
		maximizescreencolor = "0x3e8fb0ff", -- pine
		urgentcolor = "0xeb6f92ff", -- love
		scratchpadcolor = "0x9ccfd8ff", -- foam
		globalcolor = "0xf6c177ff", -- gold
		overlaycolor = "0xea9a97ff", -- rose
	},
	dawn = {
		rootcolor = "0xfaf4edff",
		bordercolor = "0xdfdad9ff",
		focuscolor = "0x907aa9ff",
		maximizescreencolor = "0x286983ff",
		urgentcolor = "0xb4637aff",
		scratchpadcolor = "0x56949fff",
		globalcolor = "0xea9d34ff",
		overlaycolor = "0xd7827eff",
	},
}

M.dunst = {
	moon = { "#232136", "#e0def4", "#393552", "#eb6f92" },
	dawn = { "#faf4ed", "#575279", "#f2e9e1", "#b4637a" },
}

function M.build_appliers(deps)
	local home, pd = deps.home, deps.plugin_dir
	local function asset(theme, name)
		return pd .. "/dunsh/assets/themes/" .. theme .. "/" .. name
	end

	return {
		{
			name = "mango",
			apply = function(theme)
				for key, val in pairs(M.mango[theme]) do
					deps.spawn("mmsg", { "dispatch", "setoption," .. key .. "," .. val })
				end
			end,
		},
		{
			name = "wallpaper",
			apply = function(theme)
				deps.spawn("awww", { "img", asset(theme, "wallpaper.png"), "--transition-type", "fade" })
			end,
		},
		{
			name = "dunst",
			apply = function(theme)
				local c = M.dunst[theme]
				local path = home .. "/.config/dunst/dunstrc"
				local txt = deps.read(path)
				if txt then
					deps.write(path, deps.theme_dunst(txt, c[1], c[2], c[3], c[4]))
					deps.reload_dunst()
				end
			end,
		},
		{
			name = "foot",
			apply = function(theme)
				deps.symlink(home .. "/.config/foot/theme.ini", asset(theme, "foot-colors.ini"))
				deps.signal_foot()
			end,
		},
		{
			name = "rofi",
			apply = function(theme)
				deps.symlink(home .. "/.config/rofi/themes/active.rasi", asset(theme, "rofi.rasi"))
			end,
		},
		{
			name = "btop",
			apply = function(theme)
				local path = home .. "/.config/btop/btop.conf"
				local txt = deps.read(path)
				if txt then
					deps.write(path, deps.set_kv_line(txt, "color_theme", "rose-pine-" .. theme))
				end
			end,
		},
		{
			name = "starship",
			apply = function(theme)
				local path = home .. "/.config/starship.toml"
				local txt = deps.read(path)
				if txt then
					deps.write(path, deps.set_kv_line(txt, "palette", "rose-pine-" .. theme))
				end
			end,
		},
		{
			name = "nvim",
			apply = function(theme)
				deps.write(home .. "/.config/nvim/theme.txt", theme)
			end,
		},
	}
end

return M
