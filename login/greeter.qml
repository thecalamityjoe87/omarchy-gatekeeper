import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Greetd
import Quickshell.Wayland

// The real login screen: greetd runs it as the greeter user, under Hyprland.
// It follows Omarchy's own greeter (default/splash/ui/greeter.qml) for how it
// talks to greetd, and starts the same session.
ShellRoot {
  id: root

  readonly property string assets: Quickshell.env("GATEKEEPER_ASSETS") || "/var/lib/omarchy-gatekeeper"
  property string pending: ""

  LoginLook {
    id: theme
    path: root.assets + "/look.json"
  }

  LoginState {
    id: loginState
    userName: Quickshell.env("OMARCHY_GREETER_USER") ?? ""
    wallpaper: `file://${root.assets}/wallpaper`
    avatar: `file://${root.assets}/avatar`
    layouts: Layouts {
      layout: Quickshell.env("OMARCHY_SPLASH_XKBLAYOUT") ?? ""
      variant: Quickshell.env("OMARCHY_SPLASH_XKBVARIANT") ?? ""
      onIndexChanged: {
        switchLayout.command = ["hyprctl", "switchxkblayout", "all", String(index)]
        switchLayout.running = true
      }
    }
    onSubmitted: password => {
      root.pending = password
      Greetd.createSession(userName)
    }
    onPowerOff: powerOffProcess.running = true
  }

  function refuse(message) {
    pending = ""
    loginState.fail(message)
  }

  Connections {
    target: Greetd

    function onAuthMessage(message, error, responseRequired, echoResponse) {
      if (!responseRequired) return
      // PAM asks for the password once; anything after that has no answer here.
      if (root.pending === "") {
        Greetd.cancelSession()
        root.refuse("")
        return
      }
      Greetd.respond(root.pending)
      root.pending = ""
    }
    function onReadyToLaunch() {
      loginState.busyText = "Signing in…"
      Greetd.launch(["/usr/share/omarchy/default/splash/login-session"], [], true)
    }
    function onAuthFailure(message) { root.refuse("") }
    function onError(error) {
      console.warn("greetd:", error)
      root.refuse("Couldn't sign in. Try again.")
    }
  }

  Process { id: switchLayout }
  Process { id: powerOffProcess; command: ["systemctl", "poweroff"] }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      required property var modelData
      screen: modelData
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.Exclusive
      WlrLayershell.namespace: "omarchy-splash"
      color: theme.look.background

      LoginView {
        anchors.fill: parent
        login: loginState
        look: theme.look
      }
    }
  }
}
