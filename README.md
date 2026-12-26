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

## Manual install (without setup.bat)

1. Copy `dinput.dll` next to the game exe.
2. Copy `ideal_control.map` to
   `data\config\current\current_control.map`.

Note: the game rewrites `current_control.map` on launch (strips trailing
whitespace), which is normal.
