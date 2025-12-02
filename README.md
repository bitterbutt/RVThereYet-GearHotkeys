# RV There Yet? – Gear Hotkeys (UE4SS Mod)

A lightweight UE4SS mod that adds quick-access hotkeys for RV There Yet gear functions. It reads a simple config, binds keys, and executes gear actions in-game via UE4SS scripting.

## Features

- **Hotkey bindings:** Map keyboard keys to gear actions.
- **Simple config:** Toggle features and customize keys in one file.
- **Non-invasive:** Runs entirely as a UE4SS mod without touching game files.

## Requirements

- **[UE4SS](https://github.com/UE4SS-RE/RE-UE4SS/releases):** Installed and working with your game build.

## Installation

- Copy the `GearHotkeys` folder into your UE4SS `Mods` directory.
- Ensure the folder structure matches:
  - [GearHotkeys/config.lua](GearHotkeys/config.lua)
  - [GearHotkeys/scripts/main.lua](GearHotkeys/scripts/main.lua)
- Add `GearHotkeys : 1` to your UE4SS `Mods.txt`.
- Launch the game with UE4SS enabled; the mod auto-loads.

## Configuration

- All settings live in [GearHotkeys/config.lua](GearHotkeys/config.lua).
- Typical options include enabling the mod and selecting key codes for each gear action.
- After editing, restart the game to apply changes.

## How It Works

- The entry script [GearHotkeys/scripts/main.lua](GearHotkeys/scripts/main.lua) is loaded by UE4SS.
- It reads values from the config and registers hotkey listeners.
- When a key is pressed, the script invokes the corresponding gear function.

## Usage

- Start the game with UE4SS.
- Use your configured keys to trigger gear actions while holding down the clutch.
- If a key does nothing, confirm it’s enabled and not conflicting with game/default bindings.

## Troubleshooting

- **Mod not loading:** Verify UE4SS is installed and that `GearHotkeys` is inside the correct `Mods` folder.
- **Hotkeys not working:** Check [GearHotkeys/config.lua](GearHotkeys/config.lua) for correct key values; avoid conflicts with existing game binds.
- **Errors in console:** Review UE4SS logs; fix any typos in the config.

## Development Notes

- Scripts are plain Lua for UE4SS.
- Update logic in [GearHotkeys/scripts/main.lua](GearHotkeys/scripts/main.lua); adjust settings in [GearHotkeys/config.lua](GearHotkeys/config.lua).

## Credits & License

- Created by bitter.
- This mod is provided as-is for personal use.
- May update functionality based on game updates or user feedback.
- Feel free to modify and share, but please credit the original author.
