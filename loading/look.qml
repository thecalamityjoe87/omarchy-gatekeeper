import QtQuick
import Quickshell

// Prints the theme as the shell resolves it, for install: the login and boot
// screens have it from the start, before the lock screen has first written it.
ShellRoot {
  Text { id: probe; visible: false; text: "0"; font.family: look.fontFamily }
  LockLook { id: look; drawnFamily: probe.fontInfo.family }
  Timer { running: true; interval: 1500; onTriggered: { console.info("LOOK " + look.json); Qt.quit() } }
}
