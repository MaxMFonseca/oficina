import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: true
    width: 1180
    height: 780
    minimumWidth: 900
    minimumHeight: 620
    title: "Oficina"
    color: "#f4f5f2"
    palette.highlight: "#216855"
    font.family: "Inter"
    font.pixelSize: 15

    RowLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            Layout.fillHeight: true
            Layout.preferredWidth: 210
            color: "#193b32"
            ColumnLayout {
                anchors.fill: parent
                anchors.margins: 18
                spacing: 8
                Label {
                    text: "Oficina"
                    color: "#fbfaf4"
                    font.pixelSize: 31
                    font.bold: true
                    Layout.bottomMargin: 30
                }
                Repeater {
                    model: window.pages
                    delegate: Button {
                        id: navigationButton
                        required property var modelData
                        required property int index
                        Layout.fillWidth: true
                        flat: true
                        highlighted: index === window.page
                        text: modelData[0]
                        leftPadding: 12
                        background: Rectangle {
                            radius: 4
                            color: navigationButton.highlighted ? "#28614e"
                                   : navigationButton.hovered ? "#214c40" : "transparent"
                        }
                        contentItem: Label {
                            text: navigationButton.text
                            color: "#ffffff"
                            verticalAlignment: Text.AlignVCenter
                        }
                        onClicked: window.page = index
                    }
                }
                Item { Layout.fillHeight: true }
            }
        }
        StackLayout {
            Layout.fillWidth: true
            Layout.fillHeight: true
            Layout.margins: 26
            currentIndex: window.page
            Repeater {
                model: window.pages
                delegate: Loader {
                    required property var modelData
                    source: modelData[1]
                }
            }
        }
    }
    Connections {
        target: workshop
        function onFailed(message) {
            failure.text = message
            failure.open()
        }
    }
    Dialog {
        id: failure
        property string text
        anchors.centerIn: parent
        modal: true
        width: 420
        title: "Operação não concluída"
        contentItem: Label { text: failure.text; wrapMode: Text.Wrap }
        standardButtons: Dialog.Ok
    }
    property int page: 0
    readonly property var pages: [
        ["Ordens de serviço", "Orders.qml"],
        ["Vendas de balcão", "Sales.qml"],
        ["Clientes", "Clients.qml"],
        ["Produtos", "Products.qml"],
        ["Funcionários", "Employees.qml"],
        ["Distribuidores", "Distributors.qml"]
    ]
}
