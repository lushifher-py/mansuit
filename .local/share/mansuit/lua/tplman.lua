local env = require("env")
local palettman = require("paletteman")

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

-- List all theme slugs from env.THEMAN_PALETTES
local function get_all_themes()
	local themes = {}
	local handle = io.popen(string.format('ls -1 "%s"/*.lua 2>/dev/null', env.THEMAN_PALETTES))
	if not handle then
		return themes
	end
	for file in handle:lines() do
		local slug = basename(file):gsub("%.lua$", "")
		table.insert(themes, slug)
	end
	handle:close()
	return themes
end

-- Compile a single template for one app across all existing global palettes
local function compile_all_themes_for_app(app_name, app, tpl_path, themes)
	local f = assert(io.open(tpl_path, "r"))
	local content = f:read("*a")
	f:close()

	os.execute("mkdir -p /tmp/theman")

	for _, theme in ipairs(themes) do
		local palette_path = env.THEMAN_PALETTES .. "/" .. theme .. ".lua"
		local palette, err = palettman.load_palette(palette_path)
		if not palette then
			io.stderr:write(string.format("theman: [%s] skipping theme '%s': %s\n", app_name, theme, err))
		else
			local missing_key = nil
			local rendered = content:gsub("{{([%w_]+)}}", function(key)
				if palette[key] == nil then
					missing_key = key
					return ""
				end
				return tostring(palette[key])
			end)

			if missing_key then
				io.stderr:write(
					string.format("theman: [%s/%s] missing key '{{%s}}', skipping\n", app_name, theme, missing_key)
				)
			else
				local out_filename = app.ext and (theme .. "." .. app.ext) or theme
				local tmp_file = "/tmp/theman/" .. app_name .. "_" .. out_filename

				local out = assert(io.open(tmp_file, "w"))
				out:write(rendered)
				out:close()

				local dest_file = app.dest.palette .. "/" .. out_filename
				local ok = os.execute(string.format('cp "%s" "%s"', tmp_file, dest_file))
				if ok == true or ok == 0 then
					print(string.format("theman: [%s] compiled '%s' -> %s", app_name, theme, dest_file))
				else
					io.stderr:write(string.format("theman: [%s] failed to copy to '%s'\n", app_name, dest_file))
				end
			end
		end
	end
end

--==========================================================
-- theman own-tpl <tpl-path>
--==========================================================
function M.own(src_path, apps)
	if not src_path or not file_exists(src_path) then
		io.stderr:write("theman: template file not found: " .. tostring(src_path) .. "\n")
		os.exit(1)
	end

	local filename = basename(src_path)
	if not filename:match("%.tpl$") then
		io.stderr:write("theman: template file must end with .tpl\n")
		os.exit(1)
	end

	local tpl_dest = env.THEMAN_TEMPLATES .. "/" .. filename
	os.execute(string.format('cp "%s" "%s"', src_path, tpl_dest))

	local tpl_slug = filename:gsub("%.tpl$", "")
	print(string.format("theman: owned template '%s'", tpl_slug))

	local themes = get_all_themes()
	if #themes == 0 then
		print("theman: no global palettes found to compile yet")
		return
	end

	local matched = false
	for app_name, app in pairs(apps) do
		if app.tpl == tpl_slug then
			matched = true
			compile_all_themes_for_app(app_name, app, tpl_dest, themes)
		end
	end

	if not matched then
		io.stderr:write(string.format("theman: warning: no app in config uses tpl = '%s'\n", tpl_slug))
	end
end

--==========================================================
-- theman disown-tpl <tpl-name>
--==========================================================
function M.disown(tpl_name, apps)
	if not tpl_name or tpl_name == "" then
		io.stderr:write("theman: specify a template name to disown (e.g., hypr.lua)\n")
		os.exit(1)
	end

	-- Allow passing either "hypr.lua" or "hypr.lua.tpl"
	local tpl_slug = tpl_name:gsub("%.tpl$", "")
	local tpl_path = env.THEMAN_TEMPLATES .. "/" .. tpl_slug .. ".tpl"

	if not file_exists(tpl_path) then
		io.stderr:write(string.format("theman: template '%s' not found in %s\n", tpl_slug, env.THEMAN_TEMPLATES))
		os.exit(1)
	end

	os.remove(tpl_path)
	print(string.format("theman: disowned template '%s'", tpl_slug))

	-- Clean up compiled palette files & symlink for apps that used this template
	for app_name, app in pairs(apps) do
		if app.tpl == tpl_slug then
			local pattern = app.ext and ("*." .. app.ext) or "*"
			os.execute(string.format('rm -f "%s"/%s', app.dest.palette, pattern))
			if file_exists(app.dest.target) then
				os.remove(app.dest.target)
			end
			print(string.format("theman: [%s] cleaned compiled palettes & target symlink", app_name))
		end
	end
end

return M
