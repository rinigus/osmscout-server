/*
 * This file is part of OSM Scout Server.
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#ifndef VALHALLACONFIGTEMPLATE_H
#define VALHALLACONFIGTEMPLATE_H

#include <QString>
#include <QVersionNumber>

namespace ValhallaConfigTemplate {

// basePath is the installed template path without the version suffix.
QString select(const QString &basePath, const QVersionNumber &version);
bool    read(const QString &path, QString &contents);

} // namespace ValhallaConfigTemplate

#endif
