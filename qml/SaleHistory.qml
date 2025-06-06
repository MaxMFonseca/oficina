import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: history
    Layout.fillWidth: true
    function money(cents) { return (cents / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$") }
    Picker {
        id: sale
        caption: "Consultar venda registrada"
        options: { workshop.revision; return workshop.sales() }
    }
    readonly property var current: sale.options.find(row => row.id === sale.recordId)
    Label { visible: !!history.current; text: history.current?.created ?? "" }
    Repeater {
        model: { workshop.revision; return workshop.saleItems(sale.recordId) }
        delegate: Label {
            required property var modelData
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: modelData.description + "   " + modelData.quantity + " × " + history.money(modelData.cents)
                  + "   " + history.money(modelData.subtotal)
        }
    }
    Label {
        visible: !!history.current
        font.bold: true
        text: "Total da venda   " + history.money(history.current?.total ?? 0)
    }
}
