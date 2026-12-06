import QtQuick
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons

Item {
  id: root
  property color accent: Commons.Color.accent
  property string fontFamily: "Montserrat"
  // Clock.qml unloads this widget when disabled. Kept as a second gate so the
  // helper and timers also stay quiet if the widget is instantiated another
  // way (preview, manual test).
  property bool widgetEnabled: true
  property string condition: ""
  property string temperature: ""
  property string icon: ""

  Process {
    id: weatherProc
    running: root.widgetEnabled
    command: ["python3", Qt.resolvedUrl("get-weather.py").toString().replace("file://", "")]
    stdout: SplitParser {
      onRead: function(line) {
        var s = String(line).trim()
        if (!s) return
        var parts = s.split("|")
        if (parts.length >= 3) {
          var icon = String(parts[0])
          var condition = String(parts[1])
          var temperature = String(parts[2])
          // Only accept the helper's constrained output shape; never render
          // remote-controlled markup.
          if (!/^[^\r\n|]{1,8}$/.test(icon)) return
          if (!/^[A-Z0-9 ]{1,40}$/.test(condition)) return
          if (!/^-?\d+(?:\.\d+)?°C$/.test(temperature)) return
          root.icon = icon
          root.condition = condition
          root.temperature = temperature
        }
      }
    }
  }

  Timer {
    interval: 600000
    running: root.widgetEnabled
    repeat: true
    onTriggered: { if (!weatherProc.running) weatherProc.running = true }
  }

  // Safety net: the helper enforces its own 8s deadline, but don't leave a
  // stuck process running if that ever fails.
  Timer {
    interval: 15000
    running: root.widgetEnabled
    repeat: true
    onTriggered: {
      if (weatherProc.running) {
        weatherProc.running = false
        weatherProc.running = true
      }
    }
  }

  visible: root.condition !== "" && root.condition !== "--"

  implicitWidth: 150
  implicitHeight: 50

  Row {
    anchors.centerIn: parent
    spacing: 8

    Text {
      text: root.icon || "☀"
      textFormat: Text.PlainText
      font.pixelSize: 24
      color: root.accent
      anchors.verticalCenter: parent.verticalCenter
    }

    Column {
      anchors.verticalCenter: parent.verticalCenter
      spacing: 2

      Text {
        text: root.condition
        textFormat: Text.PlainText
        font.family: root.fontFamily
        font.pixelSize: 10
        font.weight: Font.DemiBold
        font.letterSpacing: 1
        color: Qt.rgba(1, 1, 1, 0.7)
      }

      Text {
        text: root.temperature
        textFormat: Text.PlainText
        font.family: root.fontFamily
        font.pixelSize: 12
        font.weight: Font.Bold
        color: "white"
      }
    }
  }
}