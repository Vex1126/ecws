#include "pdf_page_paint_item_noop.h"

#include <QPainter>
#include <QtGlobal>

PdfPagePaintItemNoop::PdfPagePaintItemNoop(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
    setImplicitHeight(1);
}

void PdfPagePaintItemNoop::setPageIndex(int v)
{
    if (v == m_pageIndex)
        return;
    m_pageIndex = v;
    emit pageIndexChanged();
}

void PdfPagePaintItemNoop::setRenderWidth(int v)
{
    v = qMax(32, v);
    if (v == m_renderWidth)
        return;
    m_renderWidth = v;
    emit renderWidthChanged();
}

void PdfPagePaintItemNoop::paint(QPainter *painter)
{
    Q_UNUSED(painter);
}
