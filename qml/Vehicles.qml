import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: section
    required property int clientId
    property var vehicles: { workshop.revision; return workshop.vehicles(clientId) }
    Layout.fillWidth: true
    spacing: 8
    property int editingId: 0
    onClientIdChanged: clear()
    function clear() {
        editingId = 0
        plate.text = ""
        modelName.text = ""
    }
    Label { text: "Veículos"; font.pixelSize: 20; font.bold: true; Layout.topMargin: 12 }
    Repeater {
        model: section.vehicles
        delegate: ItemDelegate {
            required property var modelData
            text: modelData.name
            highlighted: modelData.id === section.editingId
            onClicked: {
                section.editingId = modelData.id
                plate.text = modelData.plate
                modelName.text = modelData.model
            }
        }
    }
    Entry { id: plate; caption: "Placa" }
    Entry { id: modelName; caption: "Marca e modelo" }
    Button {
        text: section.editingId ? "Salvar veículo" : "Adicionar veículo"
        enabled: plate.text.trim().length > 0 && modelName.text.trim().length > 0
        onClicked: {
            const ok = section.editingId ? workshop.editVehicle(section.editingId, plate.text, modelName.text)
                                         : workshop.addVehicle(section.clientId, plate.text, modelName.text)
            if (ok)
                section.clear()
        }
    }
    Button { visible: section.editingId > 0; text: "Cancelar edição"; onClicked: section.clear() }
}
