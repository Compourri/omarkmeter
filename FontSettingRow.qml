import QtQuick
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// One typography setting: a caption, a searchable font picker filled from the
// system, and a small live preview so the choice can be judged before the
// panel is closed. Purely presentational; the panel owns the config writes.
Item {
  id: root

  property string label: ""
  property string value: ""
  property string previewFamily: ""
  property string previewText: ""
  property real previewSize: Style.font.heading
  property bool previewItalic: false
  property bool previewBold: true
  property bool missing: false
  property var options: []
  property color foreground: Commons.Color.foreground
  property color accent: Commons.Color.accent
  property string uiFont: Style.font.family

  signal changed(string value)

  // SearchableDropdown reassigns its own `value` when a row is picked, which
  // drops the declarative binding. Re-apply the model value when it changes
  // elsewhere (a hand edit, the reset button, another panel instance).
  Connections {
    target: root
    function onValueChanged() { picker.value = root.value }
  }

  implicitHeight: column.implicitHeight

  Column {
    id: column
    width: parent.width
    spacing: Style.spacing.labelGap

    Item {
      width: parent.width
      height: Math.max(labelText.implicitHeight, missingText.implicitHeight)

      Text {
        id: labelText
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        text: root.label
        color: root.foreground
        font.family: root.uiFont
        font.pixelSize: Style.font.body
        font.bold: true
      }

      Text {
        id: missingText
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
        textFormat: Text.PlainText
        visible: root.missing
        text: "not installed — using fallback"
        color: Commons.Color.urgent
        font.family: root.uiFont
        font.pixelSize: Style.font.caption
      }
    }

    SearchableDropdown {
      id: picker
      width: parent.width
      showLabel: false
      popupMinHeight: Style.space(240)
      options: root.options
      value: root.value
      foreground: root.foreground
      accent: root.accent
      fontFamily: root.uiFont
      onChanged: function(next) { root.changed(next) }
    }

    Text {
      width: parent.width
      textFormat: Text.PlainText
      text: root.previewText
      color: root.accent
      opacity: 0.92
      elide: Text.ElideRight
      font.family: root.previewFamily !== "" ? root.previewFamily : root.value
      font.pixelSize: root.previewSize
      font.bold: root.previewBold
      font.italic: root.previewItalic
      font.weight: root.previewBold ? Font.DemiBold : Font.Normal
    }
  }
}
