import QtQuick
import Quickshell
import Quickshell.Hyprland
import Quickshell.Io
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons

// The loading screen: Omarchy's startup-cover.qml, with the boot unlock's picture
// (BootView.qml) in place of its logo and bar, in the theme's own colors. How it
// is started, revealed and timed is Omarchy's.
ShellRoot {
  id: root

  // Where the boot splash's bar was as it was stopped (default/splash/stop), or
  // "none" where it showed no bar, and then this shows none. Without either, as
  // after the login screen, the bar starts empty, as the splash's does after
  // Enter.
  readonly property string splashBar: String(splashProgress.text() || "").trim()
  readonly property bool barShown: !setupPicture && splashBar !== "none"

  // The first login after first-boot setup comes from setup's last frame, not
  // from the splash: the picture setup painted as it finished, which this shows
  // in place of the logo and bar (omarchy-provision-owner, omarchy-launch-shell).
  readonly property string setupPicture: Quickshell.env("OMARCHY_STARTUP_COVER_IMAGE") || ""
  readonly property real startProgress: Math.min(Math.max(Number(splashBar) || 0, 0), 0.95)
  // Fake progress, as nothing reports how far startup has got: from rest at
  // startProgress it picks up within half a second, then slows as it nears
  // 95%, which only the reveal passes. The shell is often ready a second or
  // so after this shows, by when the bar is near 90%.
  readonly property real fakeProgress: {
    const t = clock.elapsedTime / 0.5
    return startProgress + (0.95 - startProgress) * (1 - (1 + t) * Math.exp(-t))
  }
  // How far the reveal has filled the rest of the bar.
  property real finish: 0
  readonly property real progress: fakeProgress + (1 - fakeProgress) * finish
  property real coverOpacity: 1

  // The scale the boot unlock drew at, to go on at the same size, or 0 where it
  // didn't draw (after the login screen): then this takes Hyprland's.
  readonly property real bootScale: {
    const scale = Number(String(bootView.text() || "").trim())
    return scale >= 0.5 && scale <= 5 ? scale : 0
  }
  function unitFor(monitor) {
    if (!monitor || !(monitor.scale > 0)) return 0
    return Quickshell.screens.length === 1 && bootScale > 0 ? bootScale / monitor.scale : 1
  }

  FileView {
    id: splashProgress
    path: "/run/omarchy-splash-progress"
    blockLoading: true
    watchChanges: false
    printErrors: false
  }

  FileView {
    id: bootView
    path: "/run/omarchy-gatekeeper-view"
    blockLoading: true
    watchChanges: false
    printErrors: false
  }

  FrameAnimation {
    id: clock
    running: !Style.reduceMotion
  }

  SequentialAnimation {
    id: reveal

    NumberAnimation {
      target: root
      property: "finish"
      to: 1
      duration: root.barShown ? Style.duration(200) : 0
      easing.type: Easing.OutQuad
    }

    NumberAnimation {
      target: root
      property: "coverOpacity"
      to: 0
      duration: Style.duration(420)
      easing.type: Easing.OutCubic
    }

    ScriptAction {
      script: Qt.quit()
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: cover

      // The screen, as Variants gives it. The scale is worked out from this
      // rather than from `screen`, which changes when the window is made, and
      // so while `visible` turns true.
      required property var modelData
      readonly property real viewUnit: root.unitFor(Hyprland.monitorFor(modelData))

      screen: modelData
      // It maps once its first frame can be the splash's size; Hyprland's
      // startup hold keeps the splash's last frame on screen until then.
      visible: viewUnit > 0
      color: "transparent"
      anchors { top: true; bottom: true; left: true; right: true }
      exclusionMode: ExclusionMode.Ignore
      WlrLayershell.layer: WlrLayer.Overlay
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      WlrLayershell.namespace: "omarchy-background"

      // No pointer over the startup cover, as over the splash: the cover takes
      // the pointer, which also keeps clicks off the desktop it hides.
      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.NoButton
        cursorShape: Qt.BlankCursor
      }

      Component.onCompleted: {
        // The first frame must use the theme, not the palette defaults.
        Commons.Color.colorsFile.waitForJob()

        // The MouseArea's cursor applies only once Qt Quick sees the pointer, which
        // at startup comes after Qt has answered the pointer's enter with an arrow.
        // A window cursor set before the window shows is the answer itself; the
        // window is made only after this, once the cover is visible. Set where
        // Quickshell has it, so the cover still loads where it doesn't.
        if ("cursorShape" in WlrLayershell) WlrLayershell.cursorShape = Qt.BlankCursor
      }

      Rectangle {
        anchors.fill: parent
        color: Commons.Color.background
        opacity: root.coverOpacity

        // The console's size, which is this monitor's mode wherever setup
        // painted it, so its pixels land on the screen's own.
        Image {
          anchors.fill: parent
          visible: !!root.setupPicture
          source: root.setupPicture ? Util.fileUrl(root.setupPicture) : ""
          fillMode: Image.PreserveAspectFit
          smooth: false
          cache: false
        }

        BootView {
          anchors.fill: parent
          visible: !root.setupPicture
          look: ({ background: Commons.Color.background, foreground: Commons.Color.foreground,
            accent: Commons.Color.accent, error: Commons.Color.urgent })
          fontFamily: Style.font.family
          unit: cover.viewUnit
          ratio: Hyprland.monitorFor(cover.modelData)?.scale ?? 1
          phase: root.barShown ? "progress" : "splash"
          progress: root.progress
        }
      }
    }
  }

  SocketServer {
    active: true
    path: Quickshell.env("XDG_RUNTIME_DIR") + "/hypr/" + Quickshell.env("HYPRLAND_INSTANCE_SIGNATURE") + "/startup-cover.sock"
    handler: Socket {
      parser: SplitParser {
        onRead: data => {
          if (data === "reveal") reveal.start()
        }
      }
    }
  }

  Timer {
    running: true
    interval: 10000
    onTriggered: reveal.start()
  }
}
