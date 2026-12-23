local env = require("env")

local M = {}

local function file_exists(path)
	local f = io.open(path, "r")
	if f then
		f:close()
		return true
	end
	return false
end

local function basename(path)
	return path:match("([^/]+)$")
end

-- give filename avoiding <ext>
local function theme_slug(filename)
	return filename:gsub("%.lua$", "")
end

-- hex-helper generator
function M.load_palette(path)
	local ok, palette = pcall(dofile, path)
	if not ok or type(palette) ~= "table" then
		return nil, "Invalid Lua palette at " .. path .. ": " .. tostring(palette)
	end

	local enriched = {}
	for k, v in pairs(palette) do
		enriched[k] = v
		if type(v) == "string" and v:match("^#%x%x%x%x%x%x$") then
			enriched[k .. "_hex"] = v:sub(2)
		end
	end
	return enriched
end

-- compile the palette file via tpl file
local function compile_for_app(app_name, app, theme, palette)
	local tpl_path = env.THEMAN_TEMPLATES .. "/" .. app.tpl .. ".tpl"
	if not file_exists(tpl_path) then
		io.stderr:write(string.format("theman: [%s] template '%s' not found, skipping\n", app_name, tpl_path))
		return false
	end

	local f = assert(io.open(tpl_path, "r"))
	local content = f:read("*a")
	f:close()

	local missing_key = nil
	local rendered = content:gsub("{{([%w_]+)}}", function(key)
		if palette[key] == nil then
			missing_key = key
			return ""
		end
		return tostring(palette[key])
	end)

	if missing_key then
		io.stderr:write(string.format("theman: [%s] missing palette key '{{%s}}', skipping\n", app_name, missing_key))
		return false
	end

	-- using /tmp for atomic reload
	os.execute("mkdir -p /tmp/theman")
	local out_filename = app.ext and (theme .. "." .. app.ext) or theme
	local tmp_file = "/tmp/theman/" .. app_name .. "_" .. out_filename

	local out = assert(io.open(tmp_file, "w"))
	out:write(rendered)
	out:close()

	local dest_file = app.dest.palette .. "/" .. out_filename
	local cp_cmd = string.format('cp "%s" "%s"', tmp_file, dest_file)
	os.execute(cp_cmd)

	print(string.format("theman: [%s] compiled -> %s", app_name, dest_file))
	return true
end

-- avoid active theme deletion fatale
local function is_active_theme(apps, theme)
	for _, app in pairs(apps) do
		local handle = io.popen(string.format('readlink -f "%s" 2>/dev/null', app.dest.target))
		if handle then
			local resolved = handle:read("*l")
			handle:close()
			if resolved and resolved ~= "" then
				local out_filename = app.ext and (theme .. "." .. app.ext) or theme
				local expected = app.dest.palette .. "/" .. out_filename
				if resolved == expected then
					return true
				end
			end
		end
	end
	return false
end

--==========================================================
-- theman add-theme <file.lua>
--==========================================================
function M.add(src_path, apps)
	if not src_path or not file_exists(src_path) then
		io.stderr:write("theman: palette file not found: " .. tostring(src_path) .. "\n")
		os.exit(1)
	end

	local filename = basename(src_path)
	if not filename:match("%.lua$") then
		io.stderr:write("theman: palette file must be a .lua file\n")
		os.exit(1)
	end

	local palette, err = M.load_palette(src_path)
	if not palette then
		io.stderr:write("theman: " .. err .. "\n")
		os.exit(1)
	end

	-- add palette into global palettes
	local global_dest = env.THEMAN_PALETTES .. "/" .. filename
	os.execute(string.format('cp "%s" "%s"', src_path, global_dest))

	local theme = theme_slug(filename)
	print(string.format("theman: added global palette '%s'", theme))

	-- Compile & distribute for apps owned by theman (app.tpl ~= nil)
	for app_name, app in pairs(apps) do
		if app.tpl then
			compile_for_app(app_name, app, theme, palette)
		end
	end
end

--==========================================================
-- theman remove-theme <theme-name>
--==========================================================
function M.delete(theme, apps)
	if not theme or theme == "" then
		io.stderr:write("theman: specify a theme name to remove\n")
		os.exit(1)
	end

	local global_file = env.THEMAN_PALETTES .. "/" .. theme .. ".lua"
	if not file_exists(global_file) then
		io.stderr:write(string.format("theman: theme '%s' does not exist in global palettes\n", theme))
		os.exit(1)
	end

	if is_active_theme(apps, theme) then
		io.stderr:write(string.format("theman: cannot remove '%s' because it is currently active\n", theme))
		os.exit(1)
	end

	-- Delete palette
	os.remove(global_file)
	print(string.format("theman: removed global palette '%s'", theme))

	-- Delete compiled palette files for apps owned by theman
	for app_name, app in pairs(apps) do
		if app.tpl then
			local out_filename = app.ext and (theme .. "." .. app.ext) or theme
			local app_file = app.dest.palette .. "/" .. out_filename
			if file_exists(app_file) then
				os.remove(app_file)
				print(string.format("theman: [%s] removed %s", app_name, app_file))
			end
		end
	end
end

return M
