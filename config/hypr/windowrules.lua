hl.window_rule({
	name = "suppress-maximize-events",
	match = { class = ".*" },
	suppress_event = "maximize",
})

hl.window_rule({ match = { class = "^io.github.tanaybhomia.Whisp$" }, float = true, size = "800 500", center = true })
hl.window_rule({ match = { class = "^vlc$" }, float = true })
hl.window_rule({ match = { class = "^org.gnome.Loupe$" }, float = true, size = "1200 800", center = true })
hl.window_rule({ match = { class = "^org.pulseaudio.pavucontrol$" }, float = true, size = "920 450", center = true })
hl.window_rule({ match = { class = "^blueman-manager$" }, float = true, size = "700 600", center = true })
hl.window_rule({ match = { class = "^org.gnome.Calculator$" }, float = true, size = "920 450", center = true })
hl.window_rule({ match = { class = "^kitty-floating$" }, float = true, size = "1000 600", center = true })
hl.window_rule({ match = { class = "^xdg-desktop-portal-gtk$" }, float = true, size = "900 600", center = true })
hl.window_rule({
	match = { title = "^Open File|Save As|Save File|.*wants to open.*|.*wants to save.*$" },
	float = true,
	size = "900 600",
	center = true,
})

hl.window_rule({
	match = { class = "^steam$", title = "^Friends List.*$|^Lista de amigos.*$" },
	float = true,
	size = "420 750",
	center = true,
	rounding = 16,
})
hl.window_rule({
	match = { class = "^steam$", title = "^Steam Settings$|^Parámetros.*$|^Settings$" },
	float = true,
	size = "950 680",
	center = true,
	rounding = 16,
})
hl.window_rule({ match = { class = "^steam$", title = "^notificationtoasts_.*$" }, float = true, rounding = 16 })
hl.window_rule({ match = { class = "^steam$", title = "^$" }, rounding = 16 })
hl.window_rule({
	match = { class = "^steam$", title = "^Steam - News$|^Special Offers$|^CD key.*$|^Steam Guard.*$" },
	float = true,
	center = true,
	rounding = 16,
})

hl.window_rule({ match = { title = "^Select a File|Choose wallpaper|Open Folder|Library|File Upload$" }, float = true })
hl.window_rule({ match = { title = "^Minflair Settings$" }, float = true, size = "1200 750", center = true })
hl.window_rule({ match = { title = "^Minflair Keybinds Cheat Sheet$" }, float = true, size = "1100 700", center = true })
hl.window_rule({ match = { title = "^Minflair Package Manager" }, float = true, size = "1300 800", center = true })
hl.window_rule({ match = { title = "^Minflair Deployment$" }, float = true, center = true })
hl.window_rule({ match = { title = "^Minflair Pomodoro" }, float = true, size = "1100 700", center = true })

-- The master switch is shared by windows, layer surfaces and popups.
-- Legacy preferences omit the flag and keep normal window blur.
if MinflairWindowBlur == false then
	hl.window_rule({ match = { class = ".*" }, no_blur = true })
	hl.config({ decoration = { blur = { special = false } }, group = { groupbar = { blur = false } } })
end

-- Only surfaces with a nonempty ext-background-effect region request blur.
hl.layer_rule({
	match = { namespace = "^(quickshell|minflair-bar)$" },
	xray = false,
	ignore_alpha = 0.45,
	animation = "off",
})

-- Only the collapsed bar and frame occupy reserved space. Quickshell
-- releases the cached background before expanding over application windows.
MinflairBarCache = hl.layer_rule({
	name = "minflair-bar-cache",
	match = { namespace = "^minflair-bar$" },
	enabled = false,
	xray = true,
})
