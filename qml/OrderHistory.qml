import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: history
    required property int contactId
    required property bool byClient
    readonly property var orders: {
        workshop.revision
        if (contactId <= 0)
            return []
        return byClient ? workshop.clientOrders(contactId) : workshop.employeeOrders(contactId)
    }
    readonly property string term: fold(search.text.trim())
    readonly property var matches: orders.filter(order => {
        if (!dates.includes(order.opened))
            return false
        if (!term)
            return true
        return [order.number, "OS " + order.id, byClient ? order.employee_name : order.client_name, order.plate || "Sem veículo", order.model,
                order.notes, order.items, order.stage, order.payment_status, order.closed ? "Finalizada" : "Em aberto"]
                .some(value => value && fold(value).includes(term))
    })

    function fold(text) {
        return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
    }

    function clearFilters() {
        search.text = ""
        dates.clear()
    }
    onContactIdChanged: clearFilters()

    Layout.fillWidth: true
    spacing: 10

    Label {
        text: "Histórico de OS"
        font.pixelSize: 20
        font.bold: true
        Layout.topMargin: 12
    }
    Entry {
        id: search
        caption: "Buscar no histórico"
        placeholderText: "Nº da OS, " + (history.byClient ? "responsável" : "cliente")
                         + ", placa, modelo, descrição, etapa ou pagamento"
    }
    GridLayout {
        Layout.fillWidth: true
        columns: width < 440 ? 1 : 2
        OrderDateRange { id: dates }
        Button {
            Layout.alignment: Qt.AlignBottom
            enabled: search.text.length > 0 || dates.active
            text: "Limpar filtros"
            onClicked: history.clearFilters()
        }
    }
    OrderTotals {
        id: totals
        visible: !dates.dateError
        orders: history.matches
        partsLabel: "Produtos"
    }
    Label {
        visible: !dates.dateError && !history.matches.length
        text: history.orders.length ? "Nenhuma OS corresponde aos filtros."
              : history.byClient ? "Nenhuma OS registrada para este cliente." : "Nenhuma OS atribuída a este funcionário."
    }
    ListView {
        id: results
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 360)
        visible: count > 0
        model: history.matches
        clip: true
        spacing: 8
        ScrollBar.vertical: ScrollBar {}
        delegate: Frame {
            required property var modelData
            width: results.width - 12
            ColumnLayout {
                width: parent.width
                RowLayout {
                    Layout.fillWidth: true
                    Label {
                        text: modelData.number + " · " + (history.byClient ? "Responsável: " + modelData.employee_name
                                                                          : modelData.client_name)
                        textFormat: Text.PlainText
                        font.bold: true
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    Label { text: modelData.stage; color: "#216855" }
                }
                Label {
                    text: modelData.plate ? modelData.plate + " · " + modelData.model : "Sem veículo"
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
                Label { text: "Pagamento: " + modelData.payment_status }
                Label {
                    Layout.fillWidth: true
                    wrapMode: Text.Wrap
                    text: "Abertura: " + Qt.formatDate(modelData.opened.slice(0, 10), "dd/MM/yyyy")
                          + " " + modelData.opened.slice(11, 16)
                          + "   ·   Total: " + totals.money(modelData.total)
                }
                Label {
                    visible: text.length > 0
                    text: modelData.notes ?? ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
                Label {
                    visible: !!modelData.items
                    text: modelData.items ? "Itens: " + modelData.items : ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }
        }
    }
}
