# Plan: get the Steam copy running at 4K

Goal: the Steam copy launches without crashing at 3840x2160, and 4K shows up in
the game's own display settings window. No exe editing.

## The loop

This machine has a 4K display, so test on it directly.

1. Install the files from this branch in the Steam game folder, next to
   `SWEP1RCR.EXE`.
2. Set 4K with `setup.bat` > Settings, then launch the Steam copy.
3. If it crashes, read the newest `SWEP1RCR.EXE.*.dmp` in
   `%LOCALAPPDATA%\CrashDumps` and the Application Error event (ID 1000).
   Check the addresses below.
4. Fix, then launch again. Keep going until the crashing stops.
5. Confirm it is really running at 4K from the game's memory or by eye. The
   registry value alone proves nothing.

Launch it once before changing anything, to see if this machine crashes too.

## What we know

- Crash: `0xc0000005` at `SWEP1RCR.EXE+0x90ed6`, on launch. All 4 Steam dumps
  that were read are identical.
- At startup the game asks DirectDraw for display modes and stores at most 64.
- The test PC reports 81 modes: every size in 8, 16 and 32bpp. The list fills up
  at 1920x1200, so 4K never gets in.
- When the saved size is not in the list, the game uses entry 0, which was
  640x480 8bpp. It then crashes drawing to a null surface.
- The GOG copy ran at a real 3840x2160 16bpp. Its list had 28 modes, all 16bpp.
- The display settings window (`SWEP1RCR.EXE -v`) only shows the 16bpp modes
  from the same list, so it also stops at 1920x1200.
- The Steam exe is encrypted on disk (SteamStub), so it cannot be patched as a
  file. The GOG exe has the same build timestamp and is not encrypted, so use it
  to look up addresses.

| Address | What it is |
|---|---|
| `0x488f50` | mode enumeration callback, 64 limit at `0x488f59` |
| `0x488cdd` | `IDirectDraw4::EnumDisplayModes` call (vtable `+0x20`) |
| `0x52d44c` | number of modes stored |
| `0x5295f8` | mode array, `0x50` bytes each: width `+4`, height `+8`, bpp `+0x1c` |
| `0x4eb504`, `0x4eb508`, `0x4eb51c` | width, height, bpp in use |
| `0x4243c0` | looks up the saved size, returns 0 if missing |

## Ruled out

- Controller and `dinput.dll`: not the old crash, which was in `ntdll`.
- Adding GOG's extra compat flags (`RUNASADMIN 16BITCOLOR`) to the Steam copy:
  they loaded, same crash.
- Swapping `ddraw.dll`: the GOG and Steam files differ, but both report the same
  81 modes in a small test program.

## Not known

- Why the GOG copy was given 16bpp modes only.
- Whether the GOG copy still works. The Steam copy has since changed the shared
  registry key, including `Install Path`.
- Whether 1080p works on Steam. It was reported as crashing, but no dump was seen
  with 1080p saved. `setup.bat` may not have saved it, so check that too.

## Fix to try

A small 32-bit DLL in front of the game's `ddraw.dll` that only passes on 16bpp
modes.

- The game imports `DirectDrawCreate` and `DirectDrawEnumerateA` from
  `DDRAW.dll`.
- Rename the game's `ddraw.dll`, put ours in its place, and forward to the
  renamed one.
- Wrap `EnumDisplayModes` on the `IDirectDraw4` interface. Skip any mode where
  `ddpfPixelFormat.dwRGBBitCount` is not 16.
- Do not commit the game's own `ddraw.dll` to this repo.
- Steam's "verify files" will put the original back.

## State of this branch

- `setup.bat`: Play / Settings menu, one admin prompt when saving, fixed current
  settings readout. The real admin save has not been confirmed working.
- `config1_control.map`: pitch and roll added to the right stick. Not confirmed
  in game.
- Steam launch option, so Play opens the menu:
  `"<game folder>\setup.bat" %command%`

## Result

Tested on a second PC (4K display, GTX 1660 Ti, Steam copy).

- Without the fix: 64 modes stored, 4K missing, and the game fell back to
  640x480 8bpp. It did not crash on this PC.
- With the fix: 25 modes stored, all 16bpp, and the game ran at 3840x2160 16bpp
  (read from its memory). It got through the menus and into a race with no
  crash, including with a controller connected.
- `setup.bat` quit at startup in the default Steam folder, because an unquoted
  path containing `(x86)` closed an `if` block. Fixed.
- Not retested on the PC that crashed.

## Before merging

- [x] Steam copy launches repeatedly at 4K with no crash
- [ ] 4K is listed in the display settings window
- [ ] GOG copy still runs at 4K
- [x] `setup.bat` installs the DLL
- [ ] Config 1 right stick tested, then added to the README and `setup.bat` menu
- [ ] Release v1.0 offers 4K without this fix, so publish a new release
- [ ] Delete this file
