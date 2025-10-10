import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: root
    readonly property bool compact: !!ApplicationWindow.window?.compact
    property bool showingEditor: false
    property bool filtersExpanded: false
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
        showingEditor = !!record
        editRecord(record)
        scroll.contentItem.contentY = 0
    }
    function backToList() {
        if (!compact || !showingEditor)
            return false
        choose(null)
        return true
    }
    property alias listFilter: filters.data
    property string secondary: ""
    default property alias fields: editor.data
    spacing: compact ? 6 : 16

    Shortcut {
        sequence: "Back"
        enabled: root.visible && root.compact && root.showingEditor
        onActivated: root.backToList()
    }
    RowLayout {
        Layout.fillWidth: true
        Button {
            visible: root.compact && root.showingEditor
            text: "Voltar"
            onClicked: root.backToList()
        }
        Label { text: root.title; font.pixelSize: root.compact ? 23 : 30; font.bold: true; color: "#193b32" }
    }
    RowLayout {
        Layout.fillWidth: true
        Layout.fillHeight: true
        spacing: 20
        Frame {
            visible: !root.compact || !root.showingEditor
            Layout.fillHeight: true
            Layout.fillWidth: root.compact
            Layout.preferredWidth: 270
            ColumnLayout {
                id: listColumn
                anchors.fill: parent
                Button {
                    text: "Adicionar " + root.noun
                    Layout.fillWidth: true
                    onClicked: {
                        root.choose(null)
                        root.showingEditor = true
                    }
                }
                TextField {
                    id: search
                    Layout.fillWidth: true
                    placeholderText: "Pesquisar"
                    Accessible.name: "Pesquisar registros"
                }
                Button {
                    visible: root.compact && filters.children.length > 0
                    text: "Filtros"
                    checkable: true
                    checked: root.filtersExpanded
                    onClicked: root.filtersExpanded = checked
                }
                ScrollView {
                    id: filterScroll
                    Layout.fillWidth: true
                    Layout.preferredHeight: root.compact ? Math.min(filters.implicitHeight, listColumn.height * 0.4) : filters.implicitHeight
                    visible: filters.children.length > 0 && (!root.compact || root.filtersExpanded)
                    contentWidth: availableWidth
                    clip: true
                    ColumnLayout {
                        id: filters
                        width: filterScroll.availableWidth
                    }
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
            visible: !root.compact || root.showingEditor
            Layout.fillWidth: true
            Layout.fillHeight: true
            ScrollView {
                id: scroll
                objectName: "recordEditor"
                clip: true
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
