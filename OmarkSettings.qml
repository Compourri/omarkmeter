import QtQuick
import Quickshell
import Quickshell.Io

// Central configuration store for Omark Meter.
//
// One debuggable JSON object lives at ~/.config/omarkmeter/settings.json and is
// shared by the desktop service (Clock.qml) and the settings panel
// (SettingsPanel.qml). Both sides sit in the same Quickshell process but are
// separate component trees, so the file is the message between them: each
// instance watches it, and a save from the panel reaches the widgets within a
// frame. The same file is what survives a shell restart or a reboot.
//
// Reads are forgiving: a missing file, broken JSON, an unknown widget key or a
// font that has since been uninstalled all fall back to the documented
// defaults instead of leaving the desktop half-configured. Writes merge into
// whatever was already in the file, so keys a future version (or a hand edit)
// added are not thrown away by this one.
Item {
  id: root

  // ---------------------------------------------------------------- storage
  readonly property string configDir: {
    var base = Quickshell.env("XDG_CONFIG_HOME")
    if (!base) base = Quickshell.env("HOME") + "/.config"
    return base + "/omarkmeter"
  }
  readonly property string configPath: root.configDir + "/settings.json"

  // ------------------------------------------------------------------ state
  readonly property bool defaultWeatherEnabled: false
  readonly property bool defaultMediaEnabled: true
  readonly property bool defaultMetricsEnabled: true
  readonly property bool defaultVisualizerEnabled: true

  readonly property string defaultClockFont: "Montserrat"
  readonly property string defaultScriptFont: "Freehand"
  readonly property string defaultUiFont: "Montserrat"

  property bool weatherEnabled: root.defaultWeatherEnabled
  property bool mediaEnabled: root.defaultMediaEnabled
  property bool metricsEnabled: root.defaultMetricsEnabled
  property bool visualizerEnabled: root.defaultVisualizerEnabled

  property string clockFont: root.defaultClockFont
  property string scriptFont: root.defaultScriptFont
  property string uiFont: root.defaultUiFont

  // Last parsed document, unknown keys included. Saving clones this so a field
  // this version does not know about survives a toggle.
  property var document: ({})
  property bool loaded: false
  property bool fileInvalid: false
  property string error: ""
  property bool retried: false

  // ----------------------------------------------------------- bundled fonts
  FontLoader { id: montserratLoader; source: Qt.resolvedUrl("assets/Montserrat-SemiBold.otf") }
  FontLoader { id: freehandLoader; source: Qt.resolvedUrl("assets/Freehand-Regular.ttf") }

  readonly property string bundledClockFamily: montserratLoader.status === FontLoader.Ready && montserratLoader.name
    ? String(montserratLoader.name) : "Montserrat"
  readonly property string bundledScriptFamily: freehandLoader.status === FontLoader.Ready && freehandLoader.name
    ? String(freehandLoader.name) : "Freehand"

  // Read the loader's status in the binding so the picker fills in the bundled
  // families as soon as Qt has registered them.
  readonly property var fontChoices: root._buildFontChoices(montserratLoader.status, freehandLoader.status)

  function _buildFontChoices(clockStatus, scriptStatus) {
    var list = []
    var seen = Object.create(null)
    function add(name) {
      var text = String(name || "").replace(/^\s+|\s+$/g, "")
      if (!text) return
      var key = text.toLowerCase()
      if (seen[key]) return
      seen[key] = true
      list.push(text)
    }
    add(root.bundledClockFamily)
    add(root.bundledScriptFamily)
    var installed = []
    try { installed = Qt.fontFamilies() } catch (e) { installed = [] }
    for (var i = 0; i < installed.length; i++) add(installed[i])
    list.sort(function(left, right) {
      var a = String(left).toLowerCase()
      var b = String(right).toLowerCase()
      return a < b ? -1 : (a > b ? 1 : 0)
    })
    return list
  }

  function isFontAvailable(name) {
    var wanted = String(name || "").replace(/^\s+|\s+$/g, "").toLowerCase()
    if (!wanted) return false
    var list = root.fontChoices
    for (var i = 0; i < list.length; i++) {
      if (String(list[i]).toLowerCase() === wanted) return true
    }
    return false
  }

  // The friendly names used as defaults ("Montserrat", "Freehand") point at
  // whatever family name FontLoader reports, even when Qt exposes a slightly
  // different name for the same file.
  function canonicalFont(name) {
    var text = String(name || "").replace(/^\s+|\s+$/g, "")
    var lower = text.toLowerCase()
    if (lower === "montserrat") return root.bundledClockFamily
    if (lower === "freehand") return root.bundledScriptFamily
    return text
  }

  function effectiveFont(name, fallback) {
    var text = String(name || "").replace(/^\s+|\s+$/g, "")
    if (text) {
      if (root.isFontAvailable(text)) return root.canonicalFont(text)
      var alias = root.canonicalFont(text)
      if (root.isFontAvailable(alias)) return alias
    }
    return fallback
  }

  function fontMissing(name) {
    var text = String(name || "").replace(/^\s+|\s+$/g, "")
    if (!text) return false
    return !root.isFontAvailable(root.canonicalFont(text))
  }

  readonly property string effectiveClockFont: root.effectiveFont(root.clockFont, root.bundledClockFamily)
  readonly property string effectiveScriptFont: root.effectiveFont(root.scriptFont, root.bundledScriptFamily)
  readonly property string effectiveUiFont: root.effectiveFont(root.uiFont, root.bundledClockFamily)

  // --------------------------------------------------------------- reading
  function _asObject(value) {
    return (value && typeof value === "object" && !Array.isArray(value)) ? value : ({})
  }

  function _asBool(value, fallback) {
    return typeof value === "boolean" ? value : fallback
  }

  function _asFont(value, fallback) {
    if (typeof value !== "string") return fallback
    var text = value.replace(/^\s+|\s+$/g, "")
    return text === "" ? fallback : text
  }

  function absorb(text) {
    var raw = String(text || "")
    var parsed = null
    var valid = false
    if (raw.trim() !== "") {
      try {
        parsed = JSON.parse(raw)
        valid = !!parsed && typeof parsed === "object" && !Array.isArray(parsed)
      } catch (e) {
        valid = false
      }
    }

    root.fileInvalid = raw.trim() !== "" && !valid
    var data = valid ? parsed : ({})
    root.document = data

    var widgets = root._asObject(data.widgets)
    root.weatherEnabled = root._asBool(widgets.weather, root.defaultWeatherEnabled)
    root.mediaEnabled = root._asBool(widgets.media, root.defaultMediaEnabled)
    root.metricsEnabled = root._asBool(widgets.metrics, root.defaultMetricsEnabled)
    root.visualizerEnabled = root._asBool(widgets.visualizer, root.defaultVisualizerEnabled)

    var fonts = root._asObject(data.fonts)
    root.clockFont = root._asFont(fonts.clock, root.defaultClockFont)
    root.scriptFont = root._asFont(fonts.script, root.defaultScriptFont)
    root.uiFont = root._asFont(fonts.ui, root.defaultUiFont)

    root.loaded = true
  }

  // --------------------------------------------------------------- writing
  // First interaction guarantees the document has been read, even if the
  // panel was clicked before the file view finished its first pass. `text()`
  // is a blocking read on this FileView (blockLoading), so this cannot race a
  // late initial load onto a half-default document.
  function ensureLoaded() {
    if (!root.loaded) root.absorb(settingsFile.text())
  }

  function setWidget(name, enabled) {
    root.ensureLoaded()
    var next = !!enabled
    if (name === "weather") {
      if (root.weatherEnabled === next) return
      root.weatherEnabled = next
    } else if (name === "media") {
      if (root.mediaEnabled === next) return
      root.mediaEnabled = next
    } else if (name === "metrics") {
      if (root.metricsEnabled === next) return
      root.metricsEnabled = next
    } else if (name === "visualizer") {
      if (root.visualizerEnabled === next) return
      root.visualizerEnabled = next
    } else {
      return
    }
    root.save()
  }

  function setFont(name, family) {
    root.ensureLoaded()
    if (typeof family !== "string" || family.trim() === "") return
    var next = family.trim()
    if (name === "clock") {
      if (root.clockFont === next) return
      root.clockFont = next
    } else if (name === "script") {
      if (root.scriptFont === next) return
      root.scriptFont = next
    } else if (name === "ui") {
      if (root.uiFont === next) return
      root.uiFont = next
    } else {
      return
    }
    root.save()
  }

  function serialize() {
    var next = {}
    var source = root._asObject(root.document)
    // A JSON round-trip gives a detached copy while keeping unknown fields.
    try { next = JSON.parse(JSON.stringify(source)) } catch (e) { next = ({}) }
    next = root._asObject(next)

    next.version = 1

    var widgets = root._asObject(next.widgets)
    widgets.weather = root.weatherEnabled
    widgets.media = root.mediaEnabled
    widgets.metrics = root.metricsEnabled
    widgets.visualizer = root.visualizerEnabled
    next.widgets = widgets

    var fonts = root._asObject(next.fonts)
    fonts.clock = root.clockFont
    fonts.script = root.scriptFont
    fonts.ui = root.uiFont
    next.fonts = fonts

    return JSON.stringify(next, null, 2) + "\n"
  }

  function save() {
    var text = root.serialize()
    // Never touch the file when the on-disk content already says this.
    if (String(settingsFile.text() || "") === text) {
      root.document = JSON.parse(text)
      root.error = ""
      return
    }
    root.document = JSON.parse(text)
    root.retried = false
    settingsFile.setText(text)
  }

  function resetDefaults() {
    root.ensureLoaded()
    root.weatherEnabled = root.defaultWeatherEnabled
    root.mediaEnabled = root.defaultMediaEnabled
    root.metricsEnabled = root.defaultMetricsEnabled
    root.visualizerEnabled = root.defaultVisualizerEnabled
    root.clockFont = root.defaultClockFont
    root.scriptFont = root.defaultScriptFont
    root.uiFont = root.defaultUiFont
    root.save()
  }

  // A fresh install has no ~/.config/omarkmeter at all, and FileView will not
  // create it. Create it once at startup and reattach the view so its watchers
  // exist *before* the panel writes the first setting; otherwise the service
  // would watch nothing and the first toggle would only appear after a restart.
  // The same process backs the one-shot retry below if a save ever fails.
  property bool startupDirDone: false
  property bool retryPending: false

  Component.onCompleted: ensureDir.running = true

  Process {
    id: ensureDir
    command: ["mkdir", "-p", root.configDir]
    onExited: function(exitCode) {
      if (exitCode !== 0) {
        root.error = "Could not create " + root.configDir
        return
      }
      if (!root.startupDirDone) {
        root.startupDirDone = true
        var wanted = root.configPath
        settingsFile.path = ""
        settingsFile.path = wanted
      } else if (root.retryPending) {
        root.retryPending = false
        root.save()
      }
    }
  }

  FileView {
    id: settingsFile
    path: root.configPath
    watchChanges: true
    atomicWrites: true
    printErrors: false
    // Small local config: read it synchronously on first access so a click
    // can never race the initial load and write defaults over real settings.
    blockLoading: true
    onLoaded: root.absorb(text())
    onLoadFailed: root.absorb("")
    onFileChanged: reload()
    onSaved: {
      root.error = ""
      root.fileInvalid = false
    }
    onSaveFailed: {
      if (!root.retried) {
        root.retried = true
        root.retryPending = true
        ensureDir.running = true
        return
      }
      root.error = "Could not save " + root.configPath
      reload()
    }
  }
}
