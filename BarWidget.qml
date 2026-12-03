import QtQuick
import qs.Ui

// A small gear in the bar. Omark Meter's settings panel is a separate panel
// plugin, so this button asks the shell to open it rather than hosting it.
BarWidget {
  id: root
  moduleName: "george.omarkmeter"

  function togglePanel() {
    if (!root.bar || typeof root.bar.run !== "function") return
    root.bar.run("omarchy-shell shell toggle george.omarkmeter '{}'")
  }

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  WidgetButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: "\uf013"
    tooltipText: "Omark Meter settings"
    onPressed: function(mouseButton) {
      if (mouseButton === Qt.LeftButton) root.togglePanel()
    }
  }
}
