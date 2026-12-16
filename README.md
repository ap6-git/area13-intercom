# Area13 Intercom

A Garry's Mod intercom addon made specifically for **`rp_armed_containment_area13_v3`**.

> [!IMPORTANT]
> **`gmsv_pcmstream` is optional. You do not need it to use this addon.** Without the binary module, the addon still plays its scheduled, prerecorded voice lines around the facility. Install `gmsv_pcmstream` only if you also want the live player-operated intercoms, including the dedicated D-Block intercoms.

## Features

- Plays weighted, prerecorded announcements from the map's speaker locations.
- Chooses speaker positions dynamically so announcements play from speakers near each listener.
- Provides player-operated live intercoms when `gmsv_pcmstream` is installed.
- Separates live intercom broadcasts into **D-Block** and **Facility** regions. D-Block uses its own speaker positions; Facility uses the facility-wide speaker positions.
- Includes configurable opening and closing sounds for live broadcasts.

The addon checks the current map name for `area13_v3` before initializing. It is designed around the speaker entities and coordinates in `rp_armed_containment_area13_v3` and is not intended as a general-purpose intercom system for other maps.

## Installation

1. Place the `area13-intercom` folder in your Garry's Mod server's `garrysmod/addons/` directory.
2. Make sure the folder structure is not nested an extra level. The addon folder should contain the `lua/` and `sound/` folders directly.
3. Start or change the server to **`rp_armed_containment_area13_v3`**.

That's all that is needed for the prerecorded announcements. They start automatically after the map initializes. No binary module is needed for this basic functionality.

## Optional: Enable live intercoms with `gmsv_pcmstream`

Live intercom functionality requires the **server-side** `gmsv_pcmstream` binary. The prerecorded announcement system does not.

### 1. Check the server's operating system and architecture

Run this command in the **dedicated server console**:

```lua
lua_run print("jit.os:", jit.os, "jit.arch:", jit.arch)
```

Use both values when choosing a download. Do not choose a build based only on the computer you play the game from; the binary must match the machine and architecture running the Garry's Mod server.

Common values are:

| `jit.os` | `jit.arch` | Build to download |
| --- | --- | --- |
| `Windows` | `x86` | Windows 32-bit |
| `Windows` | `x64` | Windows 64-bit |
| `Linux` | `x86` | Linux 32-bit |
| `Linux` | `x64` | Linux 64-bit |

### 2. Download the matching binary

Get `gmsv_pcmstream` from the project repository:

- [gmsv_pcmstream on GitHub](https://github.com/ap6-git/gmsv_pcmstream)
- [Pre-compiled binaries (GitHub tags)](https://github.com/ap6-git/gmsv_pcmstream/tags)

The tags include pre-compiled Windows and Linux binaries for both 32-bit and 64-bit servers. Download the binary that matches **both** `jit.os` and `jit.arch` from the previous step.

### 3. Install it on the server

Copy the downloaded module into:

```text
garrysmod/lua/bin/
```

Create the `bin` directory if it does not already exist. Keep the module's `gmsv_pcmstream` filename and platform suffix as provided. The addon looks for a file matching `gmsv_pcmstream*.dll` in this directory and loads the module with `require("pcmstream")`.

**This is a server installation.** The binary belongs in the server's `garrysmod/lua/bin/` folder, not in a player's client folder.

### 4. Restart and verify

Restart the server or change the map back to `rp_armed_containment_area13_v3`. When the module is found and loaded, the server console should print:

```text
[A13] Initialized PCMStream Module!
```

The live intercom entities are then created by the addon. Players can use an intercom with the normal **Use** key to start broadcasting; using it again stops their broadcast. Intercoms are divided between the D-Block and Facility regions.

If the module fails to load, double-check the server's `jit.os` and `jit.arch`, and make sure the binary in `lua/bin/` is the matching build. The prerecorded announcements will still work without it.

## Adding your own announcement lines

Prerecorded announcements are stored in:

```text
sound/a13_intercom/
```

The list of lines and their playback weights is in:

```text
lua/autorun/server/area13_intercom.lua
```

To add a line:

1. Create your announcement as a `.wav` file. For example, `containment_warning.wav`.
2. Put it in `sound/a13_intercom/`.
3. Open `lua/autorun/server/area13_intercom.lua` and add its filename to `A13.Intercom.Lines`:

```lua
A13.Intercom.Lines = {
    ['containment_1.wav'] = 1,
    ['general_1.wav'] = 1,
    ['containment_warning.wav'] = 2,
}
```

Use the filename only; **do not** include `sound/` or `a13_intercom/` in the table key. The addon builds the sound path automatically.

### Understanding announcement weights

The number assigned to a line is its relative chance of being selected:

- `1` is a normal weight.
- `2` gives the line twice the weight of a line set to `1`.
- `0.1` makes a line much less common.
- `0` (or a negative value) disables the line from selection.

Weights are relative to the other positive weights in the table. You can change the existing values to make particular announcements more or less common.

### Changing the announcement interval

In the same server file, these settings control the delay between prerecorded announcements, in seconds:

```lua
A13.Intercom.TimeMin = 60
A13.Intercom.TimeMax = 230
```

For example, setting them to `120` and `300` makes the addon choose a delay between two and five minutes. The default is between 60 and 230 seconds.

## Customizing the intercom opening and closing sounds

Two additional files are used by the live intercom entities:

- `sound/a13_intercom/intro.wav` — plays when a player starts transmitting.
- `sound/a13_intercom/outro.wav` — plays when a player stops transmitting.

Replace these files with your own opening and closing sounds, keeping the exact filenames and folder location. These are separate from the scheduled announcement lines above; add a new `.wav` file to `A13.Intercom.Lines` when you want it to be selected as a prerecorded facility announcement.

## Configuration reference

Most day-to-day configuration is in `lua/autorun/server/area13_intercom.lua`:

| Setting | Purpose |
| --- | --- |
| `A13.Intercom.TimeMin` | Minimum delay between prerecorded announcements, in seconds. |
| `A13.Intercom.TimeMax` | Maximum delay between prerecorded announcements, in seconds. |
| `A13.Intercom.Lines` | Announcement filenames and their relative selection weights. |
| `A13.Intercom.EntNames` | Map entity names used to find the facility's announcement speaker positions. |
| `A13.Intercom.EntLocations` | Positions, angles, and regions used when spawning the live intercom entities. |

The D-Block and Facility speaker regions are configured in the client and server Lua files. Their positions are specific to `rp_armed_containment_area13_v3` and should only be changed when adapting the addon to a modified version of the map.

## Links

- [Area13 Intercom source repository](https://github.com/ap6-git/area13-intercom)
- [gmsv_pcmstream source repository](https://github.com/ap6-git/gmsv_pcmstream)
- [gmsv_pcmstream pre-compiled binaries](https://github.com/ap6-git/gmsv_pcmstream/tags)
