import QtQuick

// Omarchy's logo, on its 15x15 grid, with the five accent bands that Omarchy's
// own shutdown icon has (omarchy-theme-set-splash-icon). Only rectangles, so the
// boot screen's software renderer draws it the same.
Item {
  id: mark
  property color color
  property color background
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
  Repeater {
    model: mark.runs
    Rectangle {
      required property var modelData
      x: modelData.x * mark.unit
      y: modelData.y * mark.unit
      width: modelData.w * mark.unit
      height: mark.unit
      color: mark.bands[mark.bandForRow[modelData.y]]
    }
  }
}
