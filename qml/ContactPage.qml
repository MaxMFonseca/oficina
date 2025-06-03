import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RecordPage {
    id: page
    required property var saveContact
    secondary: "phone"
    onEditRecord: record => {
        contactName.text = record?.name ?? ""
        phone.text = record?.phone ?? ""
    }
    Entry { id: contactName; caption: "Nome" }
    Entry { id: phone; caption: "Telefone" }
    Button {
        text: page.selected ? "Salvar alterações" : "Cadastrar"
        enabled: contactName.text.trim().length > 0
        onClicked: {
            if (page.saveContact(page.selected?.id ?? 0, contactName.text, phone.text))
                page.choose(null)
        }
    }
}
