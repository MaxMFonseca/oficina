import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: line
    required property var submit
    readonly property var products: {
        workshop.revision
        return workshop.products().map(p => Object.assign({}, p, {description: p.code + " · " + p.name, name: p.code + " · " + p.name + "  |  Estoque: " + p.stock}))
    }
    Layout.fillWidth: true
    Picker { id: product; caption: "Produto"; options: line.products }
    Label { text: "Quantidade" }
    SpinBox { id: quantity; from: 1; to: 9999; editable: true }
    Button {
        text: "Incluir produto"
        enabled: product.recordId > 0
        onClicked: {
            if (line.submit(product.recordId, quantity.value))
                line.clear()
        }
    }
    function clear() {
        product.recordId = 0
        quantity.value = 1
    }
}
