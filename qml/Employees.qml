import QtQuick
import QtQuick.Controls

ContactPage {
    id: page
    title: "Funcionários"
    singular: "Funcionário"
    records: { workshop.revision; return workshop.employees() }
    saveContact: (id, name, phone) => workshop.saveEmployee(id, name, phone)
}
