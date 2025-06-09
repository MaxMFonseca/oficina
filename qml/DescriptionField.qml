import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    required property string caption
    property alias text: editor.text
    property alias readOnly: editor.readOnly
    Layout.fillWidth: true
    spacing: 3

    Label { text: root.caption; color: "#44584e" }
    ScrollView {
        Layout.fillWidth: true
        Layout.preferredHeight: metrics.lineSpacing * 4 + editor.topPadding + editor.bottomPadding
        contentWidth: availableWidth
        ScrollBar.horizontal.policy: ScrollBar.AlwaysOff

        TextArea {
            id: editor
            Accessible.name: root.caption
            textFormat: TextEdit.PlainText
            wrapMode: TextEdit.Wrap
            selectByMouse: true
        }
    }
    FontMetrics { id: metrics; font: editor.font }
}
