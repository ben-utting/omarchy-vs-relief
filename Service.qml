import QtQuick
import Quickshell
import Quickshell.Io
import Quickshell.Hyprland
import qs.Commons

// Keeps the filter applied: on shell start (login) and after every Hyprland
// config reload, which resets screen_shader. Exposes `omarchy-shell -q vs-relief
// <toggle|on|off|status>` for keybindings. Removing or disabling the plugin
// clears the shader without forgetting the user's on/off choice.
Item {
  id: root

  // Injected by omarchy-shell.
  property var shell: null

  readonly property string script: decodeURIComponent(String(Qt.resolvedUrl("bin/vs-relief")).replace(/^file:\/\//, ""))
  readonly property string statusPath: (Quickshell.env("XDG_STATE_HOME") || (Quickshell.env("HOME") + "/.local/state")) + "/vs-relief/status.json"

  property var queue: []

  function run(args, quiet) {
    queue.push({ args: args, quiet: quiet !== false })
    pump()
  }

  function pump() {
    if (runner.running || queue.length === 0) return
    var next = queue.shift()
    runner.environment = next.quiet ? { VS_RELIEF_QUIET: "1" } : {}
    runner.command = ["bash", root.script].concat(next.args)
    runner.running = true
  }

  Process {
    id: runner
    onExited: root.pump()
  }

  FileView {
    id: statusFile
    path: root.statusPath
    watchChanges: true
    printErrors: false
    blockLoading: true
    onFileChanged: reload()
  }

  Connections {
    target: Hyprland
    function onRawEvent(event) {
      if (event && String(event.name) === "configreloaded") root.run(["restore"])
    }
  }

  Component.onCompleted: run(["restore"])
  Component.onDestruction: Quickshell.execDetached(["bash", root.script, "clear"])

  ShellIpc {
    target: "vs-relief"

    function toggle(): void { root.run(["toggle"], false) }
    function on(): void { root.run(["on"], false) }
    function off(): void { root.run(["off"], false) }
    function status(): string { return statusFile.text() }
  }
}
