#include "pdf_page_list_model.h"

PdfPageListModel::PdfPageListModel(QObject *parent)
    : QAbstractListModel(parent)
{
}

int PdfPageListModel::rowCount(const QModelIndex &parent) const
{
    if (parent.isValid())
        return 0;
    return m_pageCount;
}

QVariant PdfPageListModel::data(const QModelIndex &index, int role) const
{
    if (!index.isValid() || index.row() < 0 || index.row() >= m_pageCount)
        return {};
    if (role == PageIndexRole || role == Qt::DisplayRole)
        return index.row();
    return {};
}

QHash<int, QByteArray> PdfPageListModel::roleNames() const
{
    return {{PageIndexRole, "pageIndex"}};
}

void PdfPageListModel::setPageCount(int n)
{
    if (n < 0)
        n = 0;
    if (n == m_pageCount)
        return;
    beginResetModel();
    m_pageCount = n;
    endResetModel();
    emit countChanged();
}
