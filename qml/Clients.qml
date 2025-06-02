import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RecordPage {
    id: page
    title: "Clientes"
    singular: "Cliente"
    secondary: "phone"
    records: { workshop.revision; return workshop.clients() }
    Entry { id: clientName; caption: "Nome"; text: page.selected?.name ?? "" }
    Entry { id: phone; caption: "Telefone"; text: page.selected?.phone ?? "" }
    Button {
        text: "Cadastrar cliente"
        enabled: !page.selected && clientName.text.trim().length > 0
        onClicked: {
            if (workshop.addClient(clientName.text, phone.text)) {
                clientName.text = ""
                phone.text = ""
            }
        }
    }
}
