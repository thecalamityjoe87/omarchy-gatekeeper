import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Services.Mpris
import Quickshell.Services.UPower
import qs.Commons
import qs.Commons as Commons
import qs.Ui
import "WeatherModel.js" as WeatherModel
import "shared"

// The lock's side of SignInScreen.qml, which draws it and which the login screen
// shares: what it shows (weather, music, battery), and when. All colors are the
// shell's own, as the active theme resolves them, with its [lock] overrides.
// Based on ivancorrea.chromeos-lock (MIT, Ivan Correa).
Item {
  id: root

  property string backgroundPath: ""
  property string videoPosterPath: ""
  property int backgroundVersion: 0
  property string userName: ""
  property bool fingerprintConfigured: false
  property bool fingerprintUnavailable: false
  property bool authenticatingPassword: false
  property string failureMessage: ""
  property int failedAttempts: 0
  property bool inputEnabled: true
  property bool loadBackground: true
  property string passwordText: ""
  // Fetches current conditions from Open-Meteo every 15 minutes and on lock.
  // Turned off with "weather": false on the plugin's entry in shell.json.
  property bool weatherEnabled: true

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string homeDir: Quickshell.env("HOME") || ""
  readonly property string facePath: homeDir + "/.face"
  readonly property var uiLocale: Qt.locale(Commons.I18n.formatLocale)

  readonly property int idleTimeoutMs: 20000
  readonly property bool errorState: failureMessage.length > 0

  // Active (password) mode vs ambient mode.
  property bool recentActivity: false
  // Ignore input for a moment after locking (the lock shortcut's own keys,
  // the synthetic pointer event when the surface appears under the cursor).
  property bool activityArmed: false
  property real pointerStartX: NaN
  property real pointerStartY: NaN
  readonly property bool podShown: recentActivity || passwordText.length > 0 || authenticatingPassword || errorState

  readonly property bool video: Util.isVideoPath(root.backgroundPath)

  // ---- Battery ----
  readonly property int batteryPercent: {
    var d = UPower.displayDevice
    if (!d || !d.isPresent) return -1
    return Math.round(Number(d.percentage || 0) * 100)
  }
  readonly property bool charging: UPower.displayDevice && UPower.displayDevice.state === UPowerDeviceState.Charging

  // ---- Now playing ----
  readonly property var activePlayer: {
    var list = Mpris.players.values
    for (var i = 0; i < list.length; i++) {
      var p = list[i]
      if (p && p.trackTitle && p.playbackState === MprisPlaybackState.Playing) return p
    }
    return null
  }
  readonly property string nowPlaying: {
    if (!activePlayer) return ""
    var title = String(activePlayer.trackTitle || "").slice(0, 120)
    var artist = String(activePlayer.trackArtist || "").slice(0, 120)
    return artist.length > 0 ? title + "  |  " + artist : title
  }

  // ---- Weather (same Open-Meteo source and location as Omarchy's weather widget) ----
  property var weatherLocation: ({ name: "", latitude: null, longitude: null })
  property string weatherTemp: ""
  property string weatherIcon: ""
  readonly property bool useImperial: WeatherModel.shouldUseImperial("", Qt.locale().name, "")

  signal submitPassword(string password)
  signal passwordTextEdited(string password)
  signal clearFailureRequested()
  signal wakeRequested()

  function resetAmbient() {
    recentActivity = false
    activityArmed = false
    pointerStartX = NaN
    pointerStartY = NaN
    armTimer.restart()
  }

  function pointerMoved(x, y) {
    root.wakeRequested()
    if (isNaN(pointerStartX)) {
      pointerStartX = x
      pointerStartY = y
      return
    }
    if (Math.abs(x - pointerStartX) + Math.abs(y - pointerStartY) > 6) noteActivity()
  }

  function noteActivity() {
    if (!activityArmed) {
      root.wakeRequested()
      return
    }
    recentActivity = true
    idleTimer.restart()
    root.wakeRequested()
  }

  function forcePasswordFocus() {
    screen.focusInput()
  }

  function clearPassword() {
    passwordTextEdited("")
  }

  function submitCurrent() {
    var submitted = root.passwordText
    root.passwordTextEdited("")
    if (submitted.length > 0) root.submitPassword(submitted)
  }

  // weather.json is read only when a fetch is due, and at most 4 KiB of it:
  // a larger file is ignored.
  readonly property int weatherLocationMaxBytes: 4096

  function refreshWeather() {
    if (!weatherEnabled || locationProc.running || weatherProc.running) return
    locationProc.running = true
  }

  function applyWeatherLocation(raw) {
    var text = String(raw || "")
    var pinned = text.length > weatherLocationMaxBytes
      ? WeatherModel.parseLocationFile("")
      : WeatherModel.parseLocationFile(text)
    if (WeatherModel.isAutoLocation(pinned)) {
      // No place is pinned: ask what Omarchy's weather widget asks then.
      if (!detectProc.running) detectProc.running = true
      return
    }
    weatherLocation = pinned
    fetchWeather()
  }

  function fetchWeather() {
    var lat = parseFloat(String(weatherLocation.latitude))
    var lon = parseFloat(String(weatherLocation.longitude))
    if (!weatherEnabled || isNaN(lat) || isNaN(lon) || weatherProc.running) return
    weatherProc.command = ["curl", "-fsS", "--max-time", "5", "--max-filesize", "65536",
      "https://api.open-meteo.com/v1/forecast"
      + "?latitude=" + encodeURIComponent(String(lat))
      + "&longitude=" + encodeURIComponent(String(lon))
      + "&current=temperature_2m,weather_code,is_day&timezone=auto"]
    weatherProc.running = true
  }

  function applyWeather(raw) {
    if (!weatherEnabled) return
    if (!raw || raw.length > 65536) return
    var data
    try { data = JSON.parse(raw) } catch (e) { return }
    var current = WeatherModel.openMeteoCurrentCondition(data)
    if (!current) return
    var value = root.useImperial ? current.temp_F : current.temp_C
    if (String(value).length > 4) return
    weatherTemp = WeatherModel.formatTemp(value, root.useImperial)
    weatherIcon = WeatherModel.currentIcon(current, "")
  }

  onLoadBackgroundChanged: {
    if (loadBackground) {
      resetAmbient()
      refreshWeather()
    }
  }
  onWeatherEnabledChanged: {
    if (!weatherEnabled) {
      weatherTemp = ""
      weatherIcon = ""
    } else if (loadBackground) {
      refreshWeather()
    }
  }

  Component.onCompleted: {
    resetAmbient()
    // The lock view is created already locked, so loadBackground starts true
    // and never changes: fetch here as well.
    if (loadBackground) refreshWeather()
  }

  Timer {
    id: armTimer
    interval: 800
    onTriggered: root.activityArmed = true
  }

  Timer {
    id: idleTimer
    interval: root.idleTimeoutMs
    onTriggered: {
      root.recentActivity = false
      root.pointerStartX = NaN
      root.pointerStartY = NaN
    }
  }

  Timer {
    interval: 15 * 60 * 1000
    repeat: true
    running: root.loadBackground && root.weatherEnabled
    onTriggered: root.refreshWeather()
  }

  Process {
    id: locationProc
    command: ["/usr/bin/head", "-c", String(root.weatherLocationMaxBytes + 1),
      root.homeDir + "/.local/state/omarchy/settings/weather.json"]
    stdout: StdioCollector {
      onStreamFinished: root.applyWeatherLocation(text)
    }
  }

  Process {
    id: detectProc
    command: ["curl", "-fsS", "--max-time", "4", "--max-filesize", "4096", "https://geo.omarchy.org/"]
    stdout: StdioCollector {
      onStreamFinished: {
        if (text.length > root.weatherLocationMaxBytes) return
        var detected = WeatherModel.parseLocationFile(text)
        // A failed lookup keeps the place it last found.
        if (detected.latitude !== null) root.weatherLocation = detected
        root.fetchWeather()
      }
    }
  }

  Process {
    id: weatherProc
    stdout: StdioCollector {
      onStreamFinished: root.applyWeather(text)
    }
  }

  SystemClock {
    id: clock
    precision: SystemClock.Minutes
  }

  Process {
    id: powerOff
    command: ["systemctl", "poweroff"]
  }

  Rectangle {
    anchors.fill: parent
    color: Commons.Color.background

    BackgroundMedia {
      id: wallpaper
      objectName: "lockWallpaper"
      anchors.fill: parent
      path: root.loadBackground ? (root.video ? root.videoPosterPath : root.backgroundPath) : ""
      version: root.backgroundVersion
      cached: true
      constrainDecode: true
      decodeSize: Qt.size(width, height)
    }

    SignInScreen {
      id: screen
      anchors.fill: parent
      look: LockLook {}
      wallpaper: wallpaper
      wallpaperReady: root.loadBackground && wallpaper.ready
      reduceMotion: Style.reduceMotion

      active: root.podShown
      inputEnabled: root.inputEnabled
      userName: root.userName
      avatar: "file://" + root.facePath
      text: root.passwordText
      busy: root.authenticatingPassword
      failedAttempts: root.failedAttempts
      failureMessage: root.failureMessage
      notice: root.fingerprintConfigured && root.fingerprintUnavailable ? Commons.I18n.t("lock.fingerprintUnavailable") : ""
      fingerprint: root.fingerprintConfigured
      fingerprintUnavailable: root.fingerprintUnavailable

      placeholderText: Commons.I18n.t("lock.enterPassword")
      busyText: Commons.I18n.t("lock.checking")
      shutDownText: strings.t("shutDown")
      dateFormat: strings.t("dateFormat")
      uiLocale: root.uiLocale
      now: clock.date
      weatherIcon: root.weatherIcon
      weatherTemp: root.weatherTemp
      weatherPlace: String(root.weatherLocation.name || "").slice(0, 60)
      nowPlaying: root.nowPlaying
      batteryPercent: root.batteryPercent
      charging: root.charging

      onEdited: text => {
        root.passwordTextEdited(text)
        if (text.length > 0 && root.failureMessage.length > 0) root.clearFailureRequested()
      }
      onSubmitted: root.submitCurrent()
      onActivity: root.noteActivity()
      onPointerMoved: (x, y) => root.pointerMoved(x, y)
      onPowerOff: powerOff.running = true
    }
  }
}
