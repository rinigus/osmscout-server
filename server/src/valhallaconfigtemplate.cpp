/*
 * This file is part of OSM Scout Server.
 * SPDX-License-Identifier: GPL-3.0-or-later
 */

#include "valhallaconfigtemplate.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QRegularExpression>
#include <QTextStream>

namespace ValhallaConfigTemplate {

QString select(const QString &basePath, const QVersionNumber &version) {
  const QFileInfo          base(basePath);
  const QDir               dir = base.dir();
  const QString            prefix = base.fileName() + QLatin1Char('-');
  const QRegularExpression pattern(
      QStringLiteral("^(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)\\.(0|[1-9][0-9]*)$"));
  QVersionNumber best;
  QString        selected;

  for (const QString &name :
       dir.entryList(QStringList() << prefix + QLatin1Char('*'), QDir::Files)) {
    const QRegularExpressionMatch match = pattern.match(name.mid(prefix.size()));
    if (!match.hasMatch())
      continue;

    bool      majorOk, minorOk, patchOk;
    const int major = match.captured(1).toInt(&majorOk);
    const int minor = match.captured(2).toInt(&minorOk);
    const int patch = match.captured(3).toInt(&patchOk);
    if (!majorOk || !minorOk || !patchOk)
      continue;

    const QVersionNumber candidate(major, minor, patch);
    if (candidate <= version && (selected.isEmpty() || candidate > best)) {
      best = candidate;
      selected = dir.filePath(name);
    }
  }
  
  return selected;
}

bool read(const QString &path, QString &contents) {
  contents.clear();
  QFile file(path);
  if (!file.open(QIODevice::ReadOnly | QIODevice::Text))
    return false;
  QTextStream   stream(&file);
  const QString result = stream.readAll();
  if (stream.status() != QTextStream::Ok || file.error() != QFileDevice::NoError)
    return false;
  contents = result;
  return true;
}

} // namespace ValhallaConfigTemplate
