import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: section
    required property int productId
    readonly property var movements: { workshop.revision; return workshop.movements(productId) }
    readonly property int units: Number(quantity.text)
    readonly property bool validAmount: units >= 1 && units <= 999999 && amount.cents >= 0
    readonly property bool perUnit: basis.currentIndex === 0
    Layout.fillWidth: true
    spacing: 8

    function money(cents) { return (cents / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$") }
    function amounts(units, total) {
        const prefix = total % units ? "≈ " : ""
        return prefix + money(Math.round(total / units)) + "/un.   ·   Total " + money(total)
    }

    Label { text: "Estoque"; font.pixelSize: 20; font.bold: true; Layout.topMargin: 14 }
    Label { text: "Saldo atual: " + section.movements.reduce((sum, row) => sum + row.quantity, 0) }
    GridLayout {
        Layout.fillWidth: true
        columns: width < 380 ? 1 : 2
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Label { text: "Movimento"; color: "#44584e" }
            ComboBox {
                id: direction
                Layout.fillWidth: true
                model: ["Entrada", "Saída"]
                Accessible.name: "Movimento"
            }
        }
        Entry { id: quantity; caption: "Quantidade"; inputMethodHints: Qt.ImhDigitsOnly; validator: RegularExpressionValidator { regularExpression: /[0-9]{1,6}/ } }
    }
    GridLayout {
        Layout.fillWidth: true
        columns: width < 380 ? 1 : 2
        ColumnLayout {
            Layout.fillWidth: true
            spacing: 3
            Label { text: "Informar valor"; color: "#44584e" }
            ComboBox {
                id: basis
                Layout.fillWidth: true
                model: ["Por unidade", "Valor total"]
                Accessible.name: "Informar valor"
            }
        }
        PriceField {
            id: amount
            caption: section.perUnit ? "Valor por unidade (R$)" : "Valor total (R$)"
            wholeDigits: section.perUnit ? 6 : 12
        }
    }
    Label {
        visible: section.validAmount
        text: visible ? section.amounts(section.units, section.perUnit ? amount.cents * section.units : amount.cents) : ""
    }
    Entry { id: reason; caption: "Motivo (opcional)" }
    onProductIdChanged: {
        direction.currentIndex = 0
        basis.currentIndex = 0
        quantity.text = ""
        amount.text = ""
        reason.text = ""
    }
    Button {
        text: direction.currentIndex === 0 ? "Registrar entrada" : "Registrar saída"
        enabled: section.validAmount
        onClicked: {
            const signedUnits = direction.currentIndex === 0 ? section.units : -section.units
            if (workshop.adjustStock(section.productId, signedUnits, reason.text, amount.cents, section.perUnit)) {
                quantity.text = ""
                amount.text = ""
                reason.text = ""
            }
        }
    }
    Label { visible: section.movements.length > 0; text: "Histórico de movimentações"; font.bold: true }
    Repeater {
        model: section.movements
        delegate: Label {
            required property var modelData
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            textFormat: Text.PlainText
            text: modelData.created + "   ·   " + (modelData.quantity > 0 ? "Entrada" : "Saída")
                  + " de " + Math.abs(modelData.quantity) + " un.   ·   " + modelData.reason + "\n"
                  + (modelData.has_amount ? section.amounts(Math.abs(modelData.quantity), modelData.total_cents)
                                          : "Valor não informado")
        }
    }
}
