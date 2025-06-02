#pragma once

#include "Database.h"
#include <QStringList>

void migrate(Database &db, const QList<QStringList> &versions);
void prepareWorkshop(Database &db);
