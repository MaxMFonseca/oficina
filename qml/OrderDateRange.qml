import QtQuick
import QtQuick.Controls
import QtQuick.Layouts

ColumnLayout {
    id: range
    Layout.fillWidth: true
    readonly property bool active: startDate.text.length > 0 || endDate.text.length > 0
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

    function includes(opened) {
        const day = opened.slice(0, 10)
        return !dateError && (!firstDay || firstDay <= day) && (!lastDay || day <= lastDay)
    }

    function clear() {
        startDate.text = ""
        endDate.text = ""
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

    RowLayout {
        Layout.fillWidth: true
        Entry { id: startDate; caption: "Abertura de"; placeholderText: "DD/MM/AAAA" }
        Entry { id: endDate; caption: "Abertura até"; placeholderText: "DD/MM/AAAA" }
    }
    Label {
        Layout.fillWidth: true
        visible: text.length > 0
        text: range.dateError
        color: "#97382f"
        wrapMode: Text.Wrap
    }
}
