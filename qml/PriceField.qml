import QtQuick

Entry {
    id: price
    inputMethodHints: Qt.ImhFormattedNumbersOnly
    caption: "Valor unitário (R$)"
    property int wholeDigits: 6
    readonly property var pattern: new RegExp("^[0-9]{1," + wholeDigits + "}([,.][0-9]{1,2})?$")
    validator: RegularExpressionValidator { regularExpression: price.pattern }
    readonly property real cents: pattern.test(text) ? Math.round(Number(text.replace(",", ".")) * 100) : -1
    function setAmount(amount) {
        text = amount === undefined ? "" : (amount / 100).toFixed(2).replace(".", ",")
    }
}
