#include "Workshop.h"

#include <QBuffer>
#include <QFile>
#include <QLocale>
#include <QPageSize>
#include <QPdfWriter>
#include <QSaveFile>
#include <QTextDocument>

static QString escaped(const QVariantMap &row, const QString &key)
{
    return row.value(key).toString().toHtmlEscaped().replace('\n', "<br>");
}

static QString amount(qlonglong cents)
{
    const QLocale locale(QLocale::Portuguese, QLocale::Brazil);
    return locale.toCurrencyString(cents / 100.0);
}

static QString orderHtml(const QVariantMap &order, const QVariantList &items)
{
    QString html = QStringLiteral("<h1>Ordem de serviço · %1</h1><p><b>Etapa: %2</b><br>"
                                  "Pagamento: %3<br>Abertura: %4")
                       .arg(QString::number(order.value("id").toInt()), escaped(order, "stage"),
                            escaped(order, "payment_status"), escaped(order, "opened"));
    if (!order.value("closed").isNull())
        html += "<br>Finalizada em " + escaped(order, "closed");
    html += QStringLiteral("</p><p><b>Cliente</b> · %1<br><b>Telefone</b> · %2")
                .arg(escaped(order, "client_name"), escaped(order, "client_phone"));
    if (!order.value("vehicle_id").isNull())
        html += QStringLiteral("<br><b>Veículo</b> · %1 · %2").arg(escaped(order, "plate"), escaped(order, "model"));
    html += QStringLiteral("<br><b>Responsável</b> · %1</p><p><b>Solicitação</b><br>%2</p>")
                .arg(escaped(order, "employee_name"), escaped(order, "notes"));
    html += "<table width='100%' cellspacing='0' cellpadding='5'><thead><tr bgcolor='#e1ebe5'>"
            "<th align='left'>Tipo</th><th align='left'>Descrição</th><th>Qtd.</th>"
            "<th align='right'>Unitário</th><th align='right'>Subtotal</th></tr></thead>";
    qlonglong products = 0;
    qlonglong services = 0;
    qlonglong externalCharges = 0;
    for (const auto &entry : items) {
        const auto row = entry.toMap();
        const bool external = row.value("is_external").toBool();
        const qlonglong cents = row.value("cents").toLongLong();
        const int quantity = row.value("quantity").toInt();
        const qlonglong subtotal = cents * quantity;
        QString type;
        if (external) {
            type = "Externo";
            externalCharges += subtotal;
        } else if (row.value("product_id").isNull()) {
            type = "Serviço";
            services += subtotal;
        } else {
            type = "Produto";
            products += subtotal;
        }
        html += QStringLiteral("<tr><td>%1</td><td>%2</td><td align='center'>%3</td>"
                               "<td align='right'>%4</td><td align='right'>%5</td></tr>")
                    .arg(type, escaped(row, "description"), external ? QString() : QString::number(quantity),
                         external ? QString() : amount(cents), amount(subtotal));
    }
    html += QStringLiteral("</table><p align='right'>Serviços: %1<br>Produtos: %2<br>"
                           "Valores externos: %3<br><b>Total: %4</b></p>")
                .arg(amount(services), amount(products), amount(externalCharges), amount(services + products + externalCharges));
    return html;
}

bool Workshop::exportOrder(int orderId, const QUrl &destination)
{
    try {
        QVariantMap order;
        QVariantList items;
        db.transact([&] {
            const auto orders = db.rows("SELECT * FROM orders WHERE id=?", {orderId});
            if (orders.isEmpty())
                throw std::runtime_error("Ordem não encontrada.");
            order = orders.first().toMap();
            items = db.rows("SELECT * FROM order_items WHERE order_id=? ORDER BY id", {orderId});
        });
        const auto render = [&](QIODevice &device) {
            QPdfWriter writer(&device);
            writer.setTitle(QString("Ordem de serviço %1").arg(orderId));
            writer.setPageSize(QPageSize(QPageSize::A4));
            writer.setPageMargins(QMarginsF(16, 16, 16, 16), QPageLayout::Millimeter);
            QTextDocument document;
            document.setDefaultFont(QFont("Sans Serif", 10));
            document.setHtml(orderHtml(order, items));
            document.print(&writer);
        };
#ifdef Q_OS_ANDROID
        if (destination.scheme() == "content") {
            QBuffer buffer;
            buffer.open(QIODevice::WriteOnly);
            render(buffer);
            QFile document(destination.toString(QUrl::FullyEncoded));
            if (!document.open(QIODevice::WriteOnly | QIODevice::Truncate)
                || document.write(buffer.data()) != buffer.size() || !document.flush())
                throw std::runtime_error(document.errorString().toStdString());
            return true;
        }
#endif
        QSaveFile file(destination.toLocalFile());
        if (!destination.isLocalFile() || !file.open(QIODevice::WriteOnly))
            throw std::runtime_error("Não foi possível abrir o destino do PDF.");
        render(file);
        if (!file.commit())
            throw std::runtime_error(file.errorString().toStdString());
        return true;
    } catch (const std::exception &error) {
        emit failed(QString::fromUtf8(error.what()));
        return false;
    }
}
