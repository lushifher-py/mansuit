local M = {}

M.HOME = assert(os.getenv("HOME"), "hOME env var not set")
M.DATA_HOME = os.getenv("XDG_DATA_HOME") or (M.HOME .. "/.local/share")
M.CONFIG_HOME = os.getenv("XDG_CONFIG_HOME") or (M.HOME .. "/.config")

--mansuit directories
M.MANSUIT_CONFIG = M.CONFIG_HOME .. "/mansuit"
M.MANSUIT_DATA = M.DATA_HOME .. "/mansuit"

--theman directories
M.THEMAN_DATA = M.MANSUIT_DATA .. "/theman"
M.THEMAN_PALETTES = M.THEMAN_DATA .. "/palette"
M.THEMAN_TEMPLATES = M.THEMAN_DATA .. "/templates"

--helper to load configs
function M.get_config(mantool, override_path)
	local path = override_path or M.MANSUIT_CONFIG .. "/" .. mantool .. ".lua"
	local ok, cfg = pcall(dofile, path)
	if not ok then
		error("Mansuit: failed to load the config at " .. path .. "\n")
	end
	return cfg
end

return M
