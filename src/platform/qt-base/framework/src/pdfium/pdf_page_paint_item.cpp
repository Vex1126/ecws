#include "pdf_page_paint_item.h"

#include "pdfium_engine.h"

#include <QPainter>
#include <QtGlobal>
#include <QTimer>
#include <utility>

PdfiumEngine *PdfPagePaintItem::s_engine = nullptr;

PdfPagePaintItem::PdfPagePaintItem(QQuickItem *parent)
    : QQuickPaintedItem(parent)
{
}

void PdfPagePaintItem::setSharedEngine(PdfiumEngine *engine)
{
    s_engine = engine;
}

void PdfPagePaintItem::setPageIndex(int v)
{
    if (v == m_pageIndex)
        return;
    m_pageIndex = v;
    emit pageIndexChanged();
    scheduleRender();
}

void PdfPagePaintItem::setRenderWidth(int v)
{
    v = qMax(32, v);
    if (v == m_renderWidth)
        return;
    m_renderWidth = v;
    emit renderWidthChanged();
    scheduleRender();
}

void PdfPagePaintItem::componentComplete()
{
    QQuickPaintedItem::componentComplete();
    scheduleRender();
}

void PdfPagePaintItem::geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry)
{
    QQuickPaintedItem::geometryChange(newGeometry, oldGeometry);
    if (!qFuzzyCompare(newGeometry.width(), oldGeometry.width()))
        updateImplicitHeightForWidth();
}

void PdfPagePaintItem::updateImplicitHeightForWidth()
{
    QMutexLocker lock(&m_imageMutex);
    if (m_image.isNull()) {
        setImplicitHeight(400);
        return;
    }
    const qreal iw = m_image.width();
    const qreal ih = m_image.height();
    if (iw <= 0.0)
        return;
    const qreal itemW = width() > 0 ? width() : qreal(m_renderWidth);
    if (itemW <= 0.0) {
        setImplicitHeight(400);
        return;
    }
    setImplicitHeight(itemW * ih / iw);
}

void PdfPagePaintItem::scheduleRender()
{
    if (m_renderScheduled)
        return;
    m_renderScheduled = true;
    QTimer::singleShot(0, this, [this]() {
        m_renderScheduled = false;
        doRender();
    });
}

void PdfPagePaintItem::doRender()
{
    if (!s_engine) {
        qWarning("PdfPagePaintItem: shared PdfiumEngine not set");
        return;
    }
    QImage img = s_engine->renderPageToImage(m_pageIndex, m_renderWidth);
    {
        QMutexLocker lock(&m_imageMutex);
        m_image = std::move(img);
    }
    updateImplicitHeightForWidth();
    update();
}

void PdfPagePaintItem::paint(QPainter *painter)
{
    QImage img;
    {
        QMutexLocker lock(&m_imageMutex);
        img = m_image;
    }
    if (img.isNull())
        return;
    painter->setRenderHint(QPainter::SmoothPixmapTransform, true);
    painter->drawImage(boundingRect(), img);
}
