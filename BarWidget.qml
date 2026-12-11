import QtQuick
import Quickshell
import Quickshell.Io
import qs.Commons
import qs.Commons as Commons
import qs.Ui

// Bar icon for VS Relief. Left click opens the settings panel, right click
// toggles the filter. State lives in bin/vs-relief; this widget renders the
// status file it writes and calls it for every change.
Panel {
  id: root
  moduleName: "ben-utting.vs-relief"
  ipcTarget: "vs-relief-panel"

  Commons.Translations { id: strings; directory: Qt.resolvedUrl("i18n") }

  readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("bin/vs-relief")).replace(/^file:\/\//, ""))
  readonly property string statusPath: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/vs-relief/status.json"

  property bool enabled: false
  property int opacityLevel: 16
  property int speed: 10
  property string pattern: "bw"
  property string tint: "off"
  property int tintStrength: 5
  property int soften: 0

  readonly property var patterns: ["bw", "pixelated", "dots", "colour"]
  readonly property var tints: ["off", "rose", "yellow", "blue"]

  function parseStatus(text) {
    try {
      var s = JSON.parse(text)
      root.enabled = s.enabled === true
      var o = Number(s.opacity)
      if (o >= 0 && o <= 16) root.opacityLevel = Math.round(o)
      var sp = Number(s.speed)
      if (sp >= 0 && sp <= 20) root.speed = Math.round(sp)
      if (root.patterns.indexOf(String(s.pattern)) !== -1) root.pattern = String(s.pattern)
      if (root.tints.indexOf(String(s.tint)) !== -1) root.tint = String(s.tint)
      var ts = Number(s.tintStrength)
      if (ts >= 1 && ts <= 10) root.tintStrength = Math.round(ts)
      var so = Number(s.soften)
      if (so >= 0 && so <= 10) root.soften = Math.round(so)
    } catch (e) {
      // Ignore a half-written or missing file; the next write corrects it.
    }
  }

  property var queue: []

  function run(args) {
    queue.push(args)
    pump()
  }

  function pump() {
    if (runner.running || queue.length === 0) return
    runner.command = ["bash", root.script].concat(queue.shift())
    runner.running = true
  }

  Process {
    id: runner
    environment: ({ VS_RELIEF_QUIET: "1" })
    onExited: root.pump()
  }

  FileView {
    id: statusFile
    path: root.statusPath
    watchChanges: true
    printErrors: false
    onFileChanged: reload()
    onLoaded: root.parseStatus(text())
  }

  Component.onCompleted: run(["status"])

  implicitWidth: button.implicitWidth
  implicitHeight: button.implicitHeight

  BarIconButton {
    id: button
    anchors.fill: parent
    bar: root.bar
    text: root.enabled ? "󰈈" : "󰈉"
    opacity: root.enabled ? 1 : 0.55
    tooltipText: root.opened ? "" : (root.enabled ? strings.t("tooltip.on") : strings.t("tooltip.off"))
    onPressed: function(b) {
      if (b === Qt.RightButton) root.run(["toggle"])
      else root.toggle()
    }
  }

  KeyboardPanel {
    id: panel
    anchorItem: button
    owner: root
    bar: root.bar
    open: root.opened
    focusTarget: panel.loadedContent
    contentWidth: panel.fittedContentWidth(Style.space(340))
    contentHeight: panel.fittedContentHeight(panel.loadedContentHeight)

    content: PanelKeyCatcher {
      anchors.fill: parent
      implicitHeight: column.implicitHeight
      onCloseRequested: root.close()
      onTabRequested: function(direction) { root.switchPanel(direction) }

      Column {
        id: column
        anchors.left: parent.left
        anchors.right: parent.right
        anchors.top: parent.top
        spacing: Style.space(14)

        // ---------- On / off ----------
        Item {
          width: parent.width
          implicitHeight: Math.max(titleText.implicitHeight, enableSwitch.implicitHeight)

          Text {
            id: titleText
            textFormat: Text.PlainText
            text: strings.t("title")
            color: root.bar.foreground
            font.family: root.bar.fontFamily
            font.pixelSize: Style.font.body
            font.bold: true
            anchors.left: parent.left
            anchors.verticalCenter: parent.verticalCenter
          }

          ToggleSwitch {
            id: enableSwitch
            checked: root.enabled
            foreground: root.bar.foreground
            anchors.right: parent.right
            anchors.verticalCenter: parent.verticalCenter
            onToggled: root.run([root.enabled ? "off" : "on"])
          }
        }

        PanelSeparator { foreground: root.bar.foreground }

        // ---------- Opacity ----------
        SliderRow {
          label: strings.t("opacity")
          minimum: 0
          maximum: 16
          value: root.opacityLevel
          valueText: function(v) {
            return Math.round(v) === 0 ? strings.t("off") : Commons.I18n.formatNumber(Math.round(v))
          }
          onCommitted: function(v) { root.run(["set", "opacity", String(Math.round(v))]) }
        }

        // ---------- Speed ----------
        SliderRow {
          label: strings.t("speed")
          minimum: 0
          maximum: 20
          value: root.speed
          valueText: function(v) {
            return Math.round(v) === 0 ? strings.t("speed.still") : Commons.I18n.formatNumber(Math.round(v))
          }
          onCommitted: function(v) { root.run(["set", "speed", String(Math.round(v))]) }
        }

        // ---------- Pattern ----------
        Column {
          width: parent.width
          spacing: Style.space(8)

          PanelSectionHeader {
            text: strings.t("pattern")
            foreground: root.bar.foreground
            fontFamily: root.bar.fontFamily
          }

          ButtonGroup {
            width: parent.width
            focusable: false
            foreground: root.bar.foreground
            fontFamily: root.bar.fontFamily
            fontSize: Style.font.bodySmall
            value: root.pattern
            options: root.patterns.map(function(p) { return { value: p, label: strings.t("pattern." + p) } })
            onChanged: function(v) { root.run(["set", "pattern", v]) }
          }
        }

        PanelSeparator { foreground: root.bar.foreground }

        // ---------- Colour tint ----------
        Column {
          width: parent.width
          spacing: Style.space(8)

          PanelSectionHeader {
            text: strings.t("tint")
            foreground: root.bar.foreground
            fontFamily: root.bar.fontFamily
          }

          ButtonGroup {
            width: parent.width
            focusable: false
            foreground: root.bar.foreground
            fontFamily: root.bar.fontFamily
            fontSize: Style.font.bodySmall
            value: root.tint
            options: root.tints.map(function(t) { return { value: t, label: strings.t("tint." + t) } })
            onChanged: function(v) { root.run(["set", "tint", v]) }
          }
        }

        SliderRow {
          visible: root.tint !== "off"
          label: strings.t("tintStrength")
          minimum: 1
          maximum: 10
          value: root.tintStrength
          valueText: function(v) { return Commons.I18n.formatNumber(Math.round(v)) }
          onCommitted: function(v) { root.run(["set", "tintstrength", String(Math.round(v))]) }
        }

        // ---------- Soften contrast ----------
        SliderRow {
          label: strings.t("soften")
          minimum: 0
          maximum: 10
          value: root.soften
          valueText: function(v) {
            return Math.round(v) === 0 ? strings.t("off") : Commons.I18n.formatNumber(Math.round(v))
          }
          onCommitted: function(v) { root.run(["set", "soften", String(Math.round(v))]) }
        }

        PanelSeparator { foreground: root.bar.foreground }

        Text {
          width: parent.width
          textFormat: Text.PlainText
          wrapMode: Text.WordWrap
          text: strings.t("recordingNote")
          color: root.bar.foreground
          opacity: 0.6
          font.family: root.bar.fontFamily
          font.pixelSize: Style.font.caption
        }
      }
    }
  }

  component SliderRow: Column {
    id: row
    property string label: ""
    property real minimum: 0
    property real maximum: 1
    property real value: 0
    property var valueText: function(v) { return String(v) }
    signal committed(real value)

    width: parent ? parent.width : 0
    spacing: Style.space(6)

    Item {
      width: parent.width
      implicitHeight: Math.max(header.implicitHeight, readout.implicitHeight)

      PanelSectionHeader {
        id: header
        text: row.label
        foreground: root.bar.foreground
        fontFamily: root.bar.fontFamily
        anchors.left: parent.left
        anchors.verticalCenter: parent.verticalCenter
      }

      Text {
        id: readout
        textFormat: Text.PlainText
        text: row.valueText(slider.dragging ? slider.liveValue : row.value)
        color: Qt.darker(root.bar.foreground, 1.4)
        font.family: root.bar.fontFamily
        font.pixelSize: Style.font.caption
        font.bold: true
        anchors.right: parent.right
        anchors.verticalCenter: parent.verticalCenter
      }
    }

    PanelSlider {
      id: slider
      bar: root.bar
      width: parent.width
      minimum: row.minimum
      maximum: row.maximum
      step: 1
      integer: true
      value: row.value
      onReleased: function(v) { row.committed(v) }
    }
  }
}
