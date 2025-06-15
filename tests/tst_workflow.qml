import QtQuick
import QtTest
import "../qml" as Ui

TestCase {
    id: suite
    name: "WorkshopFlow"
    when: windowShown
    Ui.Main { id: window }

    function lookup(root, predicate) {
        if (predicate(root))
            return root
        for (const child of root.children ?? []) {
            const match = lookup(child, predicate)
            if (match)
                return match
        }
        return null
    }

    function control(property, value) {
        const item = lookup(window.contentItem, obj => obj.visible && obj[property] === value)
        verify(!!item, "Controle ausente: " + value)
        return item
    }

    function click(text) {
        const item = lookup(window.contentItem, obj => obj.visible && obj.text === text && typeof obj.clicked === "function")
        verify(!!item, "Ação ausente: " + text)
        verify(item.enabled, "Ação desabilitada: " + text)
        item.clicked()
        wait(0)
    }

    function enter(caption, value) { control("caption", caption).text = value }
    function enterTwoLines(caption, first, second) {
        const field = control("caption", caption)
        const editor = lookup(field, obj => obj.cursorPosition !== undefined)
        window.requestActivate()
        editor.forceActiveFocus()
        tryCompare(editor, "activeFocus", true)
        editor.text = first
        editor.cursorPosition = first.length
        keyClick(Qt.Key_Return)
        compare(field.text, first + "\n")
        editor.insert(editor.cursorPosition, second)
        compare(field.text, first + "\n" + second)
    }

    function pick(caption, id) {
        const field = control("caption", caption)
        const combo = lookup(field, obj => typeof obj.activated === "function" && obj.textRole === "name")
        verify(!!combo)
        const index = combo.model.findIndex(row => row.id === id)
        verify(index > 0)
        combo.activated(index)
        compare(field.recordId, id)
    }

    function selectOption(combo, text) {
        const index = combo.find(text)
        verify(index >= 0, "Opção ausente: " + text)
        combo.activated(index)
        wait(0)
    }

    function checkTotals(total, services, products, partsLabel = "Produtos", external = 0) {
        function check(label, cents) {
            const amount = (cents / 100).toLocaleCurrencyString(Qt.locale("pt_BR"), "R$")
            verify(!!control("text", label + ": " + amount))
        }
        check("Total geral", total)
        check("Serviços", services)
        check(partsLabel, products)
        check("Valores externos", external)
    }

    function test_workshopOrders() {
        failOnWarning(/.*/)
        click("Clientes")
        enter("Nome", "Ana")
        enter("Telefone", "123")
        click("Cadastrar cliente")
        click("Ana\n123")
        enter("Placa", "AAA-1234")
        enter("Marca e modelo", "Uno")
        click("Adicionar veículo")
        enter("Placa", "BBB-1234")
        enter("Marca e modelo", "Ka")
        click("Adicionar veículo")
        compare(workshop.vehicles(1).length, 2)

        click("Funcionários")
        enter("Nome", "Mário")
        click("Cadastrar")
        verify(!lookup(window.contentItem, obj => obj.visible && obj.text === "Distribuidores"))
        click("Produtos")
        enter("Código", "F01")
        enterTwoLines("Descrição", "Filtro de óleo", "Tipo A")
        enter("Valor unitário (R$)", "19,90")
        click("Cadastrar produto")
        click("Filtro de óleo\nTipo A\nF01")
        enter("Quantidade", "6")
        const basis = lookup(window.contentItem, obj => obj.visible && obj.textAt && obj.textAt(1) === "Valor total")
        verify(!!basis)
        basis.currentIndex = 1
        enter("Valor total (R$)", "10,00")
        click("Registrar entrada")
        compare(workshop.movements(1)[0].total_cents, 1000)
        verify(!!lookup(window.contentItem, obj => obj.visible && obj.text?.includes("≈") && obj.text.includes("1,67")))
        const direction = lookup(window.contentItem, obj => obj.visible && obj.textAt && obj.textAt(1) === "Saída")
        verify(!!direction)
        direction.currentIndex = 1
        basis.currentIndex = 0
        enter("Quantidade", "3")
        enter("Valor por unidade (R$)", "5,00")
        click("Registrar saída")
        compare(workshop.movements(1)[0].quantity, -3)
        compare(workshop.movements(1)[0].total_cents, 1500)

        click("Ordens de serviço")
        pick("Cliente", 1)
        pick("Veículo (opcional)", 2)
        pick("Funcionário responsável", 1)
        enterTwoLines("Descrição da solicitação", "Revisão anual", "Verificar freios")
        click("Abrir ordem de serviço")
        compare(control("caption", "Descrição da solicitação").text, "Revisão anual\nVerificar freios")
        const stage = control("objectName", "orderStage")
        const payment = control("objectName", "orderPayment")
        compare(stage.currentText, "Não iniciada")
        compare(payment.currentText, "Pendente")
        selectOption(stage, "Em diagnóstico")
        compare(stage.currentText, "Em diagnóstico")
        selectOption(payment, "Pagando parcelado")
        compare(workshop.orders()[0].payment_status, "Pagando parcelado")
        enterTwoLines("Serviço executado", "Troca de óleo", "Substituir filtro")
        enter("Valor unitário (R$)", "50")
        click("Incluir serviço")
        pick("Produto", 1)
        click("Incluir produto")
        const addExternal = control("text", "Incluir valor externo")
        verify(!addExternal.enabled)
        enterTwoLines("Descrição do valor externo", "Guincho", "Trecho urbano")
        verify(!addExternal.enabled)
        enter("Valor externo (R$)", "12,34")
        click("Incluir valor externo")
        compare(control("caption", "Descrição do valor externo").text, "")
        compare(control("caption", "Valor externo (R$)").text, "")
        verify(!!control("text", "Externo · Guincho\nTrecho urbano"))
        checkTotals(8224, 5000, 1990, "Peças", 1234)
        compare(workshop.orderItems(1).length, 3)
        compare(workshop.orderItems(1)[0].description, "Troca de óleo\nSubstituir filtro")
        enterTwoLines("Descrição da solicitação", "Revisão completa", "Freios verificados")
        click("Finalizar OS")
        const confirm = findChild(control("title", "Ordens de serviço"), "closeOrderDialog")
        verify(!!confirm)
        tryCompare(confirm, "opened", true)
        confirm.accept()
        compare(workshop.orders()[0].notes, "Revisão completa\nFreios verificados")
        verify(!!workshop.orders()[0].closed)
        verify(!addExternal.visible)
        compare(stage.currentText, "Finalizada")
        selectOption(stage, "Entregue")
        compare(payment.currentText, "Pagando parcelado")
        compare(workshop.orders()[0].stage, "Entregue")
        tryVerify(() => !!lookup(window.contentItem, obj => obj.visible
                                 && obj.text === "OS 00001 · Ana\nBBB1234\nEntregue · Pagando parcelado"))

        verify(workshop.openOrder(1, 1, 1, "Alinhamento"))
        verify(workshop.addService(2, "Alinhar rodas", 2, 1234))
        click("Funcionários")
        click("Mário")
        checkTotals(10692, 7468, 1990, "Produtos", 1234)
        verify(!!control("text", "Histórico de OS"))
        tryVerify(() => !!lookup(window.contentItem, obj => obj.visible && obj.text === "OS 00001 · Ana"))
        verify(!!control("text", "BBB1234 · Ka"))
        verify(!!control("text", "Entregue"))
        verify(!!control("text", "Pagamento: Pagando parcelado"))
        enter("Buscar no histórico", "entregue")
        checkTotals(8224, 5000, 1990, "Produtos", 1234)
        enter("Buscar no histórico", "parcelado")
        checkTotals(8224, 5000, 1990, "Produtos", 1234)
        enter("Buscar no histórico", "nao iniciada")
        checkTotals(2468, 2468, 0)

        const openedDay = workshop.orders().find(order => order.id === 1).opened.slice(0, 10)
        const today = Qt.formatDate(openedDay, "dd/MM/yyyy")
        enter("Buscar no histórico", "OLEO")
        enter("Abertura de", today)
        enter("Abertura até", today)
        tryVerify(() => !!lookup(window.contentItem, obj => obj.visible && obj.text === "OS 00001 · Ana"))
        checkTotals(8224, 5000, 1990, "Produtos", 1234)
        enter("Buscar no histórico", "Sem correspondência")
        checkTotals(0, 0, 0)
        verify(!!control("text", "Nenhuma OS corresponde aos filtros."))
        enter("Buscar no histórico", "bbb1234")
        const previousDay = new Date(openedDay + "T12:00:00")
        previousDay.setDate(previousDay.getDate() - 1)
        enter("Abertura até", Qt.formatDate(previousDay, "dd/MM/yyyy"))
        verify(!!control("text", "A data final deve ser igual ou posterior à inicial."))
        enter("Abertura de", "")
        verify(!!control("text", "Nenhuma OS corresponde aos filtros."))
        enter("Abertura até", "31/02/2026")
        verify(!!control("text", "Informe uma data final válida (DD/MM/AAAA)."))
        click("Limpar filtros")
        compare(control("caption", "Buscar no histórico").text, "")
        compare(control("caption", "Abertura até").text, "")
        checkTotals(10692, 7468, 1990, "Produtos", 1234)
        tryVerify(() => !!lookup(window.contentItem, obj => obj.visible && obj.text === "OS 00001 · Ana"))
        enter("Abertura de", "01/01/9999")
        checkTotals(0, 0, 0)
        verify(!!control("text", "Nenhuma OS corresponde aos filtros."))
        click("Adicionar funcionário")
        enter("Nome", "Lia")
        click("Cadastrar")
        click("Lia")
        checkTotals(0, 0, 0)
        compare(control("caption", "Abertura de").text, "")
        verify(!!control("text", "Nenhuma OS atribuída a este funcionário."))
        click("Ordens de serviço")

        const filter = lookup(window.contentItem, obj => obj.visible && obj.textAt && obj.textAt(0) === "Todas as situações")
        verify(!!filter)
        const paymentFilter = control("objectName", "paymentFilter")
        const page = control("title", "Ordens de serviço")
        checkTotals(10692, 7468, 1990, "Peças", 1234)
        const search = control("placeholderText", "Pesquisar")
        search.text = "BBB1234"
        checkTotals(8224, 5000, 1990, "Peças", 1234)
        search.text = ""
        enter("Abertura de", today)
        enter("Abertura até", today)
        compare(page.records.length, 2)
        checkTotals(10692, 7468, 1990, "Peças", 1234)
        enter("Abertura até", Qt.formatDate(previousDay, "dd/MM/yyyy"))
        compare(page.records.length, 0)
        verify(!!control("text", "A data final deve ser igual ou posterior à inicial."))
        enter("Abertura de", "")
        compare(page.records.length, 0)
        enter("Abertura até", "31/04/2026")
        verify(!!control("text", "Informe uma data final válida (DD/MM/AAAA)."))
        enter("Abertura até", today)
        compare(page.records.length, 2)
        selectOption(filter, "Entregue")
        selectOption(paymentFilter, "Pagando parcelado")
        compare(page.records.length, 1)
        compare(page.records[0].id, 1)
        checkTotals(8224, 5000, 1990, "Peças", 1234)
        search.text = "AAA1234"
        checkTotals(0, 0, 0, "Peças")
        search.text = ""
        selectOption(paymentFilter, "Pago")
        compare(page.records.length, 0)
        checkTotals(0, 0, 0, "Peças")
        selectOption(filter, "Em diagnóstico")
        verify(!lookup(window.contentItem, obj => obj.visible && obj.text === "Exportar OS em PDF"))
        verify(!window.pages.some(page => page[0] === "Vendas de balcão"))
        enter("Abertura de", "01/01/9999")
        click("Adicionar OS")
        pick("Cliente", 1)
        pick("Veículo (opcional)", 1)
        verify(workshop.addClient("Beto", "456"))
        pick("Cliente", 2)
        compare(control("caption", "Veículo (opcional)").recordId, 0)
        verify(!control("text", "Abrir ordem de serviço").enabled)
        pick("Funcionário responsável", 1)
        click("Abrir ordem de serviço")
        pick("Produto", 1)
        click("Incluir produto")
        click("Finalizar OS")
        tryCompare(confirm, "opened", true)
        confirm.accept()
        compare(control("caption", "Abertura de").text, "")
        compare(filter.currentText, "Todas as situações")
        compare(paymentFilter.currentText, "Todos os pagamentos")
        const order = workshop.orders()[0]
        verify(!!order.closed)
        const items = workshop.orderItems(order.id)
        compare(items.length, 1)
        compare(items[0].product_id, 1)
        compare(items[0].subtotal, 1990)
        compare(workshop.products()[0].stock, 1)
        compare(order.client_name, "Beto")
        verify(!order.vehicle_id)
        verify(!!control("text", "Sem veículo"))
        click("Funcionários")
        click("Mário")
        enter("Buscar no histórico", "Beto")
        checkTotals(1990, 0, 1990)
        tryVerify(() => !!lookup(window.contentItem, obj => obj.visible && obj.text === "Sem veículo"))
    }
}
