import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import qs.Commons
import qs.Commons as Commons

// Service entry point for george.omarkmeter
// Renders a Robik-inspired clock and its optional widgets on WlrLayer.Background
// per monitor. Widget visibility and fonts come from
// ~/.config/omarkmeter/settings.json, edited through SettingsPanel.qml.

Item {
  id: root

  // Injected by omarchy-shell when this file is loaded as a plugin service.
  property var shell: null
  property var manifest: null
  readonly property string pluginId: manifest && manifest.id ? String(manifest.id) : "george.omarkmeter"

  // User configuration lives in ~/.config/omarkmeter/settings.json. One
  // instance here is shared by every monitor's panel below.
  OmarkSettings { id: settings }

  // Single clock drives every screen — avoids per-panel drift
  // Minutes precision: HH:mm only needs minute ticks (60x fewer wakeups than Seconds)
  SystemClock {
    id: sysClock
    precision: SystemClock.Minutes
  }
  property date now: sysClock.date

  // Optional positioning nudges if wallpaper focal point clashes.
  // Center is true Robik, but expose offsets so user can reposition without code patch.
  property int offsetX: 0
  property int offsetY: -40

  function openSelector() {
    if (!bgSwitchProc.running) bgSwitchProc.running = true
  }
  function openThemeSwitcher() {
    if (!themeSwitchProc.running) themeSwitchProc.running = true
  }

  // The settings panel is an on-demand plugin entry point with the same id as
  // this service. Going through the host keeps one window, one lifecycle.
  function openSettings() {
    if (!root.shell) return false
    if (typeof root.shell.isPluginOpen === "function" && root.shell.isPluginOpen(root.pluginId)) return true
    return typeof root.shell.summon === "function" ? root.shell.summon(root.pluginId, "{}") : false
  }
  function toggleSettings() {
    if (!root.shell || typeof root.shell.toggle !== "function") return false
    return root.shell.toggle(root.pluginId, "{}")
  }

  ShellIpc {
    target: root.pluginId
    function settings(): string { return root.openSettings() ? "ok" : "unknown" }
    function toggle(): string { return root.toggleSettings() ? "ok" : "unknown" }
  }

  // user-visible notifier for Process failures (falls back to console if notify-send missing)
  Process {
    id: notifier
    command: []
  }

  function notifyFail(title, msg) {
    console.warn("[omarkmeter]", title + ":", msg)
    // Quickshell.execDetached if available, else reuse notifier Process with notify-send
    if (typeof Quickshell.execDetached === "function") {
      try { Quickshell.execDetached(["notify-send", "-u", "low", "Omark Meter", title + " — " + msg]); return } catch (e) {}
    }
    notifier.command = ["notify-send", "-u", "low", "Omark Meter", title + " — " + msg]
    notifier.running = true
  }

  Process {
    id: bgSwitchProc
    command: ["bash", "-c", "background=$(omarchy-theme-bg-switcher); [[ -n $background ]] && omarchy-theme-bg-set \"$background\""]
    onExited: function(exitCode) {
      if (exitCode !== 0) root.notifyFail("bg switcher failed", "exit " + exitCode + " — is omarchy-theme-bg-switcher installed?")
    }
  }
  Process {
    id: themeSwitchProc
    command: ["bash", "-c", "theme=$(omarchy-theme-switcher); [[ -n $theme ]] && omarchy-theme-set \"$theme\" >/dev/null 2>&1 &"]
    onExited: function(exitCode) {
      if (exitCode !== 0) root.notifyFail("theme switcher failed", "exit " + exitCode)
    }
  }

  Component.onDestruction: {
    if (bgSwitchProc.running) bgSwitchProc.running = false
    if (themeSwitchProc.running) themeSwitchProc.running = false
    if (notifier.running) notifier.running = false
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: panel
      required property var modelData
      screen: modelData

      // Full-screen background layer — coexists with omarchy.background
      // If hidden behind wallpaper on your compositor, change Background -> Bottom.
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"
      exclusionMode: ExclusionMode.Ignore
      visible: true

      WlrLayershell.namespace: "george.omarkmeter"
      WlrLayershell.layer: WlrLayer.Background
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None

      // Keep composition enabled — Background layer has lost buffers when disabled (see Background.qml:202)
      // Center the clock. offsets let user shift off true center if needed.
      Item {
        anchors.fill: parent

        RobikClock {
          id: clock
          anchors.centerIn: parent
          anchors.horizontalCenterOffset: root.offsetX
          anchors.verticalCenterOffset: root.offsetY
          date: root.now
          // theme-following accent per user choice
          accent: Commons.Color.accent
          clockFontFamily: settings.effectiveClockFont
          scriptFontFamily: settings.effectiveScriptFont
        }

        // Weather Widget (top-left above time as in mock-up)
        // active:false destroys the item, so its Process and timers stop and
        // it takes no space. Re-enabling creates a fresh widget.
        Loader {
          id: weatherLoader
          active: settings.weatherEnabled
          source: Qt.resolvedUrl("WeatherWidget.qml")
          anchors.horizontalCenter: clock.horizontalCenter
          anchors.horizontalCenterOffset: -200
          anchors.bottom: clock.top
          anchors.bottomMargin: 20
          onLoaded: item.fontFamily = Qt.binding(function() { return settings.effectiveUiFont })
        }

        // Media Widget (top-right balanced)
        Loader {
          id: mediaLoader
          active: settings.mediaEnabled
          source: Qt.resolvedUrl("MediaWidget.qml")
          anchors.horizontalCenter: clock.horizontalCenter
          anchors.horizontalCenterOffset: 200
          anchors.bottom: clock.top
          anchors.bottomMargin: 20
          onLoaded: item.fontFamily = Qt.binding(function() { return settings.effectiveUiFont })
        }

        // Visualizer: mpris/pipewire-driven bars at bottom (Robik bottom waveform)
        Loader {
          id: visualizerLoader
          active: settings.visualizerEnabled
          source: Qt.resolvedUrl("VisualizerWidget.qml")
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.bottom: parent.bottom
          anchors.bottomMargin: 60
        }

        // Metrics: HDD/RAM/CPU/network sparklines below clock
        Loader {
          id: metricsLoader
          active: settings.metricsEnabled
          source: Qt.resolvedUrl("MetricsWidget.qml")
          anchors.horizontalCenter: parent.horizontalCenter
          anchors.top: clock.bottom
          anchors.topMargin: 24
          onLoaded: item.fontFamily = Qt.binding(function() { return settings.effectiveUiFont })
        }
      }

      MouseArea {
        anchors.fill: parent
        acceptedButtons: Qt.LeftButton | Qt.RightButton
        // true so single-clicks pass through to omarchy.background / other Background widgets;
        // double-click is still consumed via mouse.accepted = true
        propagateComposedEvents: true
        onDoubleClicked: function(mouse) {
          // Left double-click still opens the background switcher and right
          // still opens the theme switcher. Ctrl+left is the added, opt-in
          // route to Omark Meter's own settings panel.
          if (mouse.button === Qt.LeftButton && (mouse.modifiers & Qt.ControlModifier)) root.openSettings()
          else if (mouse.button === Qt.RightButton) root.openThemeSwitcher()
          else root.openSelector()
          mouse.accepted = true
        }
      }
    }
  }

}
