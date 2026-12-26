# Star Wars Episode I Racer - Fixes

Fixes and controller configs for the GOG/1999 PC release of Star Wars
Episode I Racer.

## Download

[Download the latest release](https://github.com/b-hayes/StarWarsEpisodeOneRacerFixes/releases/latest)

Extract the `SWE1Racer-Fix` folder's contents next to `SWEP1RCR.EXE` in your
game folder, then run `setup.bat`.

## Contents

- `dinput.dll` - crash fix. The game crashes on launch when a controller is
  connected (DirectInput 1-7 device enumeration bug). It translates the
  old DirectInput calls to DirectInput 8, which stops the crash. Drop it next to
  the game exe. This is
  [dinputto8 v1.2.130.0](https://github.com/elishacloud/dinputto8/releases/tag/v1.2.130.0)
  by Elisha Riedlinger, unmodified.
- `ddraw_4k.dll` - 4K fix. The game only remembers 64 display modes, and modern
  systems report more than that, so 4K never makes the list. This hides the
  modes the game does not use. `setup.bat` installs it as `ddraw.dll` and keeps
  the game's own file as `ddraw_orig.dll`. If Steam's "verify files" puts the
  original back, run `setup.bat` again. Source and build command are in
  `ddraw-fix/`.
- `config1_control.map` / `config2_control.map` - the two controller schemes
  below.
- `setup.bat` - "Brad's Fix for SWE1 Racer". Copy it next to the game exe and
  run it. It confirms the crash-fix dll, lets you pick a controller config,
  shows current settings, and lets you set resolution and compatibility flags.

## Controller schemes (DualSense / standard gamepad)

### Config 1

- Left stick: steer (horizontal) + pitch (vertical)
- Left trigger: pitch down (analog - ease off to level out)
- Right trigger: throttle
- Face button: boost
- Also: brake, repair, slide, roll L/R, taunt, camera, look back

### Config 2

- Left stick: steer only
- Right stick: pitch (vertical) + roll (horizontal)
- Left trigger: boost
- Right trigger: throttle
- Also: brake, repair, slide, taunt, camera, look back

## Config notes

### Axis splits (POSITIVE / NEGATIVE)

Pitch and roll on a stick are bound as two directional half-axis binds, not one
flat axis, e.g.:

    AXIS=Y FUNCTION=PITCH_UP   AXIS_RANGE=NEGATIVE
    AXIS=Y FUNCTION=PITCH_DOWN AXIS_RANGE=POSITIVE

A flat `FUNCTION=PITCH` axis always reports a value (center = 0) and that value
is authoritative, so it overrides any other input mapped to the same function
(like a trigger). Splitting the axis means center = nothing, so a stick and a
trigger can both drive pitch without fighting. To invert a stick axis, add a
`FLIP_AXIS` line for that axis (swapping POSITIVE/NEGATIVE does not invert it;
the engine fixes each function's direction).

### Deadzone (0.25)

In Config 1 the left stick does both steer and pitch, so hard diagonal steering
can bleed in some pitch. The deadzone is raised to 0.25 (default is 0.15) to
ignore small off-axis movement. The game only supports one global joystick
deadzone, so it applies to both axes.

## Steam

To open the setup menu when you press Play, right-click the game in Steam >
Properties > General > Launch Options, and enter:

```
"<game folder>\setup.bat" %command%
```

Replace `<game folder>` with the full path to your game folder.
