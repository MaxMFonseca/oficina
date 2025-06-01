import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ApplicationWindow {
    visible: true
    width: 520
    height: 240
    title: "Oficina"
    ColumnLayout {
        anchors.fill: parent
        anchors.margins: 24
        Label { text: "Falha ao abrir a oficina"; font.pixelSize: 24 }
        Label { Layout.fillWidth: true; text: startupError; wrapMode: Text.Wrap }
        Button { text: "Fechar"; onClicked: Qt.quit() }
    }
}
