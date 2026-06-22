local M = {}

function M.read_file(path)
	local f = io.open(path, "r")
	if not f then
		return nil
	end
	local c = f:read("*a")
	f:close()
	return c
end

function M.write_file(path, content)
	local f, err = io.open(path, "w")
	if not f then
		return nil, err
	end
	f:write(content)
	f:close()
	return true
end

function M.symlink_swap(target, src)
	os.execute(string.format("ln -sfn '%s' '%s'", src, target))
end

function M.save_state(path, state)
	local lines = {}
	for _, k in ipairs({ "override", "scheduled_at_override", "applied" }) do
		if state[k] ~= nil then
			lines[#lines + 1] = k .. "=" .. tostring(state[k])
		end
	end
	M.write_file(path, table.concat(lines, "\n") .. "\n")
end

function M.load_state(path)
	local state = { override = nil, scheduled_at_override = nil, applied = nil }
	local txt = M.read_file(path)
	if not txt then
		return state
	end
	for k, v in txt:gmatch("([%w_]+)=([^\n]*)") do
		if
			v ~= ""
			and v ~= "nil"
			and state[k] == nil
			and (k == "override" or k == "scheduled_at_override" or k == "applied")
		then
			state[k] = v
		end
	end
	return state
end

function M.set_kv_line(text, key, value)
	local pat = "([ \t]*" .. key:gsub("(%W)", "%%%1") .. "[ \t]*=)[^\n]*"
	local replaced = false
	local out = text:gsub(pat, function(lhs)
		replaced = true
		return key .. ' = "' .. value .. '"'
	end, 1)
	return out
end

function M.theme_dunst(text, bg_lo, fg_lo, bg_crit, fg_crit)
	local out = {}
	local section = nil
	for line in (text .. "\n"):gmatch("([^\n]*)\n") do
		local hdr = line:match("^%s*%[([^%]]+)%]%s*$")
		if hdr then
			section = hdr
		end
		local bg, fg
		if section == "urgency_low" or section == "urgency_normal" then
			bg, fg = bg_lo, fg_lo
		elseif section == "urgency_critical" then
			bg, fg = bg_crit, fg_crit
		end
		if bg and line:match("^%s*background%s*=") then
			out[#out + 1] = line:gsub("=.*", '= "' .. bg .. '"')
		elseif fg and line:match("^%s*foreground%s*=") then
			out[#out + 1] = line:gsub("=.*", '= "' .. fg .. '"')
		else
			out[#out + 1] = line
		end
	end
	if out[#out] == "" then
		out[#out] = nil
	end
	return table.concat(out, "\n") .. "\n"
end

return M
