import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    property string title
    property string singular
    property string noun: singular.toLowerCase()
    property var records: []
    property alias searchText: search.text
    readonly property var visibleRecords: records.filter(matchesSearch)
    function matchesSearch(row) {
        return (row.name + " " + (row[secondary] ?? "")).toLocaleLowerCase().includes(searchText.trim().toLocaleLowerCase())
    }
    property var selected: null
    signal editRecord(var record)
    function choose(record) {
        selected = record
        editRecord(record)
    }
    property alias listFilter: filters.data
    property string secondary: ""
    default property alias fields: editor.data
    spacing: 16

    Label { text: root.title; font.pixelSize: 30; font.bold: true; color: "#193b32" }
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 20
        Frame {
            Layout.fillHeight: true
            Layout.preferredWidth: 270
            ColumnLayout {
                anchors.fill: parent
                Button {
                    text: "Adicionar " + root.noun
                    Layout.fillWidth: true
                    onClicked: root.choose(null)
                }
                TextField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Pesquisar"
                    Accessible.name: "Pesquisar registros"
                }
                ColumnLayout {
                    id: filters
                    Layout.fillWidth: true
                    visible: children.length > 0
                }
                ListView {
                    Layout.fillHeight: true
                    Layout.fillWidth: true
                    clip: true
                    model: root.visibleRecords
                    ScrollBar.vertical: ScrollBar {}
                    delegate: ItemDelegate {
                        required property var modelData
                        width: ListView.view.width
                        highlighted: root.selected?.id === modelData.id
                        text: modelData.name + (root.secondary && modelData[root.secondary]
                                ? "\n" + modelData[root.secondary] : "")
                        onClicked: root.choose(modelData)
                    }
                    Label {
                        anchors.centerIn: parent
                        visible: parent.count === 0
                        text: "Nenhum registro"
                        color: "#66766e"
                    }
                }
            }
        }
        Frame {
            Layout.fillWidth: true
            Layout.fillHeight: true
            ScrollView {
                id: scroll
                anchors.fill: parent
                contentWidth: availableWidth
                ColumnLayout {
                    id: editor
                    width: scroll.availableWidth
                    spacing: 12
                    Label {
                        text: root.selected ? root.singular + " · " + root.selected.id : "Cadastro de " + root.noun
                        font.bold: true
                        font.pixelSize: 20
                    }
                }
            }
        }
    }
}
