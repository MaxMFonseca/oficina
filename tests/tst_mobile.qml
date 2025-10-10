import QtQuick
import QtTest
import "../qml" as Ui

TestCase {
    name: "Mobile"
    when: windowShown
    Ui.Main { id: app; width: 360; height: 640 }

    function findControl(root, match) {
        if (!root || !root.visible)
            return null
        if (match(root))
            return root
        for (const child of root.children) {
            const found = findControl(child, match)
            if (found)
                return found
        }
        return null
    }

    function tap(root, label) {
        let button
        tryVerify(() => {
            button = findControl(root, item => item.text === label && typeof item.clicked === "function")
            return !!button && button.enabled
        }, 2000, label)
        waitForPolish(app)
        mouseClick(button)
        wait(0)
    }

    function test_navigation() {
        failOnWarning(/.*/)
        compare(app.width, 360)
        verify(app.footer && app.footer.visible)
        tap(app.footer, "Clientes")
        tap(app.contentItem, "Adicionar cliente")
        const name = findControl(app.contentItem, item => item.caption === "Nome")
        verify(!!name)
        name.text = "Ana"
        tap(app.contentItem, "Cadastrar cliente")
        tap(app.contentItem, "Ana")
        app.requestActivate()
        tryCompare(app, "active", true)
        keyClick(Qt.Key_Back)
        tryVerify(() => !!findControl(app.contentItem, item => item.text === "Adicionar cliente"))
        tap(app.footer, "OS")
        tap(app.contentItem, "Filtros")
        verify(!!findControl(app.contentItem, item => item.caption === "Abertura de"))
        tap(app.contentItem, "Filtros")
        tap(app.contentItem, "Adicionar OS")
        verify(!!findControl(app.contentItem, item => item.caption === "Cliente"))
        app.width = 720
        app.height = 360
        wait(0)
        tap(app.contentItem, "Voltar")
        verify(!!findControl(app.contentItem, item => item.text === "Adicionar OS"))
        tap(app.footer, "Produtos")
        tap(app.contentItem, "Adicionar produto")
        tap(app.contentItem, "Voltar")
        tap(app.footer, "Funcionários")
        tap(app.contentItem, "Adicionar funcionário")
    }

    function test_orderDetails() {
        failOnWarning(/.*/)
        app.width = 360
        app.height = 640
        tap(app.footer, "OS")
        verify(workshop.addClient("Rita", ""))
        verify(workshop.saveEmployee(0, "João", ""))
        const client = workshop.clients().find(row => row.name === "Rita")
        const employee = workshop.employees().find(row => row.name === "João")
        verify(workshop.openOrder(client.id, 0, employee.id, "Orçamento"))
        const order = workshop.orders()[0]
        verify(workshop.addExternalCharge(order.id, "Guincho", 1900))
        tap(app.contentItem, order.name + "\n" + order.summary)
        const editor = findControl(app.contentItem, item => item.objectName === "recordEditor")
        verify(!!editor)
        tryVerify(() => editor.height > app.height / 2 && editor.contentHeight > editor.height)
        const closeButton = findControl(editor, item => item.text === "Finalizar OS")
        verify(!!closeButton)
        tryVerify(() => {
            const pos = closeButton.mapToItem(editor.contentItem.contentItem, 0, 0)
            editor.contentItem.contentY = Math.min(pos.y, editor.contentHeight - editor.height)
            const y = closeButton.mapToItem(editor, 0, 0).y
            return y >= 0 && y + closeButton.height <= editor.height
        })
        tap(editor, "Finalizar OS")
        const page = findControl(app.contentItem, item => item.title === "Ordens de serviço")
        const dialog = findChild(page, "closeOrderDialog")
        tryCompare(dialog, "opened", true)
        verify(dialog.width <= app.width - 16)
        dialog.accept()
        verify(!!workshop.orders()[0].closed)
    }
}
