import QtQuick
import QtQuick.Controls as Controls
import Quickshell
import Quickshell.Io
import qs.Ui as Ui
import qs.Commons

Ui.Panel {
    id: root
    moduleName: "io.github.supergeoffofohio.baserowtasks"
    manageIpc: false
    implicitWidth: button.implicitWidth
    implicitHeight: button.implicitHeight
    property var rows: []
    property string message: ""
    property bool busy: false
    property string today: ""
    readonly property string helper: Quickshell.env("HOME") + "/.config/omarchy/plugins/" + moduleName + "/tasks.py"

    function execute(args) {
        today = Qt.formatDate(new Date(), "yyyy-MM-dd")
        if (busy) return
        busy = true
        worker.command = ["python3", helper].concat(args)
        worker.running = true
    }
    onOpenedChanged: if (opened) execute(["list"])

    Process {
        id: worker
        stdout: StdioCollector { id: output }
        onExited: function(code, status) {
            try {
                if (code !== 0) throw new Error("Task helper failed to run.")
                const result = JSON.parse(output.text)
                if (result.error) throw new Error(result.error)
                if (result.rows !== undefined) root.rows = result.rows
                else root.rows = root.rows.filter(r => r.id !== result.done)
                root.message = ""
            } catch (error) {
                root.message = error.message
            }
            root.busy = false
        }
    }
    Timer {
        interval: 30000
        running: root.opened
        repeat: true
        onTriggered: root.execute(["list"])
    }
    Ui.BarIconButton {
        id: button
        anchors.fill: parent
        bar: root.bar
        text: "☑"
        tooltipText: "Baserow Tasks"
        slotSize: Style.bar.iconSlot
        onPressed: root.toggle()
    }
    Ui.KeyboardPanel {
        id: popup
        anchorItem: button
        owner: root
        bar: root.bar
        open: root.opened
        focusTarget: body
        contentWidth: fittedContentWidth(Style.space(390))
        contentHeight: fittedContentHeight(Math.max(40, notice.height + list.contentHeight), Style.space(480))
        Column {
            id: body
            width: parent.width
            Keys.onEscapePressed: root.close()
            Text {
                id: notice
                width: parent.width
                height: text ? implicitHeight + 8 : 0
                color: root.barForeground
                textFormat: Text.PlainText
                wrapMode: Text.Wrap
                text: root.message || (root.rows.length ? "" : root.busy ? "Loading tasks…" : "No open tasks")
            }
            ListView {
                id: list
                width: parent.width
                height: Math.max(0, popup.contentHeight - notice.height)
                clip: true
                model: root.rows
                Controls.ScrollBar.vertical: Controls.ScrollBar {}
                delegate: Row {
                    id: taskRow
                    required property var modelData
                    readonly property bool overdue: modelData.due !== "" && modelData.due < root.today
                    width: list.width - 12
                    height: Math.max(36, title.implicitHeight + 8)
                    spacing: 8
                    Controls.CheckBox {
                        id: check
                        anchors.verticalCenter: parent.verticalCenter
                        enabled: !root.busy
                        nextCheckState: function() { return Qt.Unchecked }
                        Accessible.name: "Complete " + modelData.title
                        onClicked: root.execute(["done", String(modelData.id)])
                    }
                    Text {
                        id: title
                        width: parent.width - check.width - due.width - 16
                        anchors.verticalCenter: parent.verticalCenter
                        color: root.barForeground
                        wrapMode: Text.Wrap
                        textFormat: Text.PlainText
                        text: modelData.title
                    }
                    Text {
                        id: due
                        anchors.verticalCenter: parent.verticalCenter
                        color: taskRow.overdue ? Color.urgent : root.barForeground
                        font.bold: taskRow.overdue
                        text: modelData.due
                        textFormat: Text.PlainText
                    }
                }
            }
        }
    }
}
