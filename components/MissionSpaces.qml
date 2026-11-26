pragma ComponentBehavior: Bound
import QtQuick
import Quickshell
import Quickshell.Hyprland
import qs.Commons as Commons

// Desktop snapshots share the existing compositor capture path. Never stream.
Rectangle {
  id: spaces
  required property var windows
  required property int selectedDesktop
  required property bool opened
  signal desktopSelected(int id)
  signal desktopActivated()
  color: Commons.Util.alpha(Commons.Color.background, 0.72)
  readonly property var desktops: {
    var ids = [selectedDesktop]
    var available = Hyprland.workspaces.values || []
    for (var i = 0; i < available.length; i++) {
      if (available[i].id > 0 && ids.indexOf(available[i].id) < 0) ids.push(available[i].id)
    }
    for (var j = 0; j < windows.length; j++) {
      if (windows[j].workspaceId > 0 && ids.indexOf(windows[j].workspaceId) < 0)
        ids.push(windows[j].workspaceId)
    }
    return ids.filter(function(id) { return id > 0 }).sort(function(a, b) { return a - b })
  }
  function stepDesktop(direction) {
    var index = desktops.indexOf(selectedDesktop)
    var next = Math.max(0, Math.min(desktops.length - 1, index + direction))
    if (desktops.length) desktopSelected(desktops[next])
  }
  QtObject {
    id: previewStyle
    readonly property bool windowMode: false
    readonly property int cornerRadius: Commons.Style.space(10)
    readonly property int previewInset: Commons.Style.space(2)
    readonly property int thumbnailWidth: 240
    readonly property int labelHeight: Commons.Style.space(28)
    readonly property string sessionWallpaper: Commons.Util.fileUrl(Quickshell.env("HOME") + "/.local/state/omarchy/current/background")
  }
  Flickable {
    id: scroll
    anchors { fill: parent; margins: Commons.Style.space(20) }
    contentWidth: desktopRow.width
    contentHeight: height
    clip: true
    boundsBehavior: Flickable.StopAtBounds
    flickableDirection: Flickable.HorizontalFlick
    function reveal() {
      var index = spaces.desktops.indexOf(spaces.selectedDesktop)
      if (index < 0) return
      var left = desktopRow.x + index * (desktopRow.cardWidth + desktopRow.spacing)
      contentX = Math.max(0, Math.min(contentWidth - width, left - (width - desktopRow.cardWidth) / 2))
    }
    onWidthChanged: Qt.callLater(reveal)
    Connections {
      target: spaces
      function onSelectedDesktopChanged() { Qt.callLater(scroll.reveal) }
      function onOpenedChanged() { if (spaces.opened) Qt.callLater(scroll.reveal) }
    }
    Row {
      id: desktopRow
      readonly property real cardWidth: Math.max(80, (scroll.height - previewStyle.labelHeight) * 16 / 9)
      x: Math.max(0, (scroll.width - width) / 2)
      height: scroll.height
      spacing: Commons.Style.space(24)
      Repeater {
        model: spaces.opened ? spaces.desktops : []
        delegate: Item {
          id: desktop
          required property int index
          required property int modelData
          width: desktopRow.cardWidth
          height: desktopRow.height
          readonly property var records: spaces.windows.filter(function(row) {
            return row.workspaceId === desktop.modelData && !row.minimized
          })
          WorkspaceCard {
            anchors.fill: parent
            groupData: ({ key: String(desktop.modelData), id: "Desktop " + desktop.modelData })
            windows: desktop.records
            presentation: previewStyle
            selected: spaces.selectedDesktop === desktop.modelData
            captureEnabled: spaces.opened && desktop.x + desktopRow.x + desktop.width > scroll.contentX &&
              desktop.x + desktopRow.x < scroll.contentX + scroll.width
            // A separate small budget for the desktop strip, including offscreen sources.
            captureStart: {
              var count = 0
              for (var i = 0; i < spaces.windows.length; i++) {
                var row = spaces.windows[i]
                if (row.workspaceId > 0 && row.workspaceId < desktop.modelData && !row.minimized) count++
              }
              return count
            }
            captureLimit: 12
            onActivated: {
              if (spaces.selectedDesktop === desktop.modelData) spaces.desktopActivated()
              else spaces.desktopSelected(desktop.modelData)
            }
          }
        }
      }
    }
  }
  Rectangle {
    anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
    height: Commons.Style.spacing.hairline
    color: Commons.Util.alpha(Commons.Color.foreground, 0.12)
  }
}
