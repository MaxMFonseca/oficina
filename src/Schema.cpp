#include "Schema.h"

void migrate(Database &db, const QList<QStringList> &versions)
{
    db.transact([&] {
        auto query = db.execute("PRAGMA user_version");
        query.next();
        const int current = query.value(0).toInt();
        query.finish();
        if (current > versions.size())
            throw std::runtime_error("O banco foi criado por uma versão mais recente.");
        for (int i = current; i < versions.size(); ++i) {
            for (const QString &sql : versions.at(i))
                db.execute(sql);
            db.execute(QString("PRAGMA user_version = %1").arg(i + 1));
        }
    });
}

void prepareWorkshop(Database &db)
{
    const bool keepArchivedContacts = !db.rows(
        "SELECT 1 FROM sqlite_schema s JOIN pragma_foreign_key_list(s.name) fk "
        "WHERE s.type='table' AND s.name<>'products' AND fk.[table]='distributors' LIMIT 1").isEmpty();
    migrate(db, {
        {
            R"(CREATE TABLE clients(id INTEGER PRIMARY KEY, name TEXT NOT NULL CHECK(length(trim(name)) > 0), phone TEXT))"
        },
        {
            R"(CREATE TABLE vehicles(id INTEGER PRIMARY KEY, client_id INTEGER NOT NULL REFERENCES clients(id), plate TEXT NOT NULL UNIQUE CHECK(length(plate)>0), model TEXT NOT NULL CHECK(length(trim(model))>0)))"
        },
        {
            R"(CREATE TABLE employees(id INTEGER PRIMARY KEY, name TEXT NOT NULL CHECK(length(trim(name))>0), phone TEXT))"
        },
        {
            R"(ALTER TABLE employees ADD COLUMN active INTEGER NOT NULL DEFAULT 1 CHECK(active IN (0,1)))"
        },
        {
            R"(CREATE TABLE distributors(id INTEGER PRIMARY KEY, name TEXT NOT NULL CHECK(length(trim(name))>0), phone TEXT))"
        },
        {
            R"(CREATE TABLE products(id INTEGER PRIMARY KEY, code TEXT COLLATE NOCASE NOT NULL UNIQUE CHECK(length(trim(code))>0), name TEXT NOT NULL CHECK(length(trim(name))>0), cents INTEGER NOT NULL CHECK(cents BETWEEN 0 AND 99999999)))"
        },
        {
            R"(ALTER TABLE products ADD COLUMN distributor_id INTEGER REFERENCES distributors(id))"
        },
        {
            R"(CREATE TABLE stock_moves(id INTEGER PRIMARY KEY, product_id INTEGER NOT NULL REFERENCES products(id), quantity INTEGER NOT NULL CHECK(quantity<>0), reason TEXT NOT NULL CHECK(length(trim(reason))>0), created TEXT NOT NULL DEFAULT (datetime('now','localtime'))))",
            R"(CREATE INDEX stock_product ON stock_moves(product_id))",
            R"(CREATE VIEW product_stock AS SELECT p.*, COALESCE(SUM(s.quantity),0) AS stock FROM products p LEFT JOIN stock_moves s ON p.id=s.product_id GROUP BY p.id)"
        },
        {
            R"(CREATE TABLE orders(
                id INTEGER PRIMARY KEY, vehicle_id INTEGER NOT NULL REFERENCES vehicles(id),
                employee_id INTEGER NOT NULL REFERENCES employees(id), client_name TEXT NOT NULL,
                client_phone TEXT, plate TEXT NOT NULL, model TEXT NOT NULL, employee_name TEXT NOT NULL,
                notes TEXT, opened TEXT NOT NULL DEFAULT (datetime('now','localtime')), closed TEXT
            ))"
        },
        {
            R"(CREATE TABLE order_items(
                id INTEGER PRIMARY KEY, order_id INTEGER NOT NULL REFERENCES orders(id),
                description TEXT NOT NULL CHECK(length(trim(description))>0),
                quantity INTEGER NOT NULL CHECK(quantity BETWEEN 1 AND 9999),
                cents INTEGER NOT NULL CHECK(cents BETWEEN 0 AND 99999999)
            ))",
            R"(CREATE INDEX order_item_order ON order_items(order_id))"
        },
        {
            R"(ALTER TABLE order_items ADD COLUMN product_id INTEGER REFERENCES products(id))"
        },
        {
            R"(CREATE TABLE sales(id INTEGER PRIMARY KEY, client_id INTEGER REFERENCES clients(id), client_name TEXT NOT NULL,
                created TEXT NOT NULL DEFAULT (datetime('now','localtime'))))",
            R"(CREATE TABLE sale_items(id INTEGER PRIMARY KEY, sale_id INTEGER NOT NULL REFERENCES sales(id),
                product_id INTEGER NOT NULL REFERENCES products(id), description TEXT NOT NULL,
                quantity INTEGER NOT NULL CHECK(quantity BETWEEN 1 AND 9999), cents INTEGER NOT NULL CHECK(cents>=0)))",
            R"(CREATE INDEX sale_item_sale ON sale_items(sale_id))"
        },
        {},
        {
            R"(ALTER TABLE products DROP COLUMN distributor_id)"
        },
        {
            keepArchivedContacts ? "ALTER TABLE distributors RENAME TO archived_distributors"
                                 : "DROP TABLE distributors"
        },
        {
            R"(ALTER TABLE stock_moves ADD COLUMN total_cents INTEGER CHECK(total_cents >= 0))"
        },
    });
}
