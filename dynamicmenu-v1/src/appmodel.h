// AppModel: aplicaciones instaladas (.desktop) con categorías, favoritos y uso reciente/frecuente.
// SPDX-License-Identifier: GPL-2.0-or-later
#pragma once
#include <QAbstractListModel>
#include <QStringList>
#include <QVector>

struct AppEntry {
    QString name;
    QString icon;
    QString exec;
    QString desktopId;
    QStringList categories;
};

class AppModel : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(QString filter READ filter WRITE setFilter NOTIFY filterChanged)
    Q_PROPERTY(QString category READ category WRITE setCategory NOTIFY categoryChanged)
public:
    enum Roles { NameRole = Qt::UserRole + 1, IconRole, DesktopIdRole, FavoriteRole };
    explicit AppModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role) const override;
    QHash<int, QByteArray> roleNames() const override;

    QString filter() const { return m_filter; }
    void setFilter(const QString &text);
    QString category() const { return m_category; }
    void setCategory(const QString &name);

    // Categorías principales que tienen aplicaciones, en orden fijo.
    Q_INVOKABLE QStringList availableCategories() const;
    // Lanza la app de la fila visible indicada y registra el uso.
    Q_INVOKABLE void launch(int row);
    // Añade o quita de favoritos la app de la fila visible.
    Q_INVOKABLE void toggleFavorite(int row);
    Q_INVOKABLE bool isFavorite(int row) const;
    // Número de aplicaciones en la lista visible.
    Q_INVOKABLE int count() const { return m_visible.size(); }

Q_SIGNALS:
    void filterChanged();
    void categoryChanged();

private:
    void load();
    void applyFilter();
    bool matches(const AppEntry &e) const;
    int indexOfDesktopId(const QString &id) const;
    QStringList readList(const char *key) const;
    void writeList(const char *key, const QStringList &list) const;
    QString visibleId(int row) const;

    QVector<AppEntry> m_all;
    QVector<int> m_visible;
    QString m_filter;
    QString m_category = QStringLiteral("All");
};
