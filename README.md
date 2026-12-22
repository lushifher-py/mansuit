# about
This is a simple suit of utilities for, auto loading themes. As of now it only comprises of a single 
utility called **theman**, but at least two other utilities will be created, **barman** and **wallman**.

# Installation
Install via git clone or copy the specific theman file.

# Theman
Short for theme manager, this utility provides a way to autochange the theme of apps, as of now it doesn't
support GTK or QT apps. Theman has to be configured about global themes and apps it is supposed to be changed, like this

```
local home = os.getenv("HOME")

return {
	themes = {
		"gruvbox",
		"tokyonight",
	},
	apps = {
		nvim = {
			palette = home .. "/.config/nvim/lua/themes/palettes",
			default = home .. "/.config/nvim/lua/themes/default.lua",
			ext = ".lua",
			process = "nvim",
			signal = "USR1",
		},
	},
}
```

## protocol
Some parts of the above configuration may looks sensible but palette 
or default are not. Basically any app linking to theman must follow the
protocol, it must source its color functionality from some 
default.<ext> file where <ext> is some extension.

Additionally the app must also have a "palette" folder, basically a 
collection of color schemes for the given app, the default file is a 
symlink to some file in "palette" folder.

When used via cli (or linked to wofi) it will first check if asked theme
exists globally (the themes list), if yes then it will dry reload every file,
i.e change the symlink to point <given-name><ext>. After that it will true
reload basically it will send a **signal** to that app (specified in apps.signal),
send *SIGUSR1* or *SIGUSR2* for apps that don't auto reload, for applications
like hyprland which can auto-reload themselves, one doesn't need to specify 
process or signal. For different apps refer to there docs.

## usage 
You can use the CLI. To list available themes,
```
theman list
```
To change the theme,
```
theman <theme-name>
```
It is advised to link these commands to wofi or rofi.

# TODOS
add barman (for switching waybar themes)
add wallman (wallpaper switcher)
