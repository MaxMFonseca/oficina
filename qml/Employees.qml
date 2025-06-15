import QtQuick
import QtQuick.Controls

ContactPage {
    id: page
    title: "Funcionários"
    singular: "Funcionário"
    records: { workshop.revision; return workshop.employees() }
    saveContact: (id, name, phone) => workshop.saveEmployee(id, name, phone)
    Label {
        visible: !!page.selected
        text: page.selected?.active ? "Situação: ativo" : "Situação: inativo"
    }
    Button {
        visible: !!page.selected
        text: page.selected?.active ? "Inativar funcionário" : "Reativar funcionário"
        onClicked: {
            if (workshop.setEmployeeActive(page.selected.id, !page.selected.active))
                page.choose(null)
        }
    }
    OrderHistory {
        byClient: false
        visible: !!page.selected
        contactId: page.selected?.id ?? 0
    }
}
