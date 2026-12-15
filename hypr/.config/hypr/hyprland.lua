-- hyprland.lua — the only config Hyprland 0.57+ reads (hyprlang support was removed).
-- hyprland.conf is kept for reference only; it is no longer loaded.
-- Check after editing: Hyprland --verify-config -c ~/.config/hypr/hyprland.lua

require("monitors")
require("workspaces")

-----------------------
---- MY PROGRAMS ----
-----------------------

local home = os.getenv("HOME")
local terminal = "kitty"
local browser = "helium-browser --disable-features=WaylandWpColorManagerV1"
local fileManager = "thunar"
local launcher = "walker"
local confDir = home .. "/.config"
local hyprDir = confDir .. "/hypr"

-------------------
---- AUTOSTART ----
-------------------

-- exec (runs on both start and config reload)
local function on_reload()
	hl.exec_cmd("xrdb -merge " .. home .. "/.Xresources")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface gtk-theme 'gruvbox-dark-gtk'")
	hl.exec_cmd("gsettings set org.gnome.desktop.interface color-scheme 'prefer-dark'")
end

-- exec-once (runs only on Hyprland startup)
hl.on("hyprland.start", function()
	hl.exec_cmd(confDir .. "/waybar/waybar_timer serve m:s")
	hl.exec_cmd("hyprpaper")
	hl.exec_cmd("hypridle")
	hl.exec_cmd("waybar")
	hl.exec_cmd("swaync")
	-- absolute path: Hyprland's PATH lacks ~/.local/bin, and a stale pre-Lua copy sits in /usr/bin
	hl.exec_cmd(home .. "/.local/bin/hyprland-autoname-workspaces")
	hl.exec_cmd("wlsunset -l 51.2 -L 8.1")
	hl.exec_cmd("ydotoold")
	hl.exec_cmd("nextcloud")
	-- systemd services (elephant, which launches apps for walker) need the session env, or
	-- Chromium/Electron apps fall back to XWayland. uwsm login: uwsm already exported ~/.config/uwsm/env,
	-- finalize adds WAYLAND_DISPLAY/DISPLAY. Plain login: push Hyprland's whole env, then restart elephant.
	-- elephant (walker's backend) runs as the systemd user service elephant.service
	-- (Restart=on-failure); never start it here too, or two copies watch the clipboard
	hl.exec_cmd(
		"if uwsm check is-active hyprland.desktop; then uwsm finalize; "
			.. "else dbus-update-activation-environment --systemd --all && systemctl --user restart elephant.service; fi"
	)
	hl.exec_cmd("walker --gapplication-service")
	hl.exec_cmd("swayosd-server")
	hl.exec_cmd("wl-paste --type text --watch cliphist store")
	hl.exec_cmd("wl-paste --type image --watch cliphist store")
	on_reload()
end)

hl.on("config.reloaded", function()
	on_reload()
end)

-------------------------------
---- ENVIRONMENT VARIABLES ----
-------------------------------

hl.env("XDG_CURRENT_DESKTOP", "Hyprland")
-- Everything else lives in ~/.config/uwsm/env and env-hyprland (one source of truth).
-- Under uwsm these are already set; on a plain Hyprland login this loads the same values.
for _, name in ipairs({ "env", "env-hyprland" }) do
	local f = io.open(confDir .. "/uwsm/" .. name, "r")
	if f then
		for line in f:lines() do
			local k, v = line:match("^%s*export%s+([%w_]+)=(.-)%s*$")
			if k then
				hl.env(k, (v:gsub('^"(.*)"$', "%1")))
			end
		end
		f:close()
	end
end

-- Workaround for the 0.57.0 regression on older Intel iGPUs: the new default
-- (true) advertises only no-alpha dmabuf formats, so kitty and other EGL apps
-- fail with "No EGLConfigs returned". Fixed upstream in hyprwm/Hyprland#16731
-- (merged 2026-10-31); remove this block once a release containing it lands.
hl.config({
	quirks = {
		skip_non_kms_dmabuf_formats = false,
	},
})

-----------------------
---- LOOK AND FEEL ----
-----------------------

hl.config({
	general = {
		gaps_in = 5,
		gaps_out = 10,

		border_size = 2,

		col = {
			active_border = "rgb(ebdbb2)",
			inactive_border = "rgb(282828)",
		},

		resize_on_border = true,
		extend_border_grab_area = 15,
		hover_icon_on_border = true,

		allow_tearing = false,
		layout = "dwindle",
	},

	decoration = {
		rounding = 10,

		active_opacity = 1.0,
		inactive_opacity = 1.0,

		blur = {
			enabled = true,
			size = 3,
			passes = 1,
			vibrancy = 0.1696,
		},

		glow = {
			enabled = false,
		},
	},

	animations = {
		enabled = true,
	},

	dwindle = {
		preserve_split = true,
		force_split = 2,
	},

	master = {
		new_status = "slave",
		drop_at_cursor = false,
	},

	misc = {
		force_default_wallpaper = 0,
		disable_hyprland_logo = true,
	},

	input = {
		kb_layout = "us,de",
		kb_variant = "",
		kb_model = "",
		kb_options = "grp:caps_toggle",
		kb_rules = "",

		numlock_by_default = true,
		follow_mouse = 1,
		sensitivity = 0,

		touchpad = {
			natural_scroll = true,
		},

		tablet = {
			output = "DP-1",
		},
	},

	xwayland = {
		force_zero_scaling = true,
	},
})

--------------------
---- ANIMATIONS ----
--------------------

hl.curve("myBezier", { type = "bezier", points = { { 0.05, 0.9 }, { 0.1, 1.05 } } })

hl.animation({ leaf = "windows", enabled = true, speed = 7, bezier = "myBezier" })
hl.animation({ leaf = "windowsOut", enabled = true, speed = 7, bezier = "default", style = "popin 80%" })
hl.animation({ leaf = "border", enabled = true, speed = 10, bezier = "default" })
hl.animation({ leaf = "borderangle", enabled = true, speed = 8, bezier = "default" })
hl.animation({ leaf = "fade", enabled = true, speed = 7, bezier = "default" })
hl.animation({ leaf = "workspaces", enabled = true, speed = 6, bezier = "default" })

---------------
---- INPUT ----
---------------

hl.gesture({
	fingers = 3,
	direction = "horizontal",
	action = "workspace",
})

hl.device({
	name = "tpps/2-ibm-trackpoint",
	sensitivity = -0.3,
})

---------------------
---- KEYBINDINGS ----
---------------------

local mainMod = "SUPER"
local Mod = "ALT"

-- Rofi cheat-sheet
hl.bind(mainMod .. " + A", hl.dsp.exec_cmd(hyprDir .. "/scripts/rofi_keybinds.sh"))

-- Applications
hl.bind(mainMod .. " + Return", hl.dsp.exec_cmd(terminal))
hl.bind(mainMod .. " + R", hl.dsp.exec_cmd(terminal .. " ranger"))
hl.bind(mainMod .. " + B", hl.dsp.exec_cmd(browser))
hl.bind(mainMod .. " + SHIFT + Return", hl.dsp.exec_cmd(fileManager))
hl.bind(mainMod .. " + T", hl.dsp.exec_cmd("normcap --clipboard-handler wlclipboard"))
hl.bind(mainMod .. " + O", hl.dsp.exec_cmd(home .. "/bin/latex-ocr"))
hl.bind(mainMod .. " + D", hl.dsp.exec_cmd(home .. "/bin/nerd-dictation-start-en"))
hl.bind(mainMod .. " + SHIFT + D", hl.dsp.exec_cmd(home .. "/bin/nerd-dictation-end"))
hl.bind(mainMod .. " + P", hl.dsp.exec_cmd('grim -g "$(slurp)" - | satty -f -'))
hl.bind(mainMod .. " + U", hl.dsp.exec_cmd(home .. "/bin/zipline-clipboard-uploader.sh"))
hl.bind(mainMod .. " + C", hl.dsp.exec_cmd("hyprpicker -a -f hex"))
hl.bind(mainMod .. " + SHIFT + N", hl.dsp.exec_cmd("swaync-client -t -sw"))

-- Launcher / Obsidian / emoji / clipboard
hl.bind(Mod .. " + Space", hl.dsp.exec_cmd(launcher))
hl.bind(mainMod .. " + Space", hl.dsp.exec_cmd(home .. "/bin/obsidian_daily_append"))
hl.bind(Mod .. " + SHIFT + Space", hl.dsp.exec_cmd("rofimoji"))
hl.bind(Mod .. " + SHIFT + V", hl.dsp.exec_cmd("cliphist list | rofi -dmenu | cliphist decode | wl-copy"))

-- Session / window management
hl.bind(mainMod .. " + SHIFT + X", hl.dsp.exec_cmd("archlinux-logout"))
hl.bind(mainMod .. " + Q", hl.dsp.window.close())
hl.bind(mainMod .. " + V", hl.dsp.window.float({ action = "toggle" }))
hl.bind(mainMod .. " + F", hl.dsp.window.fullscreen())
hl.bind(mainMod .. " + E", hl.dsp.layout("swapwithmaster"))
hl.bind(mainMod .. " + Tab", hl.dsp.window.cycle_next())

-- Waybar
hl.bind(mainMod .. " + SHIFT + P", hl.dsp.exec_cmd(confDir .. "/waybar/reload_waybar.sh"))
hl.bind(mainMod .. " + SHIFT + O", hl.dsp.exec_cmd(confDir .. "/waybar/reload_autoname-workspaces.sh"))

-- Lock
hl.bind(mainMod .. " + CTRL + SHIFT + L", hl.dsp.exec_cmd("hyprlock"))

-- Focus (vim-style)
hl.bind(mainMod .. " + H", hl.dsp.focus({ direction = "left" }))
hl.bind(mainMod .. " + L", hl.dsp.focus({ direction = "right" }))
hl.bind(mainMod .. " + K", hl.dsp.focus({ direction = "up" }))
hl.bind(mainMod .. " + J", hl.dsp.focus({ direction = "down" }))

-- Workspace navigation
hl.bind(mainMod .. " + SHIFT + L", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + SHIFT + H", hl.dsp.focus({ workspace = "e-1" }))

-- Switch / move to workspaces 1-10 (0 key = workspace 10)
for i = 1, 10 do
	local key = i % 10
	hl.bind(mainMod .. " + " .. key, hl.dsp.focus({ workspace = i }))
	hl.bind(mainMod .. " + SHIFT + " .. key, hl.dsp.window.move({ workspace = i }))
end

-- Workspace 11 (second monitor)
hl.bind(mainMod .. " + grave", hl.dsp.focus({ workspace = 11 }))
hl.bind(mainMod .. " + SHIFT + grave", hl.dsp.window.move({ workspace = 11 }))

-- Special workspaces
hl.bind(mainMod .. " + X", hl.dsp.workspace.toggle_special("ferdium"))
hl.bind(mainMod .. " + S", hl.dsp.workspace.toggle_special("spotify"))

-- Mouse workspace scroll
hl.bind(mainMod .. " + mouse_down", hl.dsp.focus({ workspace = "e+1" }))
hl.bind(mainMod .. " + mouse_up", hl.dsp.focus({ workspace = "e-1" }))

-- Mouse move / resize
hl.bind(mainMod .. " + mouse:272", hl.dsp.window.drag(), { mouse = true })
hl.bind(mainMod .. " + SHIFT + mouse:272", hl.dsp.window.resize(), { mouse = true })

-- Handy
hl.bind("CTRL + SPACE", hl.dsp.exec_cmd("pkill -SIGUSR2 handy"))

-- Media keys (locked + repeating)
hl.bind(
	"XF86AudioRaiseVolume",
	hl.dsp.exec_cmd("swayosd-client --output-volume raise"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioLowerVolume",
	hl.dsp.exec_cmd("swayosd-client --output-volume lower"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMute",
	hl.dsp.exec_cmd("swayosd-client --output-volume mute-toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86AudioMicMute",
	hl.dsp.exec_cmd("swayosd-client --input-volume mute-toggle"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86MonBrightnessUp",
	hl.dsp.exec_cmd("swayosd-client --brightness raise"),
	{ locked = true, repeating = true }
)
hl.bind(
	"XF86MonBrightnessDown",
	hl.dsp.exec_cmd("swayosd-client --brightness lower"),
	{ locked = true, repeating = true }
)

-- Playerctl (locked)
hl.bind("XF86AudioNext", hl.dsp.exec_cmd("playerctl next"), { locked = true })
hl.bind("XF86AudioPause", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPlay", hl.dsp.exec_cmd("playerctl play-pause"), { locked = true })
hl.bind("XF86AudioPrev", hl.dsp.exec_cmd("playerctl previous"), { locked = true })

-- Lid switch (locked)
hl.bind("switch:on:Lid Switch", hl.dsp.exec_cmd("systemctl suspend"), { locked = true })
hl.bind("switch:Lid Switch", hl.dsp.exec_cmd("hyprlock"), { locked = true })

--------------------------------
---- WINDOWS AND WORKSPACES ----
--------------------------------

-- Rule regexes must match the WHOLE class/title (verified on 0.57): "^", "$" and "( )" add
-- nothing, "^(vlc)" means exactly "vlc", and a substring like "obsidian" never matches.
-- Write ".*" where a prefix is meant, and "(?i)" for case-insensitive.

-- Special workspace assignments
hl.window_rule({ match = { class = "^([Ss]potify)" }, workspace = "special:spotify" })
hl.window_rule({ match = { class = "^([Ff]erdium)" }, workspace = "special:ferdium" })

-- Float rules
hl.window_rule({ match = { title = "^(ranger)$" }, float = true })
hl.window_rule({ match = { class = "^(org.pwmt.zathura)$" }, float = true })
hl.window_rule({ match = { title = "^(satty)$" }, float = true })
hl.window_rule({ match = { class = "^(Leafpad)$" }, float = true, center = true })
hl.window_rule({ match = { title = "^(DevTools)$" }, float = true })
hl.window_rule({ match = { class = "com.nextcloud.desktopclient.nextcloud" }, float = true })
hl.window_rule({ match = { class = [[md\.obsidian\.Obsidian]] }, focus_on_activate = true })

-- Workspace assignments
hl.window_rule({ match = { class = "^(brave-browser)$" }, workspace = "1" })
hl.window_rule({ match = { class = "^(helium)$" }, workspace = "1" })
hl.window_rule({ match = { class = "^(kitty)$" }, workspace = "2" })
hl.window_rule({ match = { class = "^(code)$" }, workspace = "6" })
-- main window only: the Settings popout should open where Obsidian is, not jump to 10
hl.window_rule({
	match = { class = [[md\.obsidian\.Obsidian]], title = [[negative:[Ss]ettings( - .*)?]] },
	workspace = "10",
})
hl.window_rule({ match = { title = "^(Chat)$" }, workspace = "4" })
hl.window_rule({ match = { title = "^(Claude)$" }, workspace = "4" })
hl.window_rule({ match = { title = "^(NotebookLM)$" }, workspace = "4" })
hl.window_rule({ match = { title = "^(Home Assistant)$" }, workspace = "5" })

-- Todoist (float + size + position)
hl.window_rule({ match = { title = "^(Todoist)$" }, float = true, size = "1200 800", move = "500 300" })

-- Misc float rules
hl.window_rule({ match = { title = "^(LaTeX OCR)$" }, float = true })
hl.window_rule({ match = { title = "^(Open Folder)$" }, float = true })
hl.window_rule({ match = { title = "(?i)bluetooth" }, float = true })
-- Bitwarden popup (Brave and Chromium-based builds)
hl.window_rule({ match = { class = "^(brave-nngceckbapebfimnlniiiahkandclblb-Default)" }, float = true })
hl.window_rule({ match = { class = "^(chrome-nngceckbapebfimnlniiiahkandclblb-Default)" }, float = true })
hl.window_rule({ match = { class = "^(org.ksnip.ksnip)" }, float = true })
hl.window_rule({ match = { class = "^(qalculate-gtk)" }, float = true })
hl.window_rule({ match = { class = "^(handy)$" }, float = true })

-- Zotero
hl.window_rule({
	name = "zotero-plugins",
	match = { class = "Zotero", title = "^(Plugins Manager)" },
	float = true,
})
hl.window_rule({ match = { class = "[Tt]hunar" }, float = true })
hl.window_rule({ match = { class = "^(vlc)" }, float = true })
hl.window_rule({ match = { class = "^(feh)" }, float = true, center = true })
hl.window_rule({ match = { class = "^(xdg-desktop-portal-gtk)" }, float = true })
hl.window_rule({ match = { class = "^(Matplotlib)" }, float = true, center = true })
hl.window_rule({ match = { title = "^(Zotero Settings)" }, float = true })
hl.window_rule({ match = { class = "^(Zotero)$" }, confine_pointer = true })
-- Obsidian 1.15 opens Settings as its own window ("Settings - <vault> - Obsidian <ver>").
-- Rule regexes must match the WHOLE string, so the title pattern has to cover the suffix.
hl.window_rule({
	name = "obsidian-settings",
	match = { class = [[^md\.obsidian\.Obsidian$]], title = [[^[Ss]ettings( - .*)?$]] },
	float = true,
})
hl.window_rule({
	name = "obsidian-community-plugins",
	match = { class = [[^md\.obsidian\.Obsidian$]], title = [[^[Cc]ommunity plugins( - .*)?$]] },
	float = true,
})

-- Suppress maximize requests from all apps
hl.window_rule({
	name = "suppress-maximize",
	match = { class = ".*" },
	suppress_event = "maximize",
})

-- Layer rules
hl.layer_rule({ match = { namespace = "swaync-control-center" }, blur = true, ignore_alpha = 0.5 })
hl.layer_rule({ match = { namespace = "swaync-notification-window" }, blur = true, ignore_alpha = 0.5 })
