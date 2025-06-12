import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: history
    required property int employeeId
    readonly property var orders: {
        workshop.revision
        return employeeId > 0 ? workshop.employeeOrders(employeeId) : []
    }
    readonly property string term: fold(search.text.trim())
    readonly property var matches: orders.filter(order => {
        if (!dates.includes(order.opened))
            return false
        if (!term)
            return true
        return [order.number, "OS " + order.id, order.client_name, order.plate, order.model,
                order.notes, order.items, order.stage, order.payment_status, order.closed ? "Finalizada" : "Em aberto"]
                .some(value => value && fold(value).includes(term))
    })

    readonly property double serviceTotal: matches.reduce((sum, order) => sum + order.service_total, 0)
    readonly property double productTotal: matches.reduce((sum, order) => sum + order.product_total, 0)

    function money(cents) {
        return (cents / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$")
    }

    function fold(text) {
        return text.normalize("NFD").replace(/[\u0300-\u036f]/g, "").toLowerCase()
    }

    function clearFilters() {
        search.text = ""
        dates.clear()
    }
    onEmployeeIdChanged: clearFilters()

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
        placeholderText: "Nº da OS, cliente, placa, modelo, descrição, etapa ou pagamento"
    }
    RowLayout {
        Layout.fillWidth: true
        OrderDateRange { id: dates }
        Button {
            Layout.alignment: Qt.AlignBottom
            enabled: search.text.length > 0 || dates.active
            text: "Limpar filtros"
            onClicked: history.clearFilters()
        }
    }
    Flow {
        visible: !dates.dateError
        Layout.fillWidth: true
        spacing: 16
        Label {
            text: "Total geral: " + history.money(history.serviceTotal + history.productTotal)
            font.bold: true
        }
        Label { text: "Serviços: " + history.money(history.serviceTotal) }
        Label { text: "Produtos: " + history.money(history.productTotal) }
    }
    Label {
        visible: !dates.dateError && !history.matches.length
        text: history.orders.length ? "Nenhuma OS corresponde aos filtros." : "Nenhuma OS atribuída a este funcionário."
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
                        text: modelData.number + " · " + modelData.client_name
                        textFormat: Text.PlainText
                        font.bold: true
                        wrapMode: Text.Wrap
                        Layout.fillWidth: true
                    }
                    Label { text: modelData.stage; color: "#216855" }
                }
                Label {
                    text: modelData.plate + " · " + modelData.model
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
                Label { text: "Pagamento: " + modelData.payment_status }
                Label {
                    text: "Abertura: " + Qt.formatDate(modelData.opened.slice(0, 10), "dd/MM/yyyy")
                          + " " + modelData.opened.slice(11, 16)
                          + "   ·   Total: " + history.money(modelData.total)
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
