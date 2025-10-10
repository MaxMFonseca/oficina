import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    id: window
    visible: true
    width: Qt.platform.os === "android" ? Screen.width : 1180
    height: Qt.platform.os === "android" ? Screen.height : 780
    readonly property bool compact: width < 900 || height < 520
    title: "Oficina"
    color: "#f4f5f2"
    palette.highlight: "#216855"
    font.family: Qt.platform.os === "android" ? "Roboto" : "Inter"
    font.pixelSize: 15

    footer: TabBar {
        visible: window.compact
        currentIndex: window.page
        Repeater {
            model: window.pages
            TabButton {
                required property var modelData
                required property int index
                text: index === 0 ? "OS" : modelData[0]
                Accessible.name: modelData[0]
                font.pixelSize: 13
                horizontalPadding: 2
                implicitHeight: 48
                onClicked: window.page = index
            }
        }
    }
    RowLayout {
        anchors.fill: parent
        spacing: 0
        Rectangle {
            visible: !window.compact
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
            Layout.margins: window.compact ? 8 : 26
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
        width: Math.min(420, window.width - 24)
        title: "Operação não concluída"
        contentItem: Label { text: failure.text; wrapMode: Text.Wrap }
        standardButtons: Dialog.Ok
    }
    property int page: 0
    readonly property var pages: [
        ["Ordens de serviço", "Orders.qml"],
        ["Clientes", "Clients.qml"],
        ["Produtos", "Products.qml"],
        ["Funcionários", "Employees.qml"]
    ]
}
