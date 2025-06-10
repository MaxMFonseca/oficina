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
    Layout.fillWidth: true
    spacing: 10

    Label {
        text: "Histórico de OS"
        font.pixelSize: 20
        font.bold: true
        Layout.topMargin: 12
    }
    Label {
        visible: !history.orders.length
        text: "Nenhuma OS atribuída a este funcionário."
    }
    ListView {
        id: results
        Layout.fillWidth: true
        Layout.preferredHeight: Math.min(contentHeight, 360)
        visible: count > 0
        model: history.orders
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
                    Label { text: modelData.closed ? "Finalizada" : "Em aberto"; color: "#216855" }
                }
                Label {
                    text: modelData.plate + " · " + modelData.model
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
                Label {
                    text: "Abertura: " + Qt.formatDate(modelData.opened.slice(0, 10), "dd/MM/yyyy")
                          + " " + modelData.opened.slice(11, 16)
                          + "   ·   Total: " + (modelData.total / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$")
                }
                Label {
                    visible: text.length > 0
                    text: modelData.notes ?? ""
                    textFormat: Text.PlainText
                    wrapMode: Text.Wrap
                    Layout.fillWidth: true
                }
            }
        }
    }
}
