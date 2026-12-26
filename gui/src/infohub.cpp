/*
 * This file is part of OSM Scout Server.
 *
 * SPDX-FileCopyrightText: 2021 Rinigus https://github.com/rinigus
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#include "infohub.h"

/*
 * Implementation of interface class InfoHub
 */

InfoHub::InfoHub(const QString &service, const QString &path, const QDBusConnection &connection,
                 QObject *parent)
  : QDBusAbstractInterface(service, path, staticInterfaceName(), connection, parent) {
  connect(this, &InfoHub::reloadData, &InfoHub::errorChanged);
  connect(this, &InfoHub::reloadData, &InfoHub::queueChanged);
}

InfoHub::~InfoHub() {}
