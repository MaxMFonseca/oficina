import QtQuick
import QtQuick.Controls
import QtQuick.Layouts
import QtQuick.Dialogs as Dialogs

RecordPage {
    id: page
    title: "Ordens de serviço"
    singular: "OS"
    noun: "OS"
    secondary: "summary"
    property int statusFilter: 0
    property int paymentFilter: 0
    readonly property var stageFilters: ["Todas as situações", "Todas em aberto", "Todas finalizadas",
                                         ...workshop.openStages, ...workshop.closedStages]
    readonly property var paymentFilters: ["Todos os pagamentos", ...workshop.paymentStatuses]
    function matchesStage(row) {
        switch (statusFilter) {
        case 0: return true
        case 1: return !row.closed
        case 2: return !!row.closed
        default: return stageFilters[statusFilter] === row.stage
        }
    }
    function matchesPayment(row) {
        return paymentFilter === 0 || paymentFilters[paymentFilter] === row.payment_status
    }

    readonly property var allOrders: { workshop.revision; return workshop.orders() }
    records: allOrders.filter(row => matchesStage(row) && matchesPayment(row) && dates.includes(row.opened))
    readonly property var current: selected ? allOrders.find(row => row.id === selected.id) : null
    onRecordsChanged: {
        if (selected && !records.some(row => row.id === selected.id))
            choose(null)
    }
    listFilter: ColumnLayout {
        Layout.fillWidth: true
        OrderDateRange { id: dates }
        ComboBox {
            Layout.fillWidth: true
            currentIndex: page.statusFilter
            model: page.stageFilters
            Accessible.name: "Filtrar por etapa de atendimento"
            onActivated: index => page.statusFilter = index
        }
        ComboBox {
            objectName: "paymentFilter"
            Layout.fillWidth: true
            currentIndex: page.paymentFilter
            model: page.paymentFilters
            Accessible.name: "Filtrar por pagamento"
            onActivated: index => page.paymentFilter = index
        }
        OrderTotals {
            visible: !dates.dateError
            orders: page.visibleRecords
        }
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
            caption: "Veículo (opcional)"
            prompt: "Sem veículo"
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
            enabled: customer.recordId > 0 && employee.recordId > 0
            onClicked: {
                if (workshop.openOrder(customer.recordId, vehicle.recordId, employee.recordId, notes.text)) {
                    const order = page.allOrders[0]
                    if (!page.matchesStage(order))
                        page.statusFilter = 0
                    if (!page.matchesPayment(order))
                        page.paymentFilter = 0
                    if (!dates.includes(order.opened))
                        dates.clear()
                    if (!page.matchesSearch(order))
                        page.searchText = ""
                    page.choose(order)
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
        Label { text: page.current?.plate ? page.current.plate + " · " + page.current.model : "Sem veículo" }
        Label { text: "Responsável: " + (page.current?.employee_name ?? "") }
        Label { text: "Abertura: " + (page.current?.opened ?? "") }
        Label {
            visible: !!page.current?.closed
            text: "Finalizada em " + (page.current?.closed ?? "")
        }
        GridLayout {
            Layout.fillWidth: true
            columns: width < 380 ? 1 : 2
            ColumnLayout {
                Label { text: "Etapa de atendimento" }
                ComboBox {
                    objectName: "orderStage"
                    Accessible.name: "Etapa de atendimento"
                    model: page.current?.closed ? workshop.closedStages : workshop.openStages
                    currentIndex: model.indexOf(page.current?.stage ?? "")
                    displayText: page.current?.stage ?? ""
                    onActivated: index => workshop.setOrderStage(page.current.id, textAt(index))
                }
            }
            ColumnLayout {
                Label { text: "Pagamento" }
                ComboBox {
                    objectName: "orderPayment"
                    Accessible.name: "Pagamento"
                    model: workshop.paymentStatuses
                    currentIndex: model.indexOf(page.current?.payment_status ?? "")
                    onActivated: index => workshop.setOrderPaymentStatus(page.current.id, textAt(index))
                }
            }
        }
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
            width: Math.min(440, page.Window.width - 24)
            implicitHeight: header.implicitHeight + footer.implicitHeight + explanation.implicitHeight + topPadding + bottomPadding + 2 * spacing
            footer: DialogButtonBox {
                Button { text: "Cancelar"; DialogButtonBox.buttonRole: DialogButtonBox.RejectRole }
                Button { text: "Confirmar finalização"; DialogButtonBox.buttonRole: DialogButtonBox.AcceptRole }
            }
            contentItem: Label {
                id: explanation
                wrapMode: Text.Wrap
                text: "As peças serão baixadas do estoque e a OS será encerrada."
            }
            onAccepted: workshop.closeOrder(page.current.id, orderNotes.text)
        }
    }
}
