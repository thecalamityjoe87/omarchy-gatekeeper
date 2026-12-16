import QtQuick

// What every screen of the login shares. The greeter and the preview each supply
// the password check by handling `submitted`, then call fail() or leave it busy
// while the session starts.
QtObject {
  id: state

  property string userName: ""
  property string wallpaper: ""
  property string avatar: ""
  required property var layouts

  property string text: ""
  property bool busy: false
  property string busyText: "Checking…"
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool active: false
  readonly property bool podShown: active || busy || text.length > 0 || failureMessage.length > 0

  signal submitted(string password)
  signal powerOff()

  readonly property Timer _idle: Timer {
    interval: 20000
    onTriggered: state.active = false
  }

  function noteActivity() {
    active = true
    _idle.restart()
  }

  function submit() {
    if (busy || text.length === 0) return
    const password = text
    text = ""
    failureMessage = ""
    busyText = "Checking…"
    busy = true
    submitted(password)
  }

  function fail(message) {
    failedAttempts++
    failureMessage = message || `Authentication failed (${failedAttempts})`
    busy = false
    noteActivity()
  }
}
