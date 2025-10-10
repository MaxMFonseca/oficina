import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    property string caption
    property alias text: field.text
    property alias inputMethodHints: field.inputMethodHints
    property alias validator: field.validator
    property alias placeholderText: field.placeholderText
    Layout.fillWidth: true
    spacing: 3
    Label { text: parent.caption; color: "#44584e" }
    TextField {
        id: field
        Layout.fillWidth: true
        selectByMouse: true
        maximumLength: 240
    }
}
