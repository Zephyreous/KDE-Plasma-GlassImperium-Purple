// SPDX-License-Identifier: GPL-2.0-or-later
#include "appmodel.h"
#include <QDir>
#include <QFileInfo>
#include <QHash>
#include <QProcess>
#include <QSet>
#include <QSettings>
#include <QStandardPaths>
#include <algorithm>

namespace {
// Categorías principales del menú de aplicaciones (nombre en inglés, clave XDG).
const QList<QPair<QString, QString>> kCategories = {
    {QStringLiteral("Internet"), QStringLiteral("Network")},
    {QStringLiteral("Office"), QStringLiteral("Office")},
    {QStringLiteral("Graphics"), QStringLiteral("Graphics")},
    {QStringLiteral("Multimedia"), QStringLiteral("AudioVideo")},
    {QStringLiteral("Development"), QStringLiteral("Development")},
    {QStringLiteral("Games"), QStringLiteral("Game")},
    {QStringLiteral("Utilities"), QStringLiteral("Utility")},
    {QStringLiteral("System"), QStringLiteral("System")},
    {QStringLiteral("Settings"), QStringLiteral("Settings")},
};
const int kRecentLimit = 15;
const int kFrequentLimit = 15;
}

AppModel::AppModel(QObject *parent)
    : QAbstractListModel(parent)
{
    load();
    applyFilter();
}

QStringList AppModel::readList(const char *key) const
{
    QSettings s(QStringLiteral("GlassImperium"), QStringLiteral("dynamicmenu"));
    return s.value(QLatin1String(key)).toStringList();
}

void AppModel::writeList(const char *key, const QStringList &list) const
{
    QSettings s(QStringLiteral("GlassImperium"), QStringLiteral("dynamicmenu"));
    s.setValue(QLatin1String(key), list);
}

void AppModel::load()
{
    const QStringList dirs = QStandardPaths::locateAll(QStandardPaths::ApplicationsLocation, QString(),
                                                       QStandardPaths::LocateDirectory);
    QSet<QString> seen;
    for (const QString &dir : dirs) {
        const QFileInfoList files = QDir(dir).entryInfoList({QStringLiteral("*.desktop")}, QDir::Files);
        for (const QFileInfo &fi : files) {
            if (seen.contains(fi.fileName()))
                continue;
            seen.insert(fi.fileName());

            QSettings s(fi.absoluteFilePath(), QSettings::IniFormat);
            s.beginGroup(QStringLiteral("Desktop Entry"));
            const bool hidden = s.value(QStringLiteral("NoDisplay"), false).toBool()
                             || s.value(QStringLiteral("Hidden"), false).toBool();
            const QString type = s.value(QStringLiteral("Type")).toString();
            if (hidden || type != QLatin1String("Application")) {
                s.endGroup();
                continue;
            }
            AppEntry e;
            e.name = s.value(QStringLiteral("Name[es]"), s.value(QStringLiteral("Name"))).toString();
            e.icon = s.value(QStringLiteral("Icon")).toString();
            e.exec = s.value(QStringLiteral("Exec")).toString();
            e.categories = s.value(QStringLiteral("Categories")).toString().split(QLatin1Char(';'), Qt::SkipEmptyParts);
            e.desktopId = fi.fileName();
            s.endGroup();
            if (!e.name.isEmpty() && !e.exec.isEmpty())
                m_all.append(e);
        }
    }
    std::sort(m_all.begin(), m_all.end(), [](const AppEntry &a, const AppEntry &b) {
        return a.name.compare(b.name, Qt::CaseInsensitive) < 0;
    });
}

int AppModel::indexOfDesktopId(const QString &id) const
{
    for (int i = 0; i < m_all.size(); ++i)
        if (m_all[i].desktopId == id)
            return i;
    return -1;
}

bool AppModel::matches(const AppEntry &e) const
{
    if (!m_filter.isEmpty())
        return e.name.contains(m_filter, Qt::CaseInsensitive);
    if (m_category == QLatin1String("All"))
        return true;
    if (m_category == QLatin1String("Favorites"))
        return readList("favorites").contains(e.desktopId);
    if (m_category == QLatin1String("Recently Used") || m_category == QLatin1String("Frequently Used"))
        return false; // se rellena en applyFilter con orden propio
    for (const auto &c : kCategories)
        if (c.first == m_category)
            return e.categories.contains(c.second);
    return false;
}

