-- Money, distances and dates as the trip log shows them.

local M = {}

local currency = if haulx.game.id == "ats" then "$" else "€"

function M.money(n: number): string
	local s = tostring(math.floor(math.abs(n) + 0.5)):reverse():gsub("(%d%d%d)", "%1 "):reverse():gsub("^ ", "")
	return (if n < 0 then "-" else "") .. currency .. s
end

function M.km(n: number): string
	return string.format("%.0f km", n)
end

function M.litres(n: number): string
	return string.format("%.0f l", n)
end

-- "2026-12" for the file and the month's totals, "28 Dec 14:05" for a row
function M.month(t: number): string
	return os.date("%Y-%m", t) :: string
end

function M.when(t: number): string
	return os.date("%d %b %H:%M", t) :: string
end

-- one CSV field: quoted when it holds a comma, a quote or a line break
function M.csv(v: any): string
	local s = tostring(v)
	if s:find('[,"\n]') then
		return '"' .. s:gsub('"', '""') .. '"'
	end
	return s
end

return M
