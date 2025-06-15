import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RecordPage {
    id: page
    title: "Clientes"
    singular: "Cliente"
    secondary: "phone"
    records: { workshop.revision; return workshop.clients() }
    onEditRecord: record => {
        clientName.text = record?.name ?? ""
        phone.text = record?.phone ?? ""
    }
    Entry { id: clientName; caption: "Nome" }
    Entry { id: phone; caption: "Telefone" }
    Button {
        text: page.selected ? "Salvar alterações" : "Cadastrar cliente"
        enabled: clientName.text.trim().length > 0
        onClicked: {
            const ok = page.selected ? workshop.editClient(page.selected.id, clientName.text, phone.text)
                                     : workshop.addClient(clientName.text, phone.text)
            if (ok)
                page.choose(null)
        }
    }
    Vehicles {
        visible: page.selected !== null
        clientId: page.selected?.id ?? 0
    }
    OrderHistory {
        byClient: true
        visible: !!page.selected
        contactId: page.selected?.id ?? 0
    }
}
