import Quickshell
import Quickshell.Io
import Quickshell.Wayland
import QtQuick
import QtMultimedia
import qs.Commons
import qs.Ui
import "Model.js" as Model
import "Gradients.js" as Gradients

Item {
  id: root

  readonly property string home: Quickshell.env("HOME")
  readonly property string stateDirectory: home + "/.config/omarchy/backdrop"
  readonly property string statePath: stateDirectory + "/assignments.json"
  readonly property string currentBackgroundLink: home + "/.local/state/omarchy/current/background"

  property var configState: Model.emptyState()
  property var monitorLayout: []
  readonly property var gradientPresets: Gradients.gradients
  property string defaultBackground: ""

  // 视频壁纸支持：mp4 / mkv / mov / webm / m4v / avi
  function isVideoPath(path) {
    return /\.(mp4|mkv|mov|webm|m4v|avi)$/i.test(String(path || ""))
  }
  property string pickerScreenKey: ""
  property string filePickerScreenKey: ""
  property string colorPickerScreenKey: ""

  function keysForScreen(screen) {
    return Model.screenKeys(screen.name, screen.manufacturer, screen.model, screen.serialNumber)
  }

  function keyForScreen(screen) {
    var keys = keysForScreen(screen)
    return keys.length ? keys[0] : "unknown-display"
  }

  function assignmentForScreen(screen) {
    return Model.assignmentFor(configState, keysForScreen(screen))
  }

  function refreshMonitorLayout() {
    if (!monitorLayoutReader.running) monitorLayoutReader.running = true
  }

  function saveState(next) {
    configState = next
    stateFile.setText(JSON.stringify(next, null, 2) + "\n")
  }

  function setAssignment(key, assignment) {
    key = String(key || "").trim()
    assignment = Model.normalizeAssignment(assignment)
    if (!key || !assignment) return false

    var next = Model.parseState(JSON.stringify(configState))
    next.displays[key] = assignment
    saveState(next)
    return true
  }

  function clearAssignment(key) {
    key = String(key || "").trim()
    if (!key || !configState.displays[key]) return false

    var next = Model.parseState(JSON.stringify(configState))
    delete next.displays[key]
    saveState(next)
    return true
  }

  function applyThemePayload(colorsB64, shellB64) {
    if (colorsB64) Color.loadColors(Util.decodeBase64(colorsB64))
    if (shellB64) Color.loadShell(Util.decodeBase64(shellB64))
    Style.scheduleRefresh()
  }

  function chooseImageForKey(screenKey) {
    if (imagePicker.running) return
    pickerScreenKey = String(screenKey || "").trim()
    if (pickerScreenKey) imagePicker.running = true
  }

  function setColorForKey(screenKey, color) {
    return setAssignment(screenKey, { type: "color", color: color })
  }

  function pickColorForKey(screenKey) {
    if (colorPicker.running) return
    colorPickerScreenKey = String(screenKey || "").trim()
    if (colorPickerScreenKey) colorPicker.running = true
  }

  function gradientByName(name) {
    return Gradients.byName(String(name || ""))
  }

  function setGradientForKey(screenKey, name, angle) {
    var preset = gradientByName(name)
    if (!preset) return false
    return setAssignment(screenKey, {
      type: "gradient",
      name: preset.name,
      colors: preset.colors,
      angle: angle
    })
  }

  function chooseFileForKey(screenKey) {
    if (filePicker.running) return
    filePickerScreenKey = String(screenKey || "").trim()
    if (!filePickerScreenKey) return

    var url = String(Qt.resolvedUrl("file-picker.py"))
    var path = url.indexOf("file://") === 0
      ? decodeURIComponent(url.substring(7)) : decodeURIComponent(url)
    filePicker.command = ["/usr/bin/python3", path]  // 原为 "python3"，避免解析到无 GTK 的 mise python
    filePicker.running = true
  }

  Process {
    id: prepareStateDirectory
    command: ["bash", "-lc", '\n      mkdir -p "$HOME/.config/omarchy/backdrop"\n      old="$HOME/.config/omarchy/omosaic/assignments.json"\n      new="$HOME/.config/omarchy/backdrop/assignments.json"\n      [[ -e $new || ! -e $old ]] || cp "$old" "$new"\n    ']
    Component.onCompleted: running = true
    onExited: stateFile.reload()
  }

  // 官方背景接管：显式、可还原（市场审核要求）。
  // 接管（takeoverStock）记录先前的两个开关状态后停用它们；
  // 恢复（restoreStock）按记录精确还原，供卸载/放弃时使用。
  readonly property string takeoverPath: stateDirectory + "/takeover.json"
  property var takeoverState: ({ done: false, omarchyBackground: false, owed: false })
  readonly property bool takeoverDone: takeoverState && takeoverState.done === true
  property bool stockActive: false

  FileView {
    id: takeoverFile
    path: root.takeoverPath
    watchChanges: true
    printErrors: false
    onLoaded: {
      try { root.takeoverState = JSON.parse(takeoverFile.text()) }
      catch (e) { root.takeoverState = { done: false } }
    }
    onLoadFailed: root.takeoverState = { done: false }
    onFileChanged: reload()
  }

  Timer {
    id: stockWatch
    interval: 30000
    running: true
    repeat: true
    onTriggered: root.refreshStockState()
  }

  Component.onCompleted: root.refreshStockState()

  function refreshStockState() {
    stockCheck.running = true
  }

  function takeoverStock() {
    takeoverRunner.running = true
  }

  function restoreStock() {
    restoreRunner.running = true
  }

  Process {
    id: stockCheck
    command: ["bash", "-c", 'on=""; omarchy plugin list 2>/dev/null | awk \'$1=="omarchy.background" && $2=="enabled" {print "x"}\' | grep -q x && on=x; systemctl --user is-active owed.service 2>/dev/null | grep -qx active && on=x; echo "$on"']
    stdout: StdioCollector {
      onStreamFinished: root.stockActive = String(text || "").trim() != ""
    }
  }

  Process {
    id: takeoverRunner
    // 只在快照不存在时记录原始状态；已有快照时保留原始记录，仅再次停用
    command: ["bash", "-c", 'set -e\n      f="$HOME/.config/omarchy/backdrop/takeover.json"\n      mkdir -p "$HOME/.config/omarchy/backdrop"\n      if [ ! -f "$f" ]; then\n        ob=false; owen=false; owact=false\n        omarchy plugin list 2>/dev/null | awk \'$1=="omarchy.background" && $2=="enabled" {print 1}\' | grep -q 1 && ob=true\n        systemctl --user is-enabled owed.service 2>/dev/null | grep -qx enabled && owen=true\n        systemctl --user is-active owed.service 2>/dev/null | grep -qx active && owact=true\n        printf \'{"done": true, "takenAt": %s, "omarchyBackgroundEnabled": %s, "owedEnabled": %s, "owedActive": %s}\n\' "$(date +%s)" "$ob" "$owen" "$owact" > "$f"\n      fi\n      omarchy-shell -q shell setPluginEnabled omarchy.background false\n      systemctl --user disable --now owed.service 2>/dev/null\n      echo ok']
    onExited: root.refreshStockState()
  }

  Process {
    id: restoreRunner
    // 三个状态独立还原；全部验证通过才删除快照，失败则保留以便重试
    command: ["bash", "-c", 'f="$HOME/.config/omarchy/backdrop/takeover.json"\n      [ -f "$f" ] || exit 0\n      fail=0\n      if grep -q \'"omarchyBackgroundEnabled": *true\' "$f"; then\n        omarchy-shell -q shell setPluginEnabled omarchy.background true || fail=1\n      else\n        omarchy-shell -q shell setPluginEnabled omarchy.background false || fail=1\n      fi\n      if grep -q \'"owedEnabled": *true\' "$f"; then\n        systemctl --user enable owed.service || fail=1\n      else\n        systemctl --user disable owed.service || fail=1\n      fi\n      if grep -q \'"owedActive": *true\' "$f"; then\n        systemctl --user start owed.service || fail=1\n      else\n        systemctl --user stop owed.service || fail=1\n      fi\n      vf=0\n      if grep -q \'"omarchyBackgroundEnabled": *true\' "$f"; then\n        omarchy plugin list 2>/dev/null | awk \'$1=="omarchy.background" && $2=="enabled" {print 1}\' | grep -q 1 || vf=1\n      else\n        omarchy plugin list 2>/dev/null | awk \'$1=="omarchy.background" && $2=="enabled" {print 1}\' | grep -q 1 && vf=1\n      fi\n      if grep -q \'"owedEnabled": *true\' "$f"; then\n        systemctl --user is-enabled owed.service 2>/dev/null | grep -qx enabled || vf=1\n      else\n        systemctl --user is-enabled owed.service 2>/dev/null | grep -qx enabled && vf=1\n      fi\n      if grep -q \'"owedActive": *true\' "$f"; then\n        systemctl --user is-active owed.service 2>/dev/null | grep -qx active || vf=1\n      else\n        systemctl --user is-active owed.service 2>/dev/null | grep -qx active && vf=1\n      fi\n      if [ "$vf" = 0 ]; then rm -f "$f"; echo ok; else echo "restore-incomplete"; exit 1; fi']
    onExited: root.refreshStockState()
  }

  FileView {
    id: stateFile
    path: root.statePath
    watchChanges: true
    printErrors: false
    onLoaded: root.configState = Model.parseState(text())
    onLoadFailed: root.configState = Model.emptyState()
    onFileChanged: reload()
  }

  // GTK's native dialog can abort when hosted inside Quickshell's Qt process.
  // Run it as a tiny helper so a portal/GTK failure cannot take down the shell.
  Process {
    id: filePicker
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var path = String(text || "").trim()
        if (path && root.filePickerScreenKey)
          root.setAssignment(root.filePickerScreenKey, { type: "image", path: path })
        root.filePickerScreenKey = ""
      }
    }
    onRunningChanged: if (!running && filePickerScreenKey) filePickerScreenKey = ""
  }

  Process {
    id: colorPicker
    // Hyprpicker 0.4.7 produces no captured stdout when launched directly
    // from Quickshell. Autocopy the result and print it back through a shell.
    command: ["bash", "-lc", "hyprpicker --autocopy --format=hex --no-fancy --quiet >/dev/null && wl-paste --no-newline"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: {
        var output = String(text || "")
        var match = output.match(/#[0-9a-fA-F]{6}([0-9a-fA-F]{2})?/)
        var color = match ? Model.normalizeColor(match[0]) : ""
        var screenKey = root.colorPickerScreenKey
        root.colorPickerScreenKey = ""
        if (color && screenKey) {
          root.setColorForKey(screenKey, color)
        } else {
          console.warn("backdrop color picker returned no usable color:", output.trim())
        }
      }
    }
  }

  Process {
    id: monitorLayoutReader
    command: ["hyprctl", "monitors", "-j"]
    stdout: StdioCollector {
      waitForEnd: true
      onStreamFinished: root.monitorLayout = Model.parseMonitorLayout(text)
    }
  }

  Connections {
    target: Quickshell
    function onScreensChanged() { root.refreshMonitorLayout() }
  }

  Timer {
    interval: 5000
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: root.refreshMonitorLayout()
  }

  Process {
    id: backgroundReader
    command: ["readlink", "-f", root.currentBackgroundLink]
    stdout: StdioCollector {
      onStreamFinished: {
        var path = String(text || "").trim()
        if (path) root.defaultBackground = path
      }
    }
  }

  Timer {
    interval: 1500
    repeat: true
    running: true
    triggeredOnStart: true
    onTriggered: if (!backgroundReader.running) backgroundReader.running = true
  }

  Process {
    id: imagePicker
    command: ["bash", "-lc", '\n      dirs=()\n      while IFS= read -r -d "" dir; do dirs+=("$dir"); done < <(\n        find /usr/share/omarchy/themes "$HOME/.config/omarchy/themes" \\\n          -mindepth 2 -maxdepth 2 -type d -name backgrounds -print0 2>/dev/null\n        find "$HOME/.config/omarchy/backgrounds" \\\n          -mindepth 1 -maxdepth 1 -type d -print0 2>/dev/null\n      )\n      (( ${#dirs[@]} )) || exit 1\n      omarchy-menu-images --show-labels --filterable --lazy-thumbnails "${dirs[@]}"\n    ']
    stdout: StdioCollector {
      onStreamFinished: {
        var path = String(text || "").trim()
        if (path && root.pickerScreenKey)
          root.setAssignment(root.pickerScreenKey, { type: "image", path: path })
      }
    }
  }

  IpcHandler {
    // Keep Omarchy's stock target and methods so theme commands continue to work
    // when this replacement service is enabled.
    target: "background"

    function refresh(): void {
      if (!backgroundReader.running) backgroundReader.running = true
    }

    function set(path: string): void { root.defaultBackground = path }
    function setInstant(path: string): void { root.defaultBackground = path }
    // 兼容 Omarchy 4.6 shell 的 BackgroundSwitch 接口
    function setBackground(path: string, withIntro: bool): void { root.defaultBackground = path }
    function transition(fromPath: string, path: string): void { root.defaultBackground = path }

    function themeTransition(fromPath: string, path: string, finalPath: string,
                             colorsB64: string, shellB64: string): void {
      root.defaultBackground = finalPath || path
      root.applyThemePayload(colorsB64, shellB64)
    }

    function setForScreen(screenKey: string, path: string): string {
      return root.setAssignment(screenKey, { type: "image", path: path }) ? "ok" : "invalid"
    }

    function setColorForScreen(screenKey: string, color: string): string {
      return root.setAssignment(screenKey, { type: "color", color: color }) ? "ok" : "invalid"
    }

    function clearForScreen(screenKey: string): string {
      return root.clearAssignment(screenKey) ? "ok" : "missing"
    }

    function assignments(): string {
      return JSON.stringify(root.configState)
    }

    function layout(): string {
      return JSON.stringify(root.monitorLayout)
    }

    // 显式接管 / 还原官方背景（记录并还原用户先前的开关状态）
    function takeover(): string {
      root.takeoverStock()
      return "ok"
    }

    function restoreStockBackground(): string {
      root.restoreStock()
      return "ok"
    }

    function stockState(): string {
      return JSON.stringify({ stockActive: root.stockActive, takeoverDone: root.takeoverDone })
    }
  }

  Variants {
    model: Quickshell.screens

    PanelWindow {
      id: panel
      required property var modelData
      screen: modelData
      visible: true  // 原为 !remapGuard.remapping（ScreenMoveRemap 已移除）
      anchors { top: true; bottom: true; left: true; right: true }
      color: "transparent"

      property var assignment: root.assignmentForScreen(modelData)
      property bool solid: assignment && assignment.type === "color"
      property bool gradientSurface: assignment && assignment.type === "gradient"
      property string imagePath: assignment && assignment.type === "image"
        ? assignment.path : root.defaultBackground
      property bool videoPath: root.isVideoPath(imagePath)

      // ScreenMoveRemap 需要更新版本的 Quickshell，当前 0.3.2 不支持，暂时移除
      // ScreenMoveRemap {
      //   id: remapGuard
      //   window: panel
      // }

      WlrLayershell.namespace: "backdrop-background"
      WlrLayershell.layer: WlrLayer.Background
      WlrLayershell.keyboardFocus: WlrKeyboardFocus.None
      exclusionMode: ExclusionMode.Ignore

      Rectangle {
        anchors.fill: parent
        color: panel.solid ? panel.assignment.color : "#000000"
      }

      GradientSurface {
        anchors.fill: parent
        visible: panel.gradientSurface
        colors: panel.gradientSurface ? panel.assignment.colors : []
        angle: panel.gradientSurface ? panel.assignment.angle : 0
      }

      Image {
        anchors.fill: parent
        visible: !panel.solid && !panel.gradientSurface && !panel.videoPath && panel.imagePath !== ""
        source: visible ? Util.fileUrl(panel.imagePath) : ""
        fillMode: Image.PreserveAspectCrop
        asynchronous: true
        cache: true
        smooth: true
        mipmap: true
      }

      // 视频壁纸：循环、静音播放，裁剪填满屏幕
      VideoOutput {
        id: videoOutput
        anchors.fill: parent
        visible: !panel.solid && !panel.gradientSurface && panel.videoPath
        fillMode: VideoOutput.PreserveAspectCrop
      }

      MediaPlayer {
        id: mediaPlayer
        source: videoOutput.visible ? Util.fileUrl(panel.imagePath) : ""
        videoOutput: videoOutput
        loops: MediaPlayer.Infinite
        autoPlay: true
        audioOutput: AudioOutput { muted: true }
      }

    }
  }
}
