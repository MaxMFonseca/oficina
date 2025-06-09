import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs

RecordPage {
    id: page
    title: "Ordens de serviço"
    singular: "OS"
    noun: "OS"
    secondary: "plate"
    property int statusFilter: 0
    readonly property var allOrders: { workshop.revision; return workshop.orders() }
    records: allOrders.filter(row => statusFilter === 0 || (statusFilter === 2) === !!row.closed)
    readonly property var current: selected ? allOrders.find(row => row.id === selected.id) : null
    onRecordsChanged: {
        if (selected && !records.some(row => row.id === selected.id))
            choose(null)
    }
    listFilter: ComboBox {
        currentIndex: page.statusFilter
        model: ["Todas as situações", "Em aberto", "Finalizadas"]
        Accessible.name: "Filtrar por situação"
        onActivated: index => page.statusFilter = index
    }
    onEditRecord: record => {
        customer.recordId = 0
        vehicle.recordId = 0
        employee.recordId = 0
        notes.text = ""
        orderNotes.text = record?.notes ?? ""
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
        DescriptionField { id: notes; caption: "Descrição da solicitação" }
        Button {
            text: "Abrir ordem de serviço"
            enabled: customer.recordId > 0 && vehicle.recordId > 0 && employee.recordId > 0
            onClicked: {
                if (workshop.openOrder(customer.recordId, vehicle.recordId, employee.recordId, notes.text)) {
                    if (page.statusFilter === 2)
                        page.statusFilter = 0
                    page.choose(page.allOrders[0])
                }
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
        Label {
            text: page.current?.closed ? "Finalizada em " + page.current.closed : "Em aberto"
            color: "#216855"
            font.bold: true
        }
        Label { text: "Abertura: " + (page.current?.opened ?? "") }
        DescriptionField { id: orderNotes; caption: "Descrição da solicitação"; readOnly: !!page.current?.closed }
        Button {
            visible: !page.current?.closed && orderNotes.text !== (page.current?.notes ?? "")
            text: "Salvar descrição"
            onClicked: workshop.updateNotes(page.current.id, orderNotes.text)
        }
        RowLayout {
            Button {
                text: "Exportar OS em PDF"
                onClicked: pdf.open()
            }
            Button {
                visible: !page.current?.closed
                enabled: lines.items.length > 0
                text: "Finalizar OS"
                onClicked: confirmation.open()
            }
        }
        OrderItems {
            id: lines
            orderId: page.current?.id ?? 0
            editable: !!page.current && !page.current.closed
        }
        Dialogs.FileDialog {
            id: pdf
            title: "Salvar ordem de serviço"
            fileMode: Dialogs.FileDialog.SaveFile
            defaultSuffix: "pdf"
            nameFilters: ["Documento PDF (*.pdf)"]
            onAccepted: workshop.exportOrder(page.current.id, selectedFile)
        }
        Dialog {
            id: confirmation
            objectName: "closeOrderDialog"
            title: "Finalizar ordem de serviço?"
            modal: true
            anchors.centerIn: Overlay.overlay
            width: 440
            footer: DialogButtonBox {
                Button { text: "Cancelar"; DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
                Button { text: "Confirmar finalização"; DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
            }
            contentItem: Label {
                wrapMode: Text.Wrap
                text: "As peças serão baixadas do estoque e a OS será encerrada."
            }
            onAccepted: workshop.closeOrder(page.current.id, orderNotes.text)
        }
    }
}
