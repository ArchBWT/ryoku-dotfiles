-- --- hypr/user.lua --------------------------------------------------------
-- Your Hyprland overrides, in Ryoku's `hl` Lua API. Loaded LAST, so anything
-- here wins over Ryoku's defaults and over Ryoku Settings. Updates never touch
-- it. Reach for it only for raw config the GUI does not expose.
--
-- --- who owns what --------------------------------------------------------
--   Ryoku defaults   the base modules           replaced by updates   don't edit
--   Ryoku Settings   settings*.lua, rebinds.lua the GUI writes these edit in-app
--   you              this file (edit it here); whole-file forks in user_edits  yours
--
-- --- take over a whole module ---------------------------------------------
-- Copy it into the overlay at the same path and edit there, e.g.
--   ~/.config/ryoku/user_edits/hypr/modules/binds.lua
-- You then own that file: `ryoku doctor` warns when an update changes the
-- original, and `ryoku reset hypr/modules/binds.lua` hands it back.
--
-- --- examples -------------------------------------------------------------
-- hl.bind("SUPER + SHIFT + T", hl.dsp.exec_cmd("kitty"))
-- hl.window_rule({ name = "float-mpv", match = { class = "mpv" }, float = true })
-- hl.config({ general = { border_size = 3 } })

-- Steam/Proton: tear-free presentation, with adaptive refresh in fullscreen.
-- Samsung LU28R55 on DP-1 advertises VRR at 3840x2160@60 Hz.
-- Keep this in the user override: Ryoku's base enables immediate tearing.
hl.config({
    general = { allow_tearing = false },
    misc = { vrr = 2 },
    render = { direct_scanout = 2 }, -- bypass compositor for fullscreen games (lower latency)
    debug = { overlay = false, vfr = false }, -- keep overlay off and render constant 60 FPS (disable VFR)
})

-- Restore NVIDIA's VRR permission for newly launched OpenGL games; the
-- compositor still limits adaptive refresh to fullscreen applications.
hl.env("__GL_GSYNC_ALLOWED", "1")
hl.env("__GL_VRR_ALLOWED", "1")

-- Global gaming performance (applies to all Steam/Proton/Vulkan/OpenGL games, no visual loss)
hl.env("__GL_SHADER_DISK_CACHE", "1")
hl.env("__GL_SHADER_DISK_CACHE_SKIP_CLEANUP", "1")
hl.env("__GL_SHADER_DISK_CACHE_SIZE", "10737418240") -- 10 GB persistent NVIDIA shader cache
hl.env("PROTON_ENABLE_NVAPI", "1")
hl.env("PROTON_USE_NTSYNC", "1")
hl.env("DXVK_STATE_CACHE", "1")
hl.env("DXVK_LOG_LEVEL", "none")
hl.env("VKD3D_DEBUG", "none")

-- Force-kill the active window (SIGKILL), even when a fullscreen game grabs shortcuts.
hl.bind("SUPER + SHIFT + Q", hl.dsp.window.kill(), { dont_inhibit = true })

-- Mark Steam/Proton games (including non-Steam shortcuts like GTA VCS) as game content
-- so Hyprland enables direct scanout (render.direct_scanout = 2) and strips desktop chrome.
hl.window_rule({
    name         = "proton-games-direct-scanout",
    match        = { class = "^(steam_app_.*|gta_vcs\\.exe)$" },
    content      = "game",
    no_blur      = true,
    no_shadow    = true,
    opaque       = true,
    idle_inhibit = "fullscreen",
})
