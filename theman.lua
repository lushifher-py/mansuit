#!/usr/bin/env lua

local home = os.getenv("HOME")
local config_path = home .. "/.config/theman/config.lua"

-- helper functions
local function die(msg)
	io.stderr:write("theman: " .. msg .. "\n")
	os.exit(1)
end

local function file_exists(path)
	local f = io.open(path, "r")
	if f then
		f:close()
		return true
	end
	return false
end

-- load config
local ok, cfg = pcall(dofile, config_path)
if not ok or type(cfg) ~= "table" or type(cfg.themes) ~= "table" or type(cfg.apps) ~= "table" then
	die("failed to load valid config at " .. config_path)
end

local themes = cfg.themes
local apps = cfg.apps

local theme = arg[1]

--==============================
--help function
--==============================
if not theme or theme == "-h" or theme == "--help" then
	print("usage: theman <theme-name> | list")
	os.exit(0)
end

--====================================
--lists
--====================================
if theme == "list" then
	for _, name in ipairs(themes) do
		print(name)
	end
	os.exit(0)
end

--=======================================
--theme switcher
--=======================================
local valid = false
for _, name in ipairs(themes) do
	if name == theme then
		valid = true
		break
	end
end

if not valid then
	die("unknown theme '" .. theme .. "' (run 'theman list' to see available themes)")
end

-- dry load
for name, app in pairs(apps) do
	local target = app.palette .. "/" .. theme .. app.ext

	if not file_exists(target) then
		io.stderr:write(string.format("theman: [%s] palette '%s' not found, skipping\n", name, target))
	else
		local dry_load_sig = string.format('ln -sf "%s" "%s"', target, app.default)
		os.execute(dry_load_sig)

		--reload signal

		if app.signal then
			local proc = app.process or name
			local sig_cmd = string.format('pkill -%s -x "%s" >/dev/null 2>&1', app.signal, proc)
			os.execute(sig_cmd)
		elseif app.cmd then
			os.execute(app.cmd .. " >/dev/null 2>&1")
		end

		print(string.format("theman: [%s] -> %s", name, theme))
	end
end
