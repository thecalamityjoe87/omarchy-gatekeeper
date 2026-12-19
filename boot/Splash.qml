import QtQuick
import Quickshell
import Quickshell.Wayland
import Quickshell.Io

// One screen of the boot unlock: Omarchy's Splash.qml (default/splash/ui), with
// its window, pointer and keys as they were, and what it draws in BootView.qml.
// shell.qml and the rest beside it are Omarchy's own files, but for one line (checking).
PanelWindow {
  id: window

  required property var shell
  readonly property var colors: shell.colors
  readonly property Password password: shell.password
  readonly property Layouts layouts: shell.layouts

  anchors {
    top: true
    bottom: true
    left: true
    right: true
  }
  exclusionMode: ExclusionMode.Ignore
  WlrLayershell.layer: WlrLayer.Overlay
  WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
  WlrLayershell.namespace: "omarchy-splash"
  color: colors.background

  // The theme's font, as it was when the boot image was built; Omarchy's own
  // without it (hook).
  FontLoader { id: themeFont; source: Qt.resolvedUrl("font") }
  FontLoader { id: mono; source: "file:///usr/share/fonts/noto/NotoSansMono-Regular.ttf" }

  // Each monitor's scale in Hyprland, so this is the size the loading and login
  // screens are. sway has its own (1 or 2), which this makes up for.
  FileView { id: scales; path: Qt.resolvedUrl("scales").toString().replace("file://", ""); blockLoading: true; printErrors: false }
  readonly property real pixelScale: {
    const known = {}
    for (const line of scales.text().split("\n")) {
      const match = /^(\S+) ([0-9.]+)$/.exec(line.trim())
      if (match && Number(match[2]) >= 0.5 && Number(match[2]) <= 5) known[match[1]] = Number(match[2])
    }
    const all = Object.values(known)
    return known[window.screen.name] ?? (all.length === 1 ? all[0] : window.screen.devicePixelRatio)
  }
  // For the loading screen to go on at the same size, past switch_root.
  FileView { id: handoff; path: "/run/omarchy-gatekeeper-view"; preload: false; printErrors: false }
  Component.onCompleted: handoff.setText(`${pixelScale}\n`)

  // No cursor over the splash, as over Plymouth's, until the pointer moves
  // while the field is up, for the eye. The compositor hides it again once it
  // rests or a key is typed (shell.qml, greeter.lua). A compositor entering
  // the window under a pointer that stays put doesn't count as a move, nor
  // does one from before the field last came up.
  MouseArea {
    id: pointer

    property point last: Qt.point(NaN, NaN)
    property bool moved: false

    anchors.fill: parent
    acceptedButtons: Qt.NoButton
    hoverEnabled: true
    cursorShape: field.asking && moved ? Qt.ArrowCursor : Qt.BlankCursor
    onPositionChanged: mouse => {
      if (field.asking && !isNaN(last.x) && (mouse.x !== last.x || mouse.y !== last.y)) moved = true
      last = Qt.point(mouse.x, mouse.y)
    }
    onMovedChanged: if (moved) window.shell.showPointer()
  }

  // Omarchy's bar runs from Enter on, before the password is known to be right. Here
  // the field stays until it is. `checking` is the one line that install-hook adds to
  // Omarchy's shell.qml: whether an attempt is running. A wrong one puts the phase
  // back to "password".
  readonly property string phase: shell.phase === "progress" && shell.checking ? "checking" : shell.phase
  // From nothing at that point to where Omarchy's progress is, before the splash is
  // stopped: the loading screen goes on from there.
  property real caughtUp: 0
  onPhaseChanged: {
    catchUp.stop()
    caughtUp = 0
    if (phase === "progress") catchUp.start()
  }
  NumberAnimation { id: catchUp; target: window; property: "caughtUp"; from: 0; to: 1; duration: 1000; easing.type: Easing.InOutQuad }

  function reveal(shown, held) {
    password.revealHeld = !!held && shown && field.asking
    password.revealed = shown && field.asking
  }

  BootView {
    id: field
    anchors.fill: parent
    readonly property bool asking: phase === "password"
    onAskingChanged: if (!asking) {
      pointer.moved = false
      window.reveal(false)
    }
    look: window.colors
    fontFamily: themeFont.status === FontLoader.Ready ? themeFont.name : mono.name
    unit: window.pixelScale / window.screen.devicePixelRatio
    ratio: window.screen.devicePixelRatio
    phase: window.phase
    progress: window.shell.progress * window.caughtUp
    password: window.password.text
    revealed: window.password.revealed
    failed: window.password.failed
    message: window.shell.message ?? ""
    layoutLabel: window.layouts.count > 1 ? window.layouts.label : ""
    onRevealClicked: window.reveal(!window.password.revealed)
    onSubmitClicked: window.shell.submit()
    onLayoutClicked: {
      window.layouts.next()
      window.password.touchReveal()
    }
  }

  // Keys arrive through an invisible TextInput rather than a plain Item
  // because Qt runs dead-key compose only for an item that takes an input
  // method; composed text lands in `text`. Every key event is handled here,
  // so the TextInput never edits on its own.
  TextInput {
    width: 1
    height: 1
    opacity: 0
    focus: true
    echoMode: TextInput.Password

    onTextChanged: {
      if (text === "") return
      window.password.append(text)
      text = ""
    }

    // Plymouth's line editing, but for Ctrl+C and Ctrl+D, which clear rather
    // than cancel the prompt (that dropped Plymouth's boot to the emergency
    // shell). Alt+F8 is the Windows sign-in screen's shortcut; Qt's key repeat
    // releases F8 too. Tab toggles visibility and Shift+Tab cycles layouts
    // when more than one is configured. Escape (or Ctrl+[) is the shell's to
    // handle.
    Keys.onReleased: event => {
      if (event.key === Qt.Key_F8 && !event.isAutoRepeat && window.password.revealHeld) {
        window.reveal(false)
      }
    }
    Keys.onPressed: event => {
      event.accepted = true
      const action = window.password.actionForKey(
        event.key, event.modifiers, event.text, event.isAutoRepeat,
        field.asking, window.layouts.count
      )
      if (action === "toggleReveal") {
        window.reveal(!window.password.revealed)
      } else if (action === "nextLayout") {
        window.layouts.next()
        window.password.touchReveal()
      } else if (action === "reveal") {
        window.reveal(true, true)
      } else if (action === "dismiss") {
        window.shell.dismiss()
      } else if (action === "submit") {
        window.shell.submit()
      } else if (action === "removeLast") {
        window.password.removeLast()
      } else if (action === "clear") {
        window.password.clear()
      } else if (action === "append") {
        window.password.append(event.text)
      }
    }
  }
}
