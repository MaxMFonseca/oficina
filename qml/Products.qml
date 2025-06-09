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
        distributor.recordId = record?.distributor_id ?? 0
    }
    Entry { id: code; caption: "Código" }
    DescriptionField { id: productName; caption: "Descrição" }
    PriceField { id: price }
    Picker {
        id: distributor
        caption: "Distribuidor"
        prompt: "Sem distribuidor"
        options: { workshop.revision; return workshop.distributors() }
    }
    Button {
        text: page.selected ? "Salvar alterações" : "Cadastrar produto"
        enabled: code.text.trim().length > 0 && productName.text.trim().length > 0 && price.cents >= 0
        onClicked: {
            if (workshop.saveProduct(page.selected?.id ?? 0, code.text, productName.text, price.cents, distributor.recordId))
                page.choose(null)
        }
    }
    Stock {
        visible: !!page.selected
        productId: page.selected?.id ?? 0
    }
}
