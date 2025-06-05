import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

RecordPage {
    id: page
    title: "Ordens de serviço"
    singular: "OS"
    secondary: "plate"
    records: { workshop.revision; return workshop.orders() }
    readonly property var current: selected ? records.find(row => row.id === selected.id) : null
    onEditRecord: record => {
        customer.recordId = 0
        vehicle.recordId = 0
        employee.recordId = 0
        notes.text = ""
    }
    ColumnLayout {
        visible: !page.current
        Layout.fillWidth: true
        Picker {
            id: customer
            caption: "Cliente"
            options: { workshop.revision; return workshop.clients() }
            onRecordIdChanged: vehicle.recordId = 0
        }
        Picker {
            id: vehicle
            caption: "Veículo do cliente"
            options: { workshop.revision; return workshop.vehicles(customer.recordId) }
        }
        Picker {
            id: employee
            caption: "Funcionário responsável"
            options: { workshop.revision; return workshop.employees().filter(person => person.active) }
        }
        Entry { id: notes; caption: "Descrição da solicitação" }
        Button {
            text: "Abrir ordem de serviço"
            enabled: customer.recordId > 0 && vehicle.recordId > 0 && employee.recordId > 0
            onClicked: {
                if (workshop.openOrder(customer.recordId, vehicle.recordId, employee.recordId, notes.text))
                    page.choose(page.records[0])
            }
        }
    }
    ColumnLayout {
        visible: !!page.current
        Layout.fillWidth: true
        Label {
            text: page.current?.client_name ?? ""
            font.pixelSize: 22
            font.bold: true
        }
        Label { text: (page.current?.plate ?? "") + "  ·  " + (page.current?.model ?? "") }
        Label { text: "Responsável: " + (page.current?.employee_name ?? "") }
        Label { text: "Abertura: " + (page.current?.opened ?? "") }
        Label {
            Layout.fillWidth: true
            wrapMode: Text.Wrap
            text: page.current?.notes ?? ""
        }
    }
}
