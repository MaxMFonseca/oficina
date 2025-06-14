import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: panel
    required property int orderId
    required property bool editable
    readonly property var items: { workshop.revision; return workshop.orderItems(orderId) }
    function money(cents) { return (cents / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$") }
    Layout.fillWidth: true
    Label { text: "Itens da ordem"; font.bold: true; font.pixelSize: 20; Layout.topMargin: 12 }
    Repeater {
        model: panel.items
        delegate: RowLayout {
            required property var modelData
            Layout.fillWidth: true
            Label {
                Layout.fillWidth: true
                wrapMode: Text.Wrap
                textFormat: Text.PlainText
                text: modelData.is_external ? "Externo · " + modelData.description
                      : (modelData.product_id ? "Produto · " : "Serviço · ") + modelData.description
                        + "\n" + modelData.quantity + " × " + panel.money(modelData.cents)
            }
            Label { text: panel.money(modelData.subtotal) }
            ToolButton {
                visible: panel.editable
                text: "Remover"
                onClicked: workshop.removeItem(panel.orderId, modelData.id)
            }
        }
    }
    Label {
        Layout.alignment: Qt.AlignRight
        text: "Total   " + panel.money(panel.items.reduce((sum, row) => sum + row.subtotal, 0))
        font.bold: true
        font.pixelSize: 20
        color: "#216855"
    }
    ColumnLayout {
        visible: panel.editable
        Layout.fillWidth: true
        DescriptionField { id: description; caption: "Serviço executado" }
        PriceField { id: price }
        Label { text: "Quantidade" }
        SpinBox { id: quantity; from: 1; to: 9999; editable: true }
        Button {
            text: "Incluir serviço"
            enabled: description.text.trim().length > 0 && price.cents >= 0
            onClicked: {
                if (workshop.addService(panel.orderId, description.text, quantity.value, price.cents)) {
                    description.text = ""
                    price.text = ""
                    quantity.value = 1
                }
            }
        }
    }
    ProductLine {
        id: productLine
        visible: panel.editable
        submit: (id, quantity) => workshop.addOrderProduct(panel.orderId, id, quantity)
    }
    ColumnLayout {
        visible: panel.editable
        Layout.fillWidth: true
        DescriptionField { id: externalDescription; caption: "Descrição do valor externo" }
        PriceField { id: externalAmount; caption: "Valor externo (R$)" }
        Button {
            text: "Incluir valor externo"
            enabled: externalDescription.text.trim().length > 0 && externalAmount.cents >= 0
            onClicked: {
                if (workshop.addExternalCharge(panel.orderId, externalDescription.text, externalAmount.cents)) {
                    externalDescription.text = ""
                    externalAmount.text = ""
                }
            }
        }
    }
    onOrderIdChanged: {
        externalDescription.text = ""
        externalAmount.text = ""
        productLine.clear()
        description.text = ""
        price.text = ""
        quantity.value = 1
    }
}
