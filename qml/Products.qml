import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RecordPage {
    id: page
    title: "Produtos"
    singular: "Produto"
    secondary: "code"
    records: { workshop.revision; return workshop.products() }
    onEditRecord: record => {
        code.text = record?.code ?? ""
        productName.text = record?.name ?? ""
        price.setAmount(record?.cents)
    }
    Entry { id: code; caption: "Código" }
    Entry { id: productName; caption: "Descrição" }
    PriceField { id: price }
    Button {
        text: "Cadastrar produto"
        enabled: !page.selected && code.text.trim().length > 0 && productName.text.trim().length > 0 && price.cents >= 0
        onClicked: {
            if (workshop.addProduct(code.text, productName.text, price.cents))
                page.choose(null)
        }
    }
}
