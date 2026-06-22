#ifndef PDFPAGEPAINTITEMNOOP_H
#define PDFPAGEPAINTITEMNOOP_H

#include <QQuickPaintedItem>

/// 未启用 PDFium 时向 QML 注册为「PdfPagePaintItem」，避免 help_pdf_placeholder_panel.qml 解析失败
class PdfPagePaintItemNoop : public QQuickPaintedItem
{
    Q_OBJECT
    Q_PROPERTY(int pageIndex READ pageIndex WRITE setPageIndex NOTIFY pageIndexChanged)
    Q_PROPERTY(int renderWidth READ renderWidth WRITE setRenderWidth NOTIFY renderWidthChanged)

public:
    explicit PdfPagePaintItemNoop(QQuickItem *parent = nullptr);

    int pageIndex() const { return m_pageIndex; }
    void setPageIndex(int v);

    int renderWidth() const { return m_renderWidth; }
    void setRenderWidth(int v);

    void paint(QPainter *painter) override;

signals:
    void pageIndexChanged();
    void renderWidthChanged();

private:
    int m_pageIndex = 0;
    int m_renderWidth = 1024;
};

#endif
