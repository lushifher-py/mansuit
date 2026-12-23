-- this file is responsible for reloading the themes

local M = {}

local function file_exists(path)
	local f = io.open(path, "r")
	if f then
		f:close()
		return true
	end

	return false
end

-- reloader
function M.reload_link(apps, item)
	for name, app in pairs(apps) do
		local filename = app.ext and (item .. "." .. app.ext) or item
		local src = app.dest.palette .. "/" .. filename

		if not file_exists(src) then
			io.stderr:write(string.format("mansuit:[%s] %s not found", name, src))
		else
			--dry_load
			local linkcmd = string.format('ln -sfn "%s" "%s"', src, app.dest.target)
			os.execute(linkcmd)

			if app.signal then
				local proc = app.proc or name
				local sig_cmd = string.format("pkill -'%s' -x '%s' >/dev/null 2>&1", app.signal, proc)
				os.execute(sig_cmd)
			elseif app.cmd then
				os.execute(app.cmd .. " >/dev/null 2>&1")
			end

			print(string.format("mansuit: [%s] -> %s", name, item))
		end
	end
end

return M