void AppModel::applyFilter()
{
    beginResetModel();
    m_visible.clear();

    if (m_filter.isEmpty() && m_category == QLatin1String("Recently Used")) {
        const QStringList recent = readList("recent");
        for (const QString &id : recent) {
            const int i = indexOfDesktopId(id);
            if (i >= 0 && m_visible.size() < kRecentLimit)
                m_visible.append(i);
        }
    } else if (m_filter.isEmpty() && m_category == QLatin1String("Frequently Used")) {
        const QString key = QStringLiteral("counts");
        QSettings s(QStringLiteral("GlassImperium"), QStringLiteral("dynamicmenu"));
        const QVariantMap counts = s.value(key).toMap();
        QVector<QPair<int, int>> ranked; // (contador, índice)
        for (auto it = counts.cbegin(); it != counts.cend(); ++it) {
            const int i = indexOfDesktopId(it.key());
            if (i >= 0)
                ranked.append({it.value().toInt(), i});
        }
        std::sort(ranked.begin(), ranked.end(), [](const QPair<int, int> &a, const QPair<int, int> &b) {
            return a.first > b.first;
        });
        for (const auto &r : ranked)
            if (m_visible.size() < kFrequentLimit)
                m_visible.append(r.second);
    } else if (m_filter.isEmpty() && m_category == QLatin1String("Favorites")) {
        const QStringList favs = readList("favorites");
        for (const QString &id : favs) {
            const int i = indexOfDesktopId(id);
            if (i >= 0)
                m_visible.append(i);
        }
    } else {
        for (int i = 0; i < m_all.size(); ++i)
            if (matches(m_all[i]))
                m_visible.append(i);
    }
    endResetModel();
}

QStringList AppModel::availableCategories() const
{
    QStringList out;
    out << QStringLiteral("Favorites") << QStringLiteral("Frequently Used") << QStringLiteral("Recently Used")
        << QStringLiteral("All");
    for (const auto &c : kCategories) {
        for (const AppEntry &e : m_all) {
            if (e.categories.contains(c.second)) {
                out << c.first;
                break;
            }
        }
    }
    return out;
}

void AppModel::setFilter(const QString &text)
{
    if (m_filter == text)
        return;
    m_filter = text;
    applyFilter();
    Q_EMIT filterChanged();
}

void AppModel::setCategory(const QString &name)
{
    if (m_category == name)
        return;
    m_category = name;
    applyFilter();
    Q_EMIT categoryChanged();
}

QString AppModel::visibleId(int row) const
{
    if (row < 0 || row >= m_visible.size())
        return {};
    return m_all[m_visible[row]].desktopId;
}

bool AppModel::isFavorite(int row) const
{
    return readList("favorites").contains(visibleId(row));
}

void AppModel::toggleFavorite(int row)
{
    const QString id = visibleId(row);
    if (id.isEmpty())
        return;
    QStringList favs = readList("favorites");
    if (favs.contains(id))
        favs.removeAll(id);
    else
        favs.append(id);
    writeList("favorites", favs);
    if (m_category == QLatin1String("Favorites"))
        applyFilter();
    else
        Q_EMIT dataChanged(index(row, 0), index(row, 0), {FavoriteRole});
}

int AppModel::rowCount(const QModelIndex &parent) const
{
    return parent.isValid() ? 0 : m_visible.size();
}

QVariant AppModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() >= m_visible.size())
        return {};
    const AppEntry &e = m_all[m_visible[index.row()]];
    switch (role) {
    case NameRole: return e.name;
    case IconRole: return e.icon;
    case DesktopIdRole: return e.desktopId;
    case FavoriteRole: return readList("favorites").contains(e.desktopId);
    }
    return {};
}

QHash<int, QByteArray> AppModel::roleNames() const
{
    return {{NameRole, "name"}, {IconRole, "icon"}, {DesktopIdRole, "desktopId"}, {FavoriteRole, "favorite"}};
}

void AppModel::launch(int row)
{
    if (row < 0 || row >= m_visible.size())
        return;
    const AppEntry &e = m_all[m_visible[row]];

    // Registro de uso: frecuencia y lista de recientes (la más reciente primero).
    {
        QSettings s(QStringLiteral("GlassImperium"), QStringLiteral("dynamicmenu"));
        QVariantMap counts = s.value(QStringLiteral("counts")).toMap();
        counts[e.desktopId] = counts.value(e.desktopId, 0).toInt() + 1;
        s.setValue(QStringLiteral("counts"), counts);
    }
    QStringList recent = readList("recent");
    recent.removeAll(e.desktopId);
    recent.prepend(e.desktopId);
    while (recent.size() > kRecentLimit)
        recent.removeLast();
    writeList("recent", recent);

    // Quita los códigos de campo del Exec (%u, %F, ...) y ejecuta el comando.
    QString cmd = e.exec;
    for (const char *code : {"%f", "%F", "%u", "%U", "%i", "%c", "%k"})
        cmd.remove(QLatin1String(code));
    const QStringList parts = QProcess::splitCommand(cmd.trimmed());
    if (!parts.isEmpty())
        QProcess::startDetached(parts.first(), parts.mid(1));
}
