import QtQuick

Entry {
    id: price
    caption: "Valor unitário (R$)"
    validator: RegularExpressionValidator { regularExpression: /[0-9]{1,6}([,.][0-9]{1,2})?/ }
    readonly property int cents: /^[0-9]{1,6}([,.][0-9]{1,2})?$/.test(text) ? Math.round(Number(text.replace(",", ".")) * 100) : -1
    function setAmount(amount) {
        text = amount === undefined ? "" : (amount / 100).toFixed(2).replace(".", ",")
    }
}
