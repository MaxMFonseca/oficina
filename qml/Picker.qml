import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: field
    required property string caption
    required property var options
    property int recordId: 0
    property string prompt: "Selecione"
    Layout.fillWidth: true
    spacing: 3
    Label { text: field.caption; color: "#44584e" }
    ComboBox {
        Layout.fillWidth: true
        model: [{id: 0, name: field.prompt}].concat(field.options)
        textRole: "name"
        currentIndex: Math.max(0, model.findIndex(item => item.id === field.recordId))
        onActivated: index => field.recordId = model[index].id
    }
}
