import QtQuick

// Omarchy's logo, on its 15x15 grid, with the five accent bands that Omarchy's
// own shutdown icon has (omarchy-theme-set-splash-icon). Only rectangles, so the
// boot screen's software renderer draws it the same.
Item {
  id: mark
  property color color
  property color background
  // How much of it is in color, along `trace`; the rest is in `blank`.
  property real fill: 1
  property color blank: "transparent"
  // Screen pixels to one of this item's, for the fill to end on a whole one.
  property real ratio: 1
  readonly property var mask: [
    "###############", "#......#......#", "#.######...##.#", "#.#.........#.#", "#.#.........#.#",
    "#.#.........#.#", "#.#.........#.#", "###.........#.#", "#.#.........#.#", "#.#.........#.#",
    "#.#.........#.#", "#.#.........#.#", "#.###########.#", "#......#......#", "########.######"]
  readonly property var bandForRow: [0, 0, 0, 0, 1, 1, 2, 2, 2, 3, 3, 4, 4, 4, 4]
  readonly property var bands: {
    const h = Math.max(0, color.hslHue), s = color.hslSaturation
    const mid = Math.max(0.45, Math.min(0.72, color.hslLightness))
    // The icon's shading is made for black: keep each band clear of the theme's
    // background instead, by making the range lighter or darker.
    const b = background.hslLightness
    const low = b < 0.5 ? Math.max(0.18, b + 0.2) : 0.18
    const high = b < 0.5 ? 0.92 : Math.min(0.92, b - 0.22)
    const at = l => Math.max(low, Math.min(high, l))
    return [
      Qt.hsla(h, s, at(mid + (1 - mid) * 0.62), 1),
      Qt.hsla(h, s, at(mid + (1 - mid) * 0.30), 1),
      Qt.hsla(h, s, at(mid), 1),
      Qt.hsla(h, s * 0.65, at(mid * 0.66), 1),
      Qt.hsla(h, s * 0.50, at(mid * 0.38), 1)]
  }
  readonly property var runs: {
    const out = []
    mask.forEach((row, y) => {
      const run = /#+/g
      let m
      while ((m = run.exec(row)) !== null) out.push({ x: m.index, y: y, w: m[0].length })
    })
    return out
  }
  property real unit: 8
  width: 15 * unit
  height: 15 * unit

  // The path Omarchy's installer traces it along (install/provisioning/progress-icon.sh):
  // from the bottom middle up the left and over to the top, through the inside, then
  // down the right. Squares of the grid in that order, each with the way it is crossed.
  readonly property var trace: {
    const out = [], seen = {}
    const lines = [[7, 14, 0, 14], [0, 14, 0, 0], [0, 0, 7, 0], [7, 0, 7, 2], [7, 2, 2, 2], [2, 2, 2, 7],
      [2, 7, 0, 7], [2, 7, 2, 12], [2, 12, 7, 12], [7, 12, 7, 14], [7, 12, 12, 12], [12, 12, 12, 2],
      [12, 2, 11, 2], [7, 0, 14, 0], [14, 0, 14, 14], [14, 14, 9, 14]]
    for (const [x1, y1, x2, y2] of lines) {
      const dx = Math.sign(x2 - x1), dy = Math.sign(y2 - y1)
      for (let x = x1, y = y1; ; x += dx, y += dy) {
        if (!seen[[x, y]]) out.push({ x: x, y: y, dx: dx, dy: dy })
        seen[[x, y]] = true
        if (x === x2 && y === y2) break
      }
    }
    return out
  }
  function snap(size) { return Math.round(size * ratio) / ratio }

  Repeater {
    model: mark.fill < 1 ? mark.runs : 0
    Rectangle {
      required property var modelData
      x: modelData.x * mark.unit
      y: modelData.y * mark.unit
      width: modelData.w * mark.unit
      height: mark.unit
      color: mark.blank
    }
  }
  Repeater {
    model: mark.trace
    Rectangle {
      required property var modelData
      required property int index
      readonly property real part: mark.snap(mark.unit * Math.max(0, Math.min(1, mark.fill * mark.trace.length - index)))
      visible: part > 0
      width: modelData.dx ? part : mark.unit
      height: modelData.dy ? part : mark.unit
      x: modelData.x * mark.unit + (modelData.dx < 0 ? mark.unit - part : 0)
      y: modelData.y * mark.unit + (modelData.dy < 0 ? mark.unit - part : 0)
      color: mark.bands[mark.bandForRow[modelData.y]]
    }
  }
}
