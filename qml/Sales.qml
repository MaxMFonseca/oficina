import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: page
    property var cart: []
    function money(cents) { return (cents / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$") }
    spacing: 14
    Label { text: "Vendas de balcão"; font.pixelSize: 30; font.bold: true; color: "#193b32" }
    ScrollView {
        id: scroll
        Layout.fillWidth: true
        Layout.fillHeight: true
        contentWidth: availableWidth
        ColumnLayout {
            width: scroll.availableWidth
            spacing: 12
            Picker {
                id: customer
                caption: "Cliente"
                prompt: "Venda avulsa"
                options: { workshop.revision; return workshop.clients() }
            }
            ProductLine {
                id: line
                submit: (id, quantity) => {
                    const p = products.find(row => row.id === id)
                    page.cart = page.cart.concat([{product_id: id, name: p.description, cents: p.cents, quantity: quantity}])
                    return true
                }
            }
            Label { text: "Itens da venda"; font.bold: true; font.pixelSize: 20 }
            Repeater {
                model: page.cart
                delegate: RowLayout {
                    required property var modelData
                    required property int index
                    Layout.fillWidth: true
                    Label {
                        Layout.fillWidth: true
                        wrapMode: Text.Wrap
                        text: modelData.name + "   " + modelData.quantity + " × " + page.money(modelData.cents)
                    }
                    Label { text: page.money(modelData.quantity * modelData.cents) }
                    ToolButton { text: "Remover"; onClicked: page.cart = page.cart.filter((row, i) => i !== index) }
                }
            }
            Label {
                text: "Total   " + page.money(page.cart.reduce((sum, row) => sum + row.quantity * row.cents, 0))
                font.pixelSize: 22
                font.bold: true
            }
            Button {
                text: "Concluir venda"
                enabled: page.cart.length > 0
                onClicked: {
                    if (workshop.sell(customer.recordId, page.cart)) {
                        page.cart = []
                        customer.recordId = 0
                        receipt.text = "Venda registrada."
                    }
                }
            }
            SaleHistory { }
            Label { id: receipt; color: "#216855"; visible: text.length > 0 }
        }
    }
    onCartChanged: if (cart.length > 0) receipt.text = ""
}
