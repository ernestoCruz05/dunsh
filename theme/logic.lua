local M = {}
local sin, cos, asin, acos, pi = math.sin, math.cos, math.asin, math.acos, math.pi
local rad = pi / 180

local function jdn(y, m, d)
	if m <= 2 then
		y = y - 1
		m = m + 12
	end
	local A = math.floor(y / 100)
	local B = 2 - A + math.floor(A / 4)
	return math.floor(365.25 * (y + 4716)) + math.floor(30.6001 * (m + 1)) + d + B - 1524
end

function M.sun_times(y, m, d, lat, lon, tz)
	local JDN = jdn(y, m, d)
	local n = JDN - 2451545.0 + 0.0008
	local Jstar = n - lon / 360.0
	local Ma = (357.5291 + 0.98560028 * Jstar) % 360
	local C = 1.9148 * sin(Ma * rad) + 0.0200 * sin(2 * Ma * rad) + 0.0003 * sin(3 * Ma * rad)
	local lam = (Ma + C + 180 + 102.9372) % 360
	local Jt = 2451545.0 + Jstar + 0.0053 * sin(Ma * rad) - 0.0069 * sin(2 * lam * rad)
	local sindec = sin(lam * rad) * sin(23.4397 * rad)
	local dec = asin(sindec)
	local cosw = (sin(-0.833 * rad) - sin(lat * rad) * sindec) / (cos(lat * rad) * cos(dec))
	if cosw > 1 then
		return nil, "polar_night"
	end
	if cosw < -1 then
		return nil, "polar_day"
	end
	local w = acos(cosw) / rad
	local function loc(J)
		return (((J + 0.5) % 1) * 24 + tz) % 24
	end
	return loc(Jt - w / 360.0), loc(Jt + w / 360.0)
end

function M.decide(now_h, rise_h, set_h)
	if now_h >= rise_h and now_h < set_h then
		return "dawn"
	else
		return "moon"
	end
end

function M.reconcile(scheduled, state)
	if state.override ~= nil and state.scheduled_at_override == scheduled then
		return {
			target = state.override,
			state = {
				override = state.override,
				scheduled_at_override = state.scheduled_at_override,
				applied = state.applied,
			},
		}
	end
	return {
		target = scheduled,
		state = { override = nil, scheduled_at_override = nil, applied = state.applied },
	}
end

function M.set_override(state, pick, scheduled_now)
	return { override = pick, scheduled_at_override = scheduled_now, applied = state.applied }
end

function M.clear_override(state)
	return { override = nil, scheduled_at_override = nil, applied = state.applied }
end

return M
