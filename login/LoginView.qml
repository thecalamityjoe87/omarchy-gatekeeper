import QtQuick
import Quickshell
import Quickshell.Services.UPower

// The login's side of SignInScreen.qml, which the lock screen shares. `login` is
// LoginState.qml, one for all screens.
Item {
  id: root
  required property var login
  required property var look

  property point pointerStart: Qt.point(NaN, NaN)

  SystemClock { id: clock; precision: SystemClock.Minutes }

  Rectangle { anchors.fill: parent; color: root.look.background }
  Image {
    id: wallpaper
    anchors.fill: parent
    source: root.login.wallpaper
    sourceSize: Qt.size(width * Screen.devicePixelRatio, height * Screen.devicePixelRatio)
    fillMode: Image.PreserveAspectCrop
    asynchronous: true
  }

  SignInScreen {
    anchors.fill: parent
    look: root.look
    wallpaper: wallpaper
    wallpaperReady: wallpaper.status === Image.Ready
    active: root.login.podShown
    onActiveChanged: if (!active) root.pointerStart = Qt.point(NaN, NaN)
    userName: root.login.userName
    avatar: root.login.avatar
    text: root.login.text
    busy: root.login.busy
    busyText: root.login.busyText
    failedAttempts: root.login.failedAttempts
    failureMessage: root.login.failureMessage
    layouts: root.login.layouts
    now: clock.date
    batteryPercent: UPower.displayDevice && UPower.displayDevice.isPresent ? Math.round(UPower.displayDevice.percentage * 100) : -1
    charging: !!UPower.displayDevice && UPower.displayDevice.state === UPowerDeviceState.Charging

    onEdited: text => {
      root.login.text = text
      if (text.length > 0) root.login.failureMessage = ""
    }
    onSubmitted: root.login.submit()
    onActivity: root.login.noteActivity()
    onPowerOff: root.login.powerOff()
    onPointerMoved: (x, y) => {
      // The first event is the pointer being found, not moved.
      if (isNaN(root.pointerStart.x)) root.pointerStart = Qt.point(x, y)
      else if (Math.abs(x - root.pointerStart.x) + Math.abs(y - root.pointerStart.y) > 6) root.login.noteActivity()
    }
  }
}
