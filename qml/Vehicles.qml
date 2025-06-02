import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: section
    required property int clientId
    property var vehicles: { workshop.revision; return workshop.vehicles(clientId) }
    Layout.fillWidth: true
    spacing: 8
    onClientIdChanged: clear()
    function clear() {
        plate.text = ""
        modelName.text = ""
    }
    Label { text: "Veículos"; font.pixelSize: 20; font.bold: true; Layout.topMargin: 12 }
    Repeater {
        model: section.vehicles
        delegate: Label { required property var modelData; text: modelData.name }
    }
    Entry { id: plate; caption: "Placa" }
    Entry { id: modelName; caption: "Marca e modelo" }
    Button {
        text: "Adicionar veículo"
        enabled: plate.text.trim().length > 0 && modelName.text.trim().length > 0
        onClicked: {
            if (workshop.addVehicle(section.clientId, plate.text, modelName.text))
                section.clear()
        }
    }
}
