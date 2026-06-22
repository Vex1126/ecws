#ifndef PDFIUMENGINE_H
#define PDFIUMENGINE_H

#include <QByteArray>
#include <QImage>
#include <QMutex>
#include <QString>

/// 封装 PDFium：打开文档、页数、按宽度渲染单页为 QImage（PdfPagePaintItem 共用互斥）
class PdfiumEngine
{
public:
    PdfiumEngine();
    ~PdfiumEngine();

    PdfiumEngine(const PdfiumEngine &) = delete;
    PdfiumEngine &operator=(const PdfiumEngine &) = delete;

    bool loadDocument(const QString &filePath);
    /// 从 Qt 资源路径加载（qrc:/... 或 :/...）；PDF 字节常驻内存直至 closeDocument
    bool loadDocumentFromQtResource(const QString &qrcPath);
    void closeDocument();

    int pageCount() const;
    QImage renderPageToImage(int pageIndex, int maxWidthPixels);

    QMutex *mutex() { return &m_mutex; }

private:
    mutable QMutex m_mutex;
    void *m_doc = nullptr; // FPDF_DOCUMENT
    QByteArray m_ownedPdfBytes;
};

#endif
