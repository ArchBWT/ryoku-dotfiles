-- hand-pinned displays, see monitors_user.lua.example. pins here win.

-- Pin primary 4K monitor so ryoku-monitor's highrr hotplug does not drop it to 1024x768@75
hl.monitor({ output = "DP-1", mode = "3840x2160@60.00", position = "0x0", scale = 1.3333, cm = "srgb", bitdepth = 8, sdrbrightness = 1, supports_hdr = -1 })

-- Lenovo TB-8703X virtual 2nd monitor (bottom-right of DP-1 2880x1620 logical)
hl.monitor({ output = "TABLET", mode = "1920x1200@60", position = "2880x820", scale = 1.5 })

