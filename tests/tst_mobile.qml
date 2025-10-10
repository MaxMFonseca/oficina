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
}
