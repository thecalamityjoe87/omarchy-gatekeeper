import QtQuick
import Quickshell
import Quickshell.Io

// The active theme for the login screen, in the form SignInScreen takes: what the
// lock screen last resolved (LockLook.qml), so the two match. Before it has, the
// four colors that Omarchy keeps for its own login screen. The file is the user's,
// and read as another user, so anything not a color, number or name is dropped.
Scope {
  id: root
  required property string path

  readonly property var colorNames: ["background", "foreground", "panel", "border",
    "borderError", "error", "placeholder", "selection"]
  readonly property var look: {
    const base = omarchy.colors
    const out = {
      background: Qt.color(base.background), foreground: Qt.color(base.foreground),
      panel: Qt.alpha(base.background, 0.8), border: Qt.color(base.accent),
      borderError: Qt.color(base.error), error: Qt.color(base.error),
      placeholder: Qt.alpha(base.foreground, 0.66), selection: Qt.alpha(base.accent, 0.45),
      radius: 0, fontFamily: "monospace"
    }
    let saved
    try { saved = JSON.parse(file.text()) } catch (e) { return out }
    if (!saved || typeof saved !== "object") return out
    for (const name of colorNames) {
      if (/^#([0-9a-f]{6}|[0-9a-f]{8})$/i.test(saved[name])) out[name] = Qt.color(saved[name])
    }
    if (saved.radius >= 0 && saved.radius <= 24) out.radius = Number(saved.radius)
    if (/^[\w .+-]{1,80}$/.test(saved.fontFamily)) out.fontFamily = saved.fontFamily
    return out
  }

  SplashColors {
    id: omarchy
    path: "/var/lib/omarchy/login/colors"
  }
  FileView {
    id: file
    path: root.path
    blockLoading: true
    printErrors: false
    watchChanges: true
    onFileChanged: reload()
  }
}
