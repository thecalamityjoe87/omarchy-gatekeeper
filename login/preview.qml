import QtQuick
import Quickshell
import Quickshell.Io

// The login screen in an ordinary window. Nothing is checked against PAM and
// nothing shuts down: "test" is accepted, anything else is refused.
ShellRoot {
  id: root

  readonly property string home: Quickshell.env("HOME")

  LoginLook {
    id: theme
    path: Quickshell.env("PREVIEW_LOOK") || "/var/lib/omarchy-gatekeeper/look.json"
  }

  LoginState {
    id: loginState
    userName: Quickshell.env("USER")
    wallpaper: `file://${root.home}/.local/state/omarchy/current/background`
    avatar: `file://${root.home}/.face`
    layouts: Layouts { layout: Quickshell.env("PREVIEW_LAYOUTS") || "us" }
    onSubmitted: password => {
      check.accepted = password === "test"
      check.restart()
    }
    onPowerOff: failureMessage = "Preview: this would shut down"
  }

  Timer {
    id: check
    property bool accepted: false
    interval: 900
    onTriggered: {
      if (!accepted) { loginState.fail(""); return }
      loginState.busyText = "Signing in…"
      done.restart()
    }
  }

  // Stands in for the session starting, then starts over.
  Timer {
    id: done
    interval: 2000
    onTriggered: { loginState.busy = false; loginState.failedAttempts = 0; loginState.active = false }
  }

  // Lets a script put the preview in each state, for screenshots.
  IpcHandler {
    target: "preview"
    function grab(path: string): void { loginView.grabToImage(r => r.saveToFile(path), Qt.size(1200, 750)) }
    function type(text: string): void { loginState.text = text; loginState.noteActivity() }
    function submit(): void { loginState.submit() }
    function status(): string { return JSON.stringify({ pod: loginState.podShown, busy: loginState.busy, message: loginState.failureMessage }) }
  }

  FloatingWindow {
    title: "Login screen preview"
    implicitWidth: 1100
    implicitHeight: 688
    color: theme.look.background
    onClosed: Qt.quit()

    LoginView {
      id: loginView
      anchors.fill: parent
      login: loginState
      look: theme.look
    }
  }
}
