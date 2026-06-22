-- Generic dunst-rendered menu library (dunst-first).
local M = {}

local APPNAME_DEFAULT = "Menu"
local TIMEOUT_DEFAULT = 8000
local ID_BASE = 9000000

local cur = nil
local inst_counter = 0
local id_seq = 0
local pending_seq = 0

local function close_note(note)
	if not note then
		return
	end
	if note.id then
		mplug.spawn("dunstify", { args = { "-C", note.id } })
	elseif note.proc and note.proc.kill then
		note.proc:kill()
	end
end

local function collapse_notes()
	if not cur then
		return
	end
	for _, n in ipairs(cur.notes) do
		close_note(n)
	end
	cur.notes = {}
end

local function close()
	if not cur then
		return
	end
	collapse_notes()
	if cur.timer then
		cur.timer:cancel()
	end
	cur = nil
end
M.close = close

function M.is_open()
	return cur ~= nil
end

local render_level -- forward decl

local function reset_timer()
	if not cur then
		return
	end
	if cur.timer then
		cur.timer:cancel()
	end
	cur.timer = mplug.after(cur.timeout, close)
end

local function spawn_entry(id, label, tag, on_click, opts)
	opts = opts or {}
	local args = { "-r", tostring(id), "-a", cur.appname, "-t", "0" }
	if opts.urgency then
		args[#args + 1] = "-u"
		args[#args + 1] = opts.urgency
	end
	if opts.icon and opts.icon ~= "" then
		args[#args + 1] = "-i"
		args[#args + 1] = opts.icon
	end
	args[#args + 1] = "-h"
	args[#args + 1] = "string:x-dunst-stack-tag:" .. tag
	args[#args + 1] = "--action=default,Pick"
	args[#args + 1] = label
	args[#args + 1] = ""
	mplug.spawn("dunstify", {
		args = args,
		on_stdout = function(line)
			if line == "default" then
				on_click()
			end
		end,
	})
	table.insert(cur.notes, { id = id })
end

local function open_lazy(entry)
	reset_timer()
	pending_seq = pending_seq + 1
	local tok = pending_seq
	table.insert(cur.stack, { entries = {}, pending = tok })
	render_level()
	entry.lazy(function(items)
		if not cur then
			return
		end
		local top = cur.stack[#cur.stack]
		if top and top.pending == tok then
			top.entries = items or {}
			top.pending = nil
			render_level()
			reset_timer()
		end
	end)
end

render_level = function()
	collapse_notes()
	local depth = #cur.stack
	local level = cur.stack[depth]

	id_seq = (id_seq + 1) % 2000
	local base = ID_BASE + id_seq * 100
	local slot = 0

	if depth > 1 then
		slot = slot + 1
		spawn_entry(base + slot, "\u{25C2} Back", cur.inst .. "_" .. depth .. "_back", function()
			reset_timer()
			table.remove(cur.stack)
			render_level()
		end)
	end

	if level.pending then
		slot = slot + 1
		spawn_entry(base + slot, "\u{2026} Loading", cur.inst .. "_" .. depth .. "_loading", function() end)
		reset_timer()
		return
	end

	local shown = 0
	for i, e in ipairs(level.entries) do
		if not e.separator and e.visible ~= false then
			local label = e.label
			if e.checked then
				label = "\u{2713} " .. label
			end
			if e.submenu or e.lazy then
				label = label .. " \u{25B8}"
			end
			if e.enabled == false then
				label = label .. " (disabled)"
			end
			local entry = e
			slot = slot + 1
			shown = shown + 1
			spawn_entry(base + slot, label, cur.inst .. "_" .. depth .. "_" .. i, function()
				if entry.submenu then
					reset_timer()
					table.insert(cur.stack, { entries = entry.submenu })
					render_level()
				elseif entry.lazy then
					open_lazy(entry)
				elseif entry.enabled ~= false then
					local cb = entry.on_select
					close()
					if cb then
						cb()
					end
				end
			end, { icon = e.icon, urgency = e.urgency })
		end
	end

	if shown == 0 and depth > 1 then
		slot = slot + 1
		spawn_entry(base + slot, "(empty)", cur.inst .. "_" .. depth .. "_empty", function() end)
	end

	reset_timer()
end

function M.show(entries, opts)
	opts = opts or {}
	if cur then
		close()
	end
	inst_counter = inst_counter + 1
	cur = {
		stack = { { entries = entries } },
		notes = {},
		timer = nil,
		appname = opts.appname or APPNAME_DEFAULT,
		timeout = opts.timeout_ms or TIMEOUT_DEFAULT,
		inst = "menu" .. inst_counter,
	}
	render_level()
end

-- Open if closed, close if already open (for toggle keybinds).
function M.toggle(entries, opts)
	if cur then
		close()
	else
		M.show(entries, opts)
	end
end

return M
