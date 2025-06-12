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
    readonly property var firstDay: isoDate(startDate.text)
    readonly property var lastDay: isoDate(endDate.text)
    readonly property string dateError: {
        if (firstDay === null)
            return "Informe uma data inicial válida (DD/MM/AAAA)."
        if (lastDay === null)
            return "Informe uma data final válida (DD/MM/AAAA)."
        if (firstDay && lastDay && firstDay > lastDay)
            return "A data final deve ser igual ou posterior à inicial."
        return ""
    }
    readonly property string term: fold(search.text.trim())
    readonly property var matches: dateError ? [] : orders.filter(order => {
        const day = order.opened.slice(0, 10)
        if ((firstDay && day < firstDay) || (lastDay && day > lastDay))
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

    function isoDate(text) {
        const value = text.trim()
        if (!value)
            return ""
        const parts = /^(\d{2})\/(\d{2})\/(\d{4})$/.exec(value)
        if (!parts || parts[3] === "0000")
            return null
        const iso = parts[3] + "-" + parts[2] + "-" + parts[1]
        const date = new Date(iso + "T00:00:00Z")
        return !isNaN(date.getTime()) && date.toISOString().slice(0, 10) === iso ? iso : null
    }

    function clearFilters() {
        search.text = ""
        startDate.text = ""
        endDate.text = ""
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
        Entry { id: startDate; caption: "Abertura de"; placeholderText: "DD/MM/AAAA" }
        Entry { id: endDate; caption: "Abertura até"; placeholderText: "DD/MM/AAAA" }
        Button {
            Layout.alignment: Qt.AlignBottom
            enabled: search.text.length > 0 || startDate.text.length > 0 || endDate.text.length > 0
            text: "Limpar filtros"
            onClicked: history.clearFilters()
        }
    }
    Label {
        visible: text.length > 0
        text: history.dateError
        color: "#97382f"
    }
    Flow {
        visible: !history.dateError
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
        visible: !history.dateError && !history.matches.length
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
