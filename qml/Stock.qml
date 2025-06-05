import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: section
    required property int productId
    readonly property var movements: { workshop.revision; return workshop.movements(productId) }
    Layout.fillWidth: true
    Label { text: "Estoque"; font.pixelSize: 20; font.bold: true; Layout.topMargin: 14 }
    Label { text: "Saldo atual: " + section.movements.reduce((sum, row) => sum + row.quantity, 0) }
    Entry { id: quantity; caption: "Quantidade (+ entrada / − saída)"; validator: IntValidator { bottom: -999999; top: 999999 } }
    Entry { id: reason; caption: "Motivo da movimentação" }
    onProductIdChanged: {
        quantity.text = ""
        reason.text = ""
    }
    Button {
        text: "Registrar movimento"
        enabled: !!Number(quantity.text) && reason.text.trim().length > 0
        onClicked: {
            if (workshop.adjustStock(section.productId, Number(quantity.text), reason.text)) {
                quantity.text = ""
                reason.text = ""
            }
        }
    }
    Repeater {
        model: section.movements
        delegate: Label {
            required property var modelData
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: modelData.created + "   " + (modelData.quantity > 0 ? "+" : "") + modelData.quantity + "   " + modelData.reason
        }
    }
}
