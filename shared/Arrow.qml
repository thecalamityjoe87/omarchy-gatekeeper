import QtQuick
import QtQuick.Shapes

// The submit button's arrow, drawn as Omarchy's padlock and eye are: the boot
// image has no icon font. Laid out on a 12x12 grid.
Item {
  id: arrow
  property color color
  readonly property real unit: height / 12
  width: height
  Shape {
    anchors.fill: parent
    preferredRendererType: Shape.CurveRenderer
    ShapePath {
      strokeColor: arrow.color
      strokeWidth: 1.6 * arrow.unit
      fillColor: "transparent"
      capStyle: ShapePath.FlatCap
      joinStyle: ShapePath.MiterJoin
      startX: 0; startY: 6 * arrow.unit
      PathLine { x: 11 * arrow.unit; y: 6 * arrow.unit }
      PathMove { x: 6 * arrow.unit; y: 1 * arrow.unit }
      PathLine { x: 11 * arrow.unit; y: 6 * arrow.unit }
      PathLine { x: 6 * arrow.unit; y: 11 * arrow.unit }
    }
  }
}
