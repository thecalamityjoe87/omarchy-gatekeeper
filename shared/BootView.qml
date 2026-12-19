import QtQuick

// What the boot unlock and the loading screen both draw, so that one turns into
// the other without a jump: Omarchy's square logo in the middle, with
// the password field under it. Once the password is accepted the logo goes blank, and
// fills with color as things load. The sizes are the login screen's, times `unit`.
// Only what Qt's software renderer can draw, which is all there is at boot.
Item {
  id: view

  // background, foreground, accent, error
  required property var look
  property string fontFamily
  property real unit: 1
  // Screen pixels to one of this item's: sizes are whole ones of those, so that
  // they come out the same under compositors that scale differently.
  property real ratio: 1
  // splash: the full logo. password: the field under it. checking: the field, waiting
  // for the answer. progress: the logo filling.
  property string phase: "splash"
  property real progress: 0
  // 1: the logo and the field are centered together. 0: the logo alone is, where it
  // moves as it starts to fill.
  property real lift: 1
  onPhaseChanged: {
    settle.stop()
    if (phase === "progress") settle.start()
    else lift = 1
  }
  NumberAnimation { id: settle; target: view; property: "lift"; to: 0; duration: 500; easing.type: Easing.InOutCubic }
  property string password: ""
  property bool revealed: false
  property bool failed: false
  property string message: ""
  property string layoutLabel: ""
  property string placeholderText: "Enter password"
  property string checkingText: "Checking…"
  property string failureText: "Wrong password"

  signal revealClicked()
  signal submitClicked()
  signal layoutClicked()

  readonly property int length: [...password].length
  readonly property color accent: look.accent
  readonly property color edge: failed ? look.error : look.accent
  readonly property color dim: Qt.tint(look.background, Qt.alpha(look.foreground, 0.66))
  // Opaque, since the drawings are cut out in it.
  readonly property color panel: Qt.tint(look.background, Qt.alpha(look.foreground, 0.04))
  // For what is drawn on the accent (not "onAccent", which beside `accent` QML takes
  // for a signal handler): whichever of the theme's two is further from it.
  readonly property color accentInk: {
    const light = c => 0.2126 * c.r + 0.7152 * c.g + 0.0722 * c.b
    const bg = Qt.color(look.background), fg = Qt.color(look.foreground), a = light(accent)
    return Math.abs(light(bg) - a) >= Math.abs(light(fg) - a) ? bg : fg
  }
  function snap(size) { return Math.round(size * ratio) / ratio }
  function px(size) { return snap(size * unit) }
  function pt(size) { return Math.max(1, Math.round(size * unit)) }

  component Label: Text {
    textFormat: Text.PlainText
    font.family: view.fontFamily
    color: view.look.foreground
  }

  Mark {
    id: mark
    unit: view.px(10)
    color: view.accent
    background: view.look.background
    blank: Qt.tint(view.look.background, Qt.alpha(view.look.foreground, 0.14))
    fill: view.phase === "progress" ? view.progress : 1
    ratio: view.ratio
    x: view.snap((view.width - width) / 2)
    y: view.snap((view.height - height) / 2 - view.lift * (view.px(36) + field.height) / 2)
  }

  Rectangle {
    id: field
    visible: view.phase === "password" || view.phase === "checking"
    width: view.px(340)
    height: view.px(48)
    x: view.snap((view.width - width) / 2)
    y: mark.y + mark.height + view.px(36)
    color: view.panel

    Lock {
      id: padlock
      x: view.px(16)
      anchors.verticalCenter: parent.verticalCenter
      height: view.px(20)
      color: view.edge
      cutout: view.panel
    }

    Item {
      id: content
      anchors { left: padlock.right; leftMargin: view.px(14); right: eye.left; rightMargin: view.px(10); top: parent.top; bottom: parent.bottom }
      clip: true

      Label {
        visible: view.length === 0
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        text: view.phase === "checking" ? view.checkingText : view.placeholderText
        elide: Text.ElideRight
        color: view.dim
        font.pixelSize: view.pt(15)
      }
      // Its end stays in view once it outgrows the field.
      Label {
        visible: view.revealed && view.length > 0
        anchors.verticalCenter: parent.verticalCenter
        x: Math.min(0, parent.width - width)
        text: view.revealed ? view.password : ""
        font.pixelSize: view.pt(15)
      }
      Repeater {
        // As many as fit.
        model: view.revealed ? 0 : Math.max(0, Math.min(view.length, Math.floor(content.width / view.px(16))))
        Rectangle {
          required property int index
          x: index * view.px(16)
          anchors.verticalCenter: parent.verticalCenter
          width: view.px(11)
          height: width
          radius: width / 2
          color: view.look.foreground
        }
      }
    }

    Eye {
      id: eye
      anchors { right: submit.left; rightMargin: view.px(12); verticalCenter: parent.verticalCenter }
      height: view.px(13)
      color: Qt.tint(view.panel, Qt.alpha(view.look.foreground, 0.8))
      cutout: view.panel
      crossed: !view.revealed
      MouseArea { anchors { fill: parent; margins: -view.px(8) } onClicked: view.revealClicked() }
    }

    Rectangle {
      id: submit
      readonly property bool ready: view.length > 0
      anchors { right: parent.right; top: parent.top; bottom: parent.bottom }
      width: view.px(48)
      color: ready ? view.accent : "transparent"
      Arrow {
        anchors.centerIn: parent
        height: view.px(12)
        color: submit.ready ? view.accentInk : view.dim
      }
      MouseArea { anchors.fill: parent; onClicked: if (submit.ready) view.submitClicked() }
    }

    Rectangle {
      anchors.fill: parent
      color: "transparent"
      border { width: view.px(2); color: view.edge }
    }
  }

  // A wrong password, or a boot hook's message such as a snapshot restore's.
  Label {
    readonly property bool wrong: view.failed && view.phase === "password"
    x: view.snap((view.width - width) / 2)
    y: field.y + field.height + view.px(14)
    width: Math.min(implicitWidth, view.width - view.px(80))
    text: wrong ? view.failureText : view.message
    elide: Text.ElideRight
    color: wrong ? view.look.error : view.look.foreground
    font.pixelSize: view.pt(13)
  }

  // The layout the password is typed in, while there is another to switch to.
  Rectangle {
    visible: view.phase === "password" && view.layoutLabel.length > 0
    anchors { right: parent.right; bottom: parent.bottom; margins: view.px(24) }
    width: layoutText.width + view.px(28)
    height: view.px(38)
    color: view.panel
    border { width: Math.max(1, view.px(1)); color: Qt.tint(view.look.background, Qt.alpha(view.look.foreground, 0.4)) }
    Label { id: layoutText; anchors.centerIn: parent; text: view.layoutLabel; font.pixelSize: view.pt(14) }
    MouseArea { anchors.fill: parent; onClicked: view.layoutClicked() }
  }
}
