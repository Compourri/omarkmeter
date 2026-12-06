import QtQuick
import qs.Ui

// A small gear in the bar. Omark Meter's settings panel is a separate panel
// plugin, so this button asks the shell to open it rather than hosting it.
BarWidget {
  id: root
  moduleName: "george.omarkmeter"

  function togglePanel() {
    // Same-process summon first, the way the built-in widgets do it. The
    // scoped shell facade can toggle this plugin's own panel, so no child
    // process is needed in the common case.
    if (root.bar && root.bar.shell && typeof root.bar.shell.toggle === "function"
        && root.bar.shell.toggle(root.moduleName, "{}")) return
    if (!root.bar || typeof root.bar.run !== "function") return
    root.bar.run("omarchy-shell shell toggle " + root.moduleName + " '{}'")
  }

  // WidgetButton already flips its own metrics for a vertical bar; mirror the
  // slot here so the cog keeps a square hit area on left/right bars too.
  implicitWidth: root.vertical ? root.barSize : button.implicitWidth
  implicitHeight: root.vertical ? root.barSize : button.implicitHeight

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
