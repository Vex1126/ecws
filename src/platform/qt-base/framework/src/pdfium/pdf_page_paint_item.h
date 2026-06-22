#ifndef PDFPAGEPAINTITEM_H
#define PDFPAGEPAINTITEM_H

#include <QMutex>
#include <QImage>
#include <QQuickPaintedItem>

class PdfiumEngine;

/// 主线程渲染 PDF 页为 QImage，在 paint() 中绘制
class PdfPagePaintItem : public QQuickPaintedItem
{
    Q_OBJECT
    Q_PROPERTY(int pageIndex READ pageIndex WRITE setPageIndex NOTIFY pageIndexChanged)
    Q_PROPERTY(int renderWidth READ renderWidth WRITE setRenderWidth NOTIFY renderWidthChanged)

public:
    explicit PdfPagePaintItem(QQuickItem *parent = nullptr);

    static void setSharedEngine(PdfiumEngine *engine);

    int pageIndex() const { return m_pageIndex; }
    void setPageIndex(int v);

    int renderWidth() const { return m_renderWidth; }
    void setRenderWidth(int v);

    void paint(QPainter *painter) override;

protected:
    void componentComplete() override;
    void geometryChange(const QRectF &newGeometry, const QRectF &oldGeometry) override;

signals:
    void pageIndexChanged();
    void renderWidthChanged();

private:
    void scheduleRender();
    void doRender();
    void updateImplicitHeightForWidth();

    static PdfiumEngine *s_engine;

    int m_pageIndex = 0;
    int m_renderWidth = 1024;
    QImage m_image;
    QMutex m_imageMutex;
    bool m_renderScheduled = false;
};

#endif
