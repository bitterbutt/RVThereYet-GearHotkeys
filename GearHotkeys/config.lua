-- GearHotkeys configuration
-- Edit values below to customize keybinds and logging.
-- Valid key names mirror UE4SS `Key` enum names, e.g.: ONE, TWO, THREE, FOUR, FIVE, SIX, SEVEN, EIGHT, NINE, ZERO, Q, W, E, R, F1-F12, etc.

return {
    -- Verbose logging (true/false)
    verbose = false,

    -- Keybinds: specify key names as strings. Missing entries fall back to defaults.
    binds = {
        gear1 = "F1",
        gear2 = "F2",
        gear3 = "F3",
        gear4 = "F4",
        gear5 = "F5",
        reverse = "FOUR",
        neutral = "FIVE",
        shift_up = "LEFT_MOUSE_BUTTON",      -- Sequential shift up
        shift_down = "RIGHT_MOUSE_BUTTON",   -- Sequential shift down
    },
}
