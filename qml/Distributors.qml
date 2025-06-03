import QtQuick
import QtQuick.Controls

ContactPage {
    title: "Distribuidores"
    singular: "Distribuidor"
    records: { workshop.revision; return workshop.distributors() }
    saveContact: (id, name, phone) => workshop.saveDistributor(id, name, phone)
}
