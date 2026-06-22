#ifndef PDFPAGELISTMODEL_H
#define PDFPAGELISTMODEL_H

#include <QAbstractListModel>

/// 为 ListView 提供行（每行一个 pageIndex），配合 PdfPagePaintItem 懒加载渲染
class PdfPageListModel : public QAbstractListModel
{
    Q_OBJECT
    Q_PROPERTY(int count READ rowCount NOTIFY countChanged)

public:
    enum Roles { PageIndexRole = Qt::UserRole + 1 };

    explicit PdfPageListModel(QObject *parent = nullptr);

    int rowCount(const QModelIndex &parent = QModelIndex()) const override;
    QVariant data(const QModelIndex &index, int role = Qt::DisplayRole) const override;
    QHash<int, QByteArray> roleNames() const override;

    void setPageCount(int n);

signals:
    void countChanged();

private:
    int m_pageCount = 0;
};

#endif
