import QtQuick
import QtQuick.Effects

// The sign-in screen that the lock and the login both show, so that the two are
// always the same: a corner clock over the wallpaper and, on activity, the avatar,
// name and password field over it blurred. It draws what it is given. No color is
// written here: they all come from `look`, which each side fills from the theme.
// Layout after ivancorrea.chromeos-lock (MIT, Ivan Correa).
Item {
  id: screen

  // background, foreground, panel, border, borderError, error, placeholder,
  // selection, radius, fontFamily
  required property var look
  // The item that draws the wallpaper, under this one, and whether it has.
  property Item wallpaper
  property bool wallpaperReady: false

  property bool active: false
  property bool inputEnabled: true
  property string userName: ""
  property string avatar: ""
  property string text: ""
  property bool busy: false
  property int failedAttempts: 0
  property string failureMessage: ""
  // Shown where a failure would be, when there is none.
  property string notice: ""
  property bool fingerprint: false
  property bool fingerprintUnavailable: false
  property bool reduceMotion: false

  property string placeholderText: "Enter password"
  property string busyText: "Checking…"
  property string shutDownText: "Shut down"
  property string dateFormat: "dddd, MMMM d"
  property var uiLocale: Qt.locale()
  property date now: new Date()
  property string weatherIcon: ""
  property string weatherTemp: ""
  property string weatherPlace: ""
  property string nowPlaying: ""
  property int batteryPercent: -1
  property bool charging: false
  // Layouts.qml, where the screen can switch the keyboard's layout.
  property var layouts: null

  signal edited(string text)
  signal submitted()
  signal activity()
  signal pointerMoved(real x, real y)
  signal powerOff()

  readonly property string separator: "  |  "
  readonly property string name: userName.charAt(0).toUpperCase() + userName.slice(1)
  readonly property bool failed: failureMessage.length > 0
  readonly property color line: Qt.alpha(look.foreground, 0.4)
  readonly property color dim: Qt.alpha(look.foreground, 0.8)
  readonly property color edge: failed ? look.borderError : look.border
  // Text on the accent: whichever of the theme's two is further from it.
  readonly property color onAccent: {
    const light = c => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
    const a = light(look.border)
    return Math.abs(light(look.background) - a) >= Math.abs(light(look.foreground) - a) ? look.background : look.foreground
  }

  property bool syncing: false
  property bool revealed: false
  property bool revealHeld: false

  function ms(duration) { return reduceMotion ? 0 : duration }
  function focusInput() { if (input.enabled) input.forceActiveFocus() }
  function hidePassword() { revealed = false; revealHeld = false }
  function syncText() {
    if (input.text === text) return
    syncing = true
    input.text = text
    syncing = false
  }
  function batteryIcon() {
    if (charging) return "󰂄"
    const p = batteryPercent
    return p >= 95 ? "󰁹" : p >= 80 ? "󰂂" : p >= 60 ? "󰂀" : p >= 40 ? "󰁾" : p >= 20 ? "󰁼" : "󰁺"
  }
  // Keypad keys seen with Num Lock off, mapped to the digit printed on them.
  function keypadDigit(event) {
    if (!(event.modifiers & Qt.KeypadModifier)) return ""
    const at = [Qt.Key_Insert, Qt.Key_End, Qt.Key_Down, Qt.Key_PageDown, Qt.Key_Left,
      Qt.Key_Clear, Qt.Key_Right, Qt.Key_Home, Qt.Key_Up, Qt.Key_PageUp].indexOf(event.key)
    return at < 0 ? "" : String(at)
  }

  onTextChanged: { syncText(); if (text.length === 0) hidePassword() }
  onActiveChanged: if (!active) hidePassword()
  onInputEnabledChanged: if (inputEnabled) Qt.callLater(focusInput); else hidePassword()
  onBusyChanged: if (busy) hidePassword(); else Qt.callLater(focusInput)
  // Shake on a wrong password, not as the screen is made or the count is reset.
  property int seenAttempts: 0
  onFailedAttemptsChanged: {
    if (failedAttempts > seenAttempts && !reduceMotion) shake.restart()
    seenAttempts = failedAttempts
  }
  // A console switch takes the keyboard away, and Qt drops the focus with it.
  Window.onActiveFocusItemChanged: Qt.callLater(() => { if (inputEnabled && !input.activeFocus) focusInput() })
  Component.onCompleted: {
    seenAttempts = failedAttempts
    syncText()
    Qt.callLater(focusInput)
  }

  // A shown password hides again by itself, as at the boot splash.
  Timer {
    id: hideTimer
    interval: 15000
    running: screen.revealed && !screen.revealHeld
    onTriggered: screen.revealed = false
  }

  component Label: Text {
    textFormat: Text.PlainText
    color: screen.look.foreground
    font.family: screen.look.fontFamily
  }

  // ---- Behind ----
  MultiEffect {
    anchors.fill: parent
    source: screen.wallpaper
    visible: screen.wallpaperReady
    autoPaddingEnabled: false
    blurEnabled: true
    blurMax: 64
    blur: screen.active ? 1 : 0
    Behavior on blur { NumberAnimation { duration: screen.ms(220); easing.type: Easing.OutCubic } }
  }
  // The theme's background over the wallpaper, rather than black, so that the
  // text has the background it was made for under it, in light themes too.
  Rectangle {
    anchors.fill: parent
    color: screen.look.background
    opacity: screen.active ? 0.45 : 0
    Behavior on opacity { NumberAnimation { duration: screen.ms(220); easing.type: Easing.OutCubic } }
  }
  Rectangle {
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: parent.height * 0.42
    gradient: Gradient {
      GradientStop { position: 0; color: Qt.alpha(screen.look.background, 0) }
      GradientStop { position: 1; color: Qt.alpha(screen.look.background, 0.85) }
    }
  }

  MouseArea {
    anchors.fill: parent
    hoverEnabled: true
    onClicked: { screen.activity(); screen.focusInput() }
    onPositionChanged: mouse => screen.pointerMoved(mouse.x, mouse.y)
  }

  // ---- Center ----
  Item {
    id: pod
    width: 340
    height: 234
    anchors.horizontalCenter: parent.horizontalCenter
    y: Math.round(parent.height / 2 - 150)
    // Opacity only: hidden, the field would lose the keyboard, and with it the
    // first key typed at the clock.
    opacity: screen.active ? 1 : 0
    Behavior on opacity { NumberAnimation { duration: screen.ms(screen.active ? 180 : 140); easing.type: Easing.OutCubic } }

    Item {
      id: picture
      width: 120
      height: 120
      anchors.horizontalCenter: parent.horizontalCenter

      Rectangle {
        anchors.fill: parent
        visible: face.status !== Image.Ready
        color: screen.look.panel
        Label {
          anchors.centerIn: parent
          text: screen.name.charAt(0) || "?"
          color: screen.look.border
          font { pixelSize: 54; weight: Font.Medium }
        }
      }
      Image {
        id: face
        anchors.fill: parent
        source: screen.avatar
        sourceSize: Qt.size(240, 240)
        fillMode: Image.PreserveAspectCrop
        cache: false
      }
      Rectangle {
        anchors.fill: parent
        color: "transparent"
        border { width: 2; color: screen.look.border }
      }
    }

    Label {
      anchors { horizontalCenter: parent.horizontalCenter; top: picture.bottom; topMargin: 22 }
      text: screen.name
      font { pixelSize: 18; weight: Font.Medium }
    }

    Rectangle {
      id: field
      objectName: "passwordField"
      width: parent.width
      height: 48
      anchors { top: picture.bottom; topMargin: 66 }
      radius: screen.look.radius
      color: screen.look.panel

      transform: Translate {
        id: shift
        SequentialAnimation on x {
          id: shake
          running: false
          NumberAnimation { to: -14; duration: 45; easing.type: Easing.OutQuad }
          NumberAnimation { to: 12; duration: 65; easing.type: Easing.InOutSine }
          NumberAnimation { to: -8; duration: 55; easing.type: Easing.InOutSine }
          NumberAnimation { to: 4; duration: 45; easing.type: Easing.InOutSine }
          NumberAnimation { to: 0; duration: 40; easing.type: Easing.OutQuad }
        }
      }

      // Omarchy's own padlock and eye (default/splash/ui).
      Lock {
        id: padlock
        anchors { left: parent.left; leftMargin: 16; verticalCenter: parent.verticalCenter }
        height: 20
        color: screen.edge
        cutout: screen.look.background
      }

      TextMetrics {
        id: dots
        font { family: screen.look.fontFamily; pixelSize: 15; letterSpacing: 3 }
        text: "●".repeat(input.text.length)
      }
      TextInput {
        id: input
        // The dots shrink to keep a long password all in view.
        readonly property real fit: dots.advanceWidth > 0 ? Math.min(1, (width - 4) / dots.advanceWidth) : 1
        readonly property bool masked: text.length > 0 && !screen.revealed
        anchors { left: padlock.right; leftMargin: 14; right: tools.left; rightMargin: 10; top: parent.top; bottom: parent.bottom }
        verticalAlignment: TextInput.AlignVCenter
        clip: true
        enabled: screen.inputEnabled && !screen.busy
        echoMode: screen.revealed ? TextInput.Normal : TextInput.Password
        inputMethodHints: Qt.ImhSensitiveData | Qt.ImhNoPredictiveText | Qt.ImhNoAutoUppercase
        passwordCharacter: "●"
        passwordMaskDelay: 0
        color: screen.look.foreground
        selectionColor: screen.look.selection
        selectedTextColor: screen.look.foreground
        // Nothing typed here may leave by the primary selection.
        selectByMouse: false
        font {
          family: screen.look.fontFamily
          pixelSize: masked ? Math.max(1, Math.floor(15 * fit)) : 15
          letterSpacing: masked ? 3 * fit : 0
        }
        cursorDelegate: Rectangle {
          width: 2
          color: screen.look.foreground
          visible: input.activeFocus && !screen.failed
        }

        onTextChanged: {
          if (!screen.syncing) screen.edited(text)
          if (screen.revealed) hideTimer.restart()
          if (text.length > 0) screen.activity()
        }
        onAccepted: screen.submitted()

        // Middle-click pastes the primary selection; swallow it.
        MouseArea {
          anchors.fill: parent
          acceptedButtons: Qt.MiddleButton
          onPressed: mouse => mouse.accepted = true
        }

        Keys.onReleased: event => {
          if (event.key === Qt.Key_F8 && !event.isAutoRepeat && screen.revealHeld) screen.hidePassword()
        }
        Keys.onPressed: event => {
          screen.activity()
          event.accepted = true
          const backtab = event.key === Qt.Key_Backtab || (event.key === Qt.Key_Tab && (event.modifiers & Qt.ShiftModifier))
          if (backtab) {
            if (!event.isAutoRepeat && screen.layouts && screen.layouts.count > 1) screen.layouts.next()
          } else if (event.key === Qt.Key_Tab) {
            if (!event.isAutoRepeat && input.text.length > 0) screen.revealed = !screen.revealed
          } else if (event.key === Qt.Key_F8 && (event.modifiers & Qt.AltModifier)) {
            if (input.text.length > 0) { screen.revealHeld = true; screen.revealed = true }
          } else if (event.isAutoRepeat && event.key !== Qt.Key_Backspace && event.key !== Qt.Key_Delete) {
            // A held key has no business typing a password.
          } else if (event.matches(StandardKey.Paste) || event.matches(StandardKey.Copy) || event.matches(StandardKey.Cut)) {
            // Nothing in from the clipboard, nor out to it.
          } else if (event.key === Qt.Key_Escape || ((event.modifiers & Qt.ControlModifier) && event.key === Qt.Key_U)) {
            screen.edited("")
          } else {
            const digit = screen.keypadDigit(event)
            if (digit !== "") input.insert(input.cursorPosition, digit)
            else event.accepted = false
          }
        }
      }
      Label {
        anchors.fill: input
        visible: input.text.length === 0
        text: screen.busy ? screen.busyText : screen.placeholderText
        color: screen.look.placeholder
        font.pixelSize: 15
        verticalAlignment: Text.AlignVCenter
        elide: Text.ElideRight
      }

      Row {
        id: tools
        anchors { right: submit.left; rightMargin: 12; verticalCenter: parent.verticalCenter }
        spacing: 12
        Label {
          anchors.verticalCenter: parent.verticalCenter
          visible: screen.fingerprint
          text: screen.fingerprintUnavailable ? "󰺱" : "󰈷"
          color: screen.fingerprintUnavailable ? screen.look.error : screen.look.placeholder
          font.pixelSize: 17
        }
        Eye {
          anchors.verticalCenter: parent.verticalCenter
          height: 13
          // Opaque: its strokes cross, and would show through each other.
          color: Qt.tint(screen.look.background, screen.dim)
          cutout: screen.look.background
          crossed: !screen.revealed
          MouseArea {
            anchors { fill: parent; margins: -8 }
            cursorShape: Qt.PointingHandCursor
            onClicked: {
              screen.activity()
              if (input.text.length > 0) screen.revealed = !screen.revealed
              screen.focusInput()
            }
          }
        }
      }

      Rectangle {
        id: submit
        readonly property bool ready: input.text.length > 0 && !screen.busy
        anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
        width: 48
        topRightRadius: field.radius
        bottomRightRadius: field.radius
        color: ready ? screen.look.border : submitMouse.containsMouse ? Qt.alpha(screen.look.foreground, 0.08) : "transparent"
        Label {
          anchors.centerIn: parent
          text: screen.busy ? "󰔟" : "󰁔"
          color: submit.ready ? screen.onAccent : screen.look.placeholder
          font.pixelSize: 18
        }
        MouseArea {
          id: submitMouse
          anchors.fill: parent
          hoverEnabled: true
          cursorShape: Qt.PointingHandCursor
          onClicked: { screen.activity(); if (submit.ready) screen.submitted(); screen.focusInput() }
        }
      }
      // Over the button, so the border is whole.
      Rectangle {
        anchors.fill: parent
        color: "transparent"
        radius: field.radius
        border { width: 2; color: screen.edge }
      }
    }
  }
  Label {
    objectName: "failureMessage"
    anchors { top: pod.bottom; topMargin: 14; horizontalCenter: pod.horizontalCenter }
    opacity: pod.opacity
    text: screen.failed ? screen.failureMessage : screen.notice
    color: screen.look.error
    font.pixelSize: 13
  }

  // ---- Bottom left: clock, weather, date ----
  Column {
    anchors { left: parent.left; bottom: parent.bottom; leftMargin: 36; bottomMargin: 28 }
    spacing: 4
    // Characters start a little inside their box, by an amount that differs with
    // the character and size: shift each line so what is drawn starts at the edge.
    TextMetrics { id: timeInk; font: time.font; text: time.text }
    TextMetrics { id: dateInk; font: date.font; text: date.text }
    Row {
      spacing: 26
      Label {
        id: time
        leftPadding: -timeInk.tightBoundingRect.x
        text: screen.uiLocale.toString(screen.now, "HH:mm")
        font.pixelSize: 76
      }
      Row {
        visible: screen.weatherTemp.length > 0
        anchors.verticalCenter: time.verticalCenter
        spacing: 12
        Label { anchors.verticalCenter: parent.verticalCenter; text: screen.weatherIcon; font.pixelSize: 38 }
        Column {
          anchors.verticalCenter: parent.verticalCenter
          Label { text: screen.weatherTemp; font.pixelSize: 26 }
          Label { visible: text.length > 0; text: screen.weatherPlace; color: screen.dim; font.pixelSize: 15 }
        }
      }
    }
    Label {
      id: date
      leftPadding: -dateInk.tightBoundingRect.x
      text: screen.uiLocale.toString(screen.now, screen.dateFormat).replace(/,\s+/, screen.separator)
      color: screen.dim
      font.pixelSize: 15
    }
  }

  // ---- Corners ----
  component Chip: Rectangle {
    id: chip
    property string icon
    property string label
    property real maximum: Infinity
    property bool clickable: false
    signal clicked()
    width: chipRow.width + 28
    height: 38
    radius: screen.look.radius
    color: screen.look.panel
    border { width: 1; color: chipMouse.containsMouse ? screen.look.border : screen.line }
    Row {
      id: chipRow
      anchors.centerIn: parent
      spacing: 8
      Label { anchors.verticalCenter: parent.verticalCenter; text: chip.icon; font.pixelSize: 15 }
      Label {
        anchors.verticalCenter: parent.verticalCenter
        width: Math.min(implicitWidth, chip.maximum)
        text: chip.label
        elide: Text.ElideRight
        font.pixelSize: 14
      }
    }
    MouseArea {
      id: chipMouse
      anchors.fill: parent
      enabled: chip.clickable
      hoverEnabled: true
      cursorShape: Qt.PointingHandCursor
      onClicked: { screen.activity(); chip.clicked(); screen.focusInput() }
    }
  }
  Row {
    anchors { right: parent.right; bottom: parent.bottom; margins: 24 }
    spacing: 8
    Chip {
      visible: !!screen.layouts && screen.layouts.count > 1
      clickable: true
      icon: "󰌌"
      label: screen.layouts ? screen.layouts.label : ""
      onClicked: screen.layouts.next()
    }
    Chip { clickable: true; icon: "󰐥"; label: screen.shutDownText; onClicked: if (screen.inputEnabled && !screen.busy) screen.powerOff() }
    Chip { visible: screen.batteryPercent >= 0; icon: screen.batteryIcon(); label: `${screen.batteryPercent}%` }
  }
  Chip {
    anchors { right: parent.right; top: parent.top; margins: 24 }
    visible: screen.nowPlaying.length > 0
    icon: "󰝚"
    label: screen.nowPlaying
    maximum: screen.width * 0.4
  }
}
