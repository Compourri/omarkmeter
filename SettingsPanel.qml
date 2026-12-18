import QtQuick
import Quickshell
import Quickshell.Wayland
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Omark Meter settings, as an ordinary Omarchy panel plugin.
//
//   omarchy-shell george.omarkmeter settings
//   omarchy-shell shell toggle george.omarkmeter '{}'
//
// The desktop service (Clock.qml) owns the same plugin id and answers the
// `settings` verb, so the panel can be summoned even though it is only loaded
// on demand. Both sides share OmarkSettings.qml, which reads and writes
// ~/.config/omarkmeter/settings.json; no second Quickshell process exists.
Item {
  id: root

  property var shell: null
  property var manifest: null
  property bool opened: false

  readonly property string pluginId: manifest && manifest.id ? String(manifest.id) : "george.omarkmeter"
  readonly property color foreground: Commons.Color.popups.text
  readonly property color background: Commons.Color.popups.background
  readonly property color accent: Commons.Color.accent
  readonly property var borderSpec: Border.localOrSurfaceSpec("popups", "border", Commons.Color.popups.border, Commons.Color.popups.border, Math.max(1, Style.space(2)))

  OmarkSettings { id: settings }

  function open(payloadJson) {
    root.opened = true
    Qt.callLater(function() { if (root.opened) card.forceActiveFocus() })
  }

  function close() {
    root.opened = false
  }

  function dismiss() {
    if (!root.opened) return
    root.opened = false
    if (root.shell && typeof root.shell.hide === "function")
      root.shell.hide(root.pluginId)
  }

  function toggle() {
    if (root.opened) root.dismiss()
    else root.open("{}")
  }

  OverlayWindow {
    id: window
    shown: root.opened
    WlrLayershell.namespace: "george.omarkmeter-settings"

    Rectangle {
      anchors.fill: parent
      color: Commons.Color.menu.scrim
    }

    MouseArea {
      anchors.fill: parent
      onClicked: root.dismiss()
    }

    BorderSurface {
      id: card
      anchors.centerIn: parent
      width: Math.min(Style.space(560), parent.width - Style.gapsOut * 2)
      readonly property real desiredHeight: content.implicitHeight + contentTopInset + contentBottomInset
      height: Math.min(desiredHeight, parent.height - Style.gapsOut * 2)
      radius: Style.cornerRadius
      color: root.background
      borderSpec: root.borderSpec
      padding: Style.spacing.panelPadding
      focus: true
      activeFocusOnTab: true

      Keys.onEscapePressed: root.dismiss()

      // Keep clicks on the card from reaching the dismissing scrim behind it.
      MouseArea {
        anchors.fill: parent
        onClicked: {}
      }

      Flickable {
        id: flick
        anchors.fill: parent
        anchors.topMargin: card.contentTopInset
        anchors.rightMargin: card.contentRightInset
        anchors.bottomMargin: card.contentBottomInset
        anchors.leftMargin: card.contentLeftInset
        contentWidth: width
        contentHeight: content.implicitHeight
        clip: true
        boundsBehavior: Flickable.StopAtBounds
        flickableDirection: Flickable.VerticalFlick
        interactive: contentHeight > height

        Column {
          id: content
          width: flick.width
          spacing: Style.spacing.lg

          PanelHero {
            width: parent.width
            title: "Omark Meter"
            meta: "Settings"
            foreground: root.foreground
            fontFamily: settings.bundledClockFamily
            trailingControl: Component {
              Button {
                text: "Close"
                bordered: true
                foreground: root.foreground
                accent: root.accent
                fontFamily: Style.font.family
                onClicked: root.dismiss()
              }
            }
          }

          PanelSeparator { foreground: root.foreground }

          PanelSectionHeader {
            text: "WIDGETS"
            foreground: root.foreground
            fontFamily: Style.font.family
          }

          Toggle {
            width: parent.width
            label: "Weather (wttr.in)"
            description: "Fetches local conditions and temperature from wttr.in using your saved Omarchy location."
            checked: settings.weatherEnabled
            foreground: root.foreground
            accent: root.accent
            fontFamily: Style.font.family
            onClicked: settings.setWidget("weather", !settings.weatherEnabled)
          }

          Toggle {
            width: parent.width
            label: "Media"
            description: "Now-playing information from MPRIS players."
            checked: settings.mediaEnabled
            foreground: root.foreground
            accent: root.accent
            fontFamily: Style.font.family
            onClicked: settings.setWidget("media", !settings.mediaEnabled)
          }

          Toggle {
            width: parent.width
            label: "System monitor"
            description: "CPU, RAM, network and disk usage."
            checked: settings.metricsEnabled
            foreground: root.foreground
            accent: root.accent
            fontFamily: Style.font.family
            onClicked: settings.setWidget("metrics", !settings.metricsEnabled)
          }

          Toggle {
            width: parent.width
            label: "Audio visualizer"
            description: "Live frequency bars from the default audio sink."
            checked: settings.visualizerEnabled
            foreground: root.foreground
            accent: root.accent
            fontFamily: Style.font.family
            onClicked: settings.setWidget("visualizer", !settings.visualizerEnabled)
          }

          Text {
            width: parent.width
            textFormat: Text.PlainText
            text: "The clock is always shown."
            color: Qt.darker(root.foreground, 1.5)
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
          }

          PanelSeparator { foreground: root.foreground }

          PanelSectionHeader {
            text: "TYPOGRAPHY"
            foreground: root.foreground
            fontFamily: Style.font.family
          }

          FontSettingRow {
            width: parent.width
            label: "Main clock"
            value: settings.clockFont
            previewFamily: settings.effectiveClockFont
            previewText: "12:34"
            previewSize: Style.font.displayLarge
            options: settings.fontChoices
            missing: settings.fontMissing(settings.clockFont)
            foreground: root.foreground
            accent: root.accent
            uiFont: Style.font.family
            onChanged: function(family) { settings.setFont("clock", family) }
          }

          FontSettingRow {
            width: parent.width
            label: "Script overlay"
            value: settings.scriptFont
            previewFamily: settings.effectiveScriptFont
            previewText: "Tuesday"
            previewSize: Style.font.display
            options: settings.fontChoices
            missing: settings.fontMissing(settings.scriptFont)
            foreground: root.foreground
            accent: root.accent
            uiFont: Style.font.family
            onChanged: function(family) { settings.setFont("script", family) }
          }

          FontSettingRow {
            width: parent.width
            label: "General UI"
            value: settings.uiFont
            previewFamily: settings.effectiveUiFont
            previewText: "CPU 24%    RAM 61%"
            previewSize: Style.font.heading
            options: settings.fontChoices
            missing: settings.fontMissing(settings.uiFont)
            foreground: root.foreground
            accent: root.accent
            uiFont: Style.font.family
            onChanged: function(family) { settings.setFont("ui", family) }
          }

          PanelSeparator { foreground: root.foreground }

          Text {
            width: parent.width
            textFormat: Text.PlainText
            visible: settings.fileInvalid
            text: "settings.json could not be read — defaults are in use."
            color: Commons.Color.urgent
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          Text {
            width: parent.width
            textFormat: Text.PlainText
            visible: settings.error !== ""
            text: settings.error
            color: Commons.Color.urgent
            font.family: Style.font.family
            font.pixelSize: Style.font.caption
            wrapMode: Text.WordWrap
          }

          Column {
            width: parent.width
            spacing: Style.spacing.sm

            Button {
              text: "Reset to defaults"
              bordered: true
              foreground: root.foreground
              accent: root.accent
              fontFamily: Style.font.family
              onClicked: settings.resetDefaults()
            }

            Text {
              width: parent.width
              textFormat: Text.PlainText
              text: "Stored at ~/.config/omarkmeter/settings.json"
              color: Qt.darker(root.foreground, 1.5)
              font.family: Style.font.family
              font.pixelSize: Style.font.caption
              elide: Text.ElideMiddle
            }
          }
        }
      }
    }
  }
}
