import QtQuick
import qs.Commons as Commons

// The active theme, as the shell resolves it: colors.toml in any of the forms
// Omarchy takes, and the [lock] section of shell.toml over it, from a built-in or
// an installed theme alike. Live: a theme change changes these at once.
QtObject {
  readonly property color background: Commons.Color.background
  readonly property color foreground: Commons.Color.lock.text
  readonly property color panel: Commons.Color.lock.background
  readonly property color border: Commons.Color.lock.borderActive
  readonly property color borderError: Commons.Color.lock.borderError
  readonly property color error: Commons.Color.lock.textError
  readonly property color placeholder: Commons.Color.lock.placeholder
  readonly property color selection: Commons.Color.lock.selection
  readonly property int radius: Commons.Style.cornerRadius
  // The shell's font, an alias ("monospace") that fontconfig resolves.
  readonly property string fontFamily: Commons.Style.font.family
  // What that comes out as in this process, for the login screen, where the
  // user's own font settings don't reach.
  property string drawnFamily: ""

  readonly property var colorNames: ["background", "foreground", "panel", "border",
    "borderError", "error", "placeholder", "selection"]
  readonly property string json: {
    const out = { radius: radius, fontFamily: drawnFamily }
    for (const name of colorNames) out[name] = String(this[name])
    return JSON.stringify(out)
  }
}
