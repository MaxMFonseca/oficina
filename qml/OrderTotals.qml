import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

Flow {
    id: summary
    required property var orders
    property string partsLabel: "Peças"
    Layout.fillWidth: true
    spacing: 8

    function amount(key) {
        return money(orders.reduce((sum, row) => sum + row[key], 0))
    }

    function money(cents) {
        return (cents / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$")
    }

    Label { text: "Total geral: " + summary.amount("total"); font.bold: true }
    Label { text: "Serviços: " + summary.amount("service_total") }
    Label { text: summary.partsLabel + ": " + summary.amount("product_total") }
    Label { text: "Valores externos: " + summary.amount("external_total") }
}
