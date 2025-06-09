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
    function pick(caption, id) {
        const field = control("caption", caption)
        const combo = lookup(field, obj => typeof obj.activated === "function" && obj.textRole === "name")
        verify(!!combo)
        const index = combo.model.findIndex(row => row.id === id)
        verify(index > 0)
        combo.activated(index)
        compare(field.recordId, id)
    }

    function test_serviceAndSale() {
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
        click("Distribuidores")
        enter("Nome", "Distribuidora Norte")
        click("Cadastrar")
        click("Produtos")
        enter("Código", "F01")
        enter("Descrição", "Filtro de óleo")
        enter("Valor unitário (R$)", "19,90")
        pick("Distribuidor", 1)
        click("Cadastrar produto")
        click("Filtro de óleo\nF01")
        enter("Quantidade (+ entrada / − saída)", "3")
        enter("Motivo da movimentação", "Compra")
        click("Registrar movimento")

        click("Ordens de serviço")
        pick("Cliente", 1)
        pick("Veículo do cliente", 2)
        pick("Funcionário responsável", 1)
        enter("Descrição da solicitação", "Revisão anual")
        click("Abrir ordem de serviço")
        enter("Serviço executado", "Troca de óleo")
        enter("Valor unitário (R$)", "50")
        click("Incluir serviço")
        pick("Produto", 1)
        click("Incluir produto")
        compare(workshop.orderItems(1).length, 2)
        enter("Descrição da solicitação", "Revisão completa")
        click("Finalizar OS")
        const confirm = findChild(control("title", "Ordens de serviço"), "closeOrderDialog")
        verify(!!confirm)
        tryCompare(confirm, "opened", true)
        confirm.accept()
        compare(workshop.orders()[0].notes, "Revisão completa")
        verify(!!workshop.orders()[0].closed)

        const filter = lookup(window.contentItem, obj => obj.visible && obj.textAt && obj.textAt(0) === "Todas as situações")
        verify(!!filter)
        filter.activated(1)
        verify(!lookup(window.contentItem, obj => obj.visible && obj.text === "Exportar OS em PDF"))
        click("Vendas de balcão")
        pick("Produto", 1)
        click("Incluir produto")
        click("Produtos")
        click("Vendas de balcão")
        click("Concluir venda")
        compare(workshop.sales()[0].total, 1990)
        compare(workshop.products()[0].stock, 1)
        pick("Consultar venda registrada", 1)
        compare(workshop.saleItems(1)[0].description, "F01 · Filtro de óleo")
    }
}
