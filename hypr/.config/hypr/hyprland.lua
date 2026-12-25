-- Hyprland loads this file when it is started without a config, and it prefers
-- it over hyprland.conf. HyDE loads it too, last, as the override layer below.
-- The block keeps the two apart: hyde.lua sets `hyde` on its first line, so it
-- runs only when this file is the entry point and HyDE has not been loaded.
-- Removing it leaves a session with a cursor and nothing else.
if not hyde then
	local share = os.getenv("XDG_DATA_HOME") or (os.getenv("HOME") .. "/.local/share")
	local entry = share .. "/hypr/hyde.lua"
	local handle = io.open(entry, "r")
	if not handle then
		error("HyDE is not installed at " .. entry .. ". Run install.sh -r, or point Hyprland at your own config.")
	end
	handle:close()
	dofile(entry)
end

-- Your Hyprland configuration. HyDE never overwrites this file.
--
-- It loads after HyDE's own binds, so settings here take precedence. Replacing
-- a bind needs more than that: see below. HyDE's defaults live in
-- ~/.local/share/hypr/lua/ and are overwritten on every update, so edits there
-- do not survive.
--
-- Adding a keybind:
--
--     hl.bind("SUPER + SPACE", hl.dsp.exec_cmd(hyde.sh.gamelauncher()), {
--         description = "[Utilities] game launcher",
--     })
--
-- Replacing one of HyDE's: bind the same combination again and yours takes
-- over, but copy its flags across as well. A bind counts as the same one only
-- when its flags match, and `description` is not a flag — miss one and both
-- binds stay live on that combination. Copy the whole options table from
-- ~/.local/share/hypr/lua/key_binds.lua and change only what you need:
--
--     hl.bind("F9", hl.dsp.exec_cmd(hyde.sh.volumecontrol("-o", "m")), {
--         locked = true,
--         description = "[Hardware Controls|Audio] un/mute output",
--     })
--
-- Press SUPER + / to see what is actually loaded, your own binds included.
-- The full reference is KEYBINDINGS.md in the HyDE repository.
--
-- Other Lua files next to this one can be pulled in with require("name").

hl.config({
    input = {
        natural_scroll = false,
        accel_profile = "flat",
    },
})

-- Readability: HyDE's defaults make windows 10% (focused) and 25% (unfocused)
-- see-through. Over a bright wallpaper that tints terminals and washes out grey
-- text. Keep a little glass, but not enough to hurt contrast.
-- (Defaults were 0.90 and 0.75. Backup of this file: hyprland.lua.bak-opacity)
hl.config({
    decoration = {
        active_opacity = 0.97,
        inactive_opacity = 0.93,
    },
})

hl.monitor({ output = "eDP-1", mode = "2560x1600@60", position = "0x0", scale = 1.6, bitdepth = 10 })
hl.monitor({ output = "HDMI-A-1", mode = "1920x1080@60", position = "auto-left", scale = 1 })

-- Samsung gets workspace 1 by default, laptop gets workspace 2
hl.workspace_rule({ workspace = "1", monitor = "HDMI-A-1", default = true })
hl.workspace_rule({ workspace = "2", monitor = "eDP-1", default = true })

-- 3-finger horizontal swipe switches workspaces (the old hyprlang line was
-- `gesture = 3, horizontal, workspace`, which HyDE's Lua defaults comment out)
hl.gesture({
    fingers = 3,
    direction = "horizontal",
    action = "workspace",
})

-- Auto HDR (new in 0.57) switched the screen to HDR/wide colour on every
-- fullscreen video, which reset the display (2 s black screen). Keep it off.
hl.config({
    render = {
        cm_auto_hdr = 0,
    },
})

-- SUPER+V: centred clipboard menu (HyDE's cursor-placed one opens off-screen)
hl.bind(hyde.config.modifiers.main .. " + V", hl.dsp.exec_cmd(os.getenv("HOME") .. "/.local/bin/clip-menu"), {
    description = "[Launcher|Rofi menus] clipboard",
})
