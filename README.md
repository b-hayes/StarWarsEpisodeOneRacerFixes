# Star Wars Episode I Racer - Fixes

Fixes and config for the GOG/1999 PC release of Star Wars Episode I Racer.

## Contents

- `dinput.dll` - crash fix. The game crashes on launch when a controller is
  connected (DirectInput 1-7 device enumeration bug). This is the dinputto8
  wrapper, which translates the old DirectInput calls to DirectInput 8 and
  stops the crash. Drop it next to the game exe.
- `ideal_control.map` - the controller bindings described below.
- `setup.bat` - "Brad's Fix for SWE1 Racer". Copy it next to the game exe and
  run it. It installs the crash-fix dll, applies the controller config, shows
  current settings, and lets you pick resolution and refresh rate.

## Controller layout (DualSense / standard gamepad)

- Left stick: turn (horizontal) + pitch (vertical)
- Left trigger: pitch down
- Right trigger: throttle
- Face button (2): boost
- Also: brake, repair, slide, roll L/R, taunt (hat left), camera (hat up),
  look back (hat down)

### Why left trigger is pitch down

To reach boost you must first fill the thrust meter to its second (red) stage.
That only happens while holding Throttle AND Pitch Down together. Putting pitch
down on the left trigger lets you hold both triggers to charge the meter while
keeping your thumbs free to steer (left stick) and tap boost. So the nose can
be locked down for the charge without giving up turning or boost.

### Pitch axis split (POSITIVE / NEGATIVE)

Pitch on the left stick is bound as two directional half-axis binds, not one
flat axis:

    AXIS=Y FUNCTION=PITCH_UP   AXIS_RANGE=NEGATIVE
    AXIS=Y FUNCTION=PITCH_DOWN AXIS_RANGE=POSITIVE

A flat `FUNCTION=PITCH` axis always reports a value (center = 0), and that
value is authoritative, so it overrides the left-trigger pitch-down. Splitting
the axis means center = nothing, so the stick and the trigger can both drive
pitch without fighting. Swap POSITIVE/NEGATIVE if up/down feels reversed.

### Deadzone (0.25)

The left stick does both turn (X) and pitch (Y), so steering hard diagonally
bleeds a little pitch in. The deadzone is raised to 0.25 (from the default
0.15) so small Y movement during a turn is ignored. This lets you hold full
turning speed with the nose locked down (via the trigger) without the stick
adding stray pitch. The game only supports one global joystick deadzone, so it
applies to both axes.

## Manual install (without setup.bat)

1. Copy `dinput.dll` next to the game exe.
2. Copy `ideal_control.map` to
   `data\config\current\current_control.map`.

Note: the game rewrites `current_control.map` on launch (strips trailing
whitespace), which is normal.
