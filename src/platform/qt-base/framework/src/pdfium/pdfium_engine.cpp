#include "pdfium_engine.h"

#include <QFile>
#include <QtGlobal>

#include "fpdfview.h"

namespace {

/// QML 常用 "qrc:/..."；QFile 读取资源需 ":/..."（见 QResource / RCC）
QString normalizeQtResourcePathForQFile(const QString &path)
{
    if (path.startsWith(QLatin1String("qrc:")))
        return QLatin1Char(':') + path.mid(4);
    return path;
}

} // namespace

PdfiumEngine::PdfiumEngine() = default;

PdfiumEngine::~PdfiumEngine()
{
    closeDocument();
}

bool PdfiumEngine::loadDocument(const QString &filePath)
{
    QMutexLocker lock(&m_mutex);
    if (m_doc) {
        FPDF_CloseDocument(static_cast<FPDF_DOCUMENT>(m_doc));
        m_doc = nullptr;
    }
    m_ownedPdfBytes.clear();
    if (filePath.isEmpty() || !QFile::exists(filePath))
        return false;

    const QByteArray utf8 = filePath.toUtf8();
    FPDF_DOCUMENT doc = FPDF_LoadDocument(utf8.constData(), nullptr);
    if (!doc) {
        qWarning("PdfiumEngine: FPDF_LoadDocument failed, lastError=%lu", static_cast<unsigned long>(FPDF_GetLastError()));
        return false;
    }
    m_doc = doc;
    return true;
}

bool PdfiumEngine::loadDocumentFromQtResource(const QString &qrcPath)
{
    QMutexLocker lock(&m_mutex);
    if (m_doc) {
        FPDF_CloseDocument(static_cast<FPDF_DOCUMENT>(m_doc));
        m_doc = nullptr;
    }
    m_ownedPdfBytes.clear();

    if (qrcPath.isEmpty())
        return false;

    const QString resPath = normalizeQtResourcePathForQFile(qrcPath);
    QFile f(resPath);
    if (!f.exists() || !f.open(QIODevice::ReadOnly)) {
        qWarning("PdfiumEngine: cannot open resource %s (tried %s)", qPrintable(qrcPath), qPrintable(resPath));
        return false;
    }
    m_ownedPdfBytes = f.readAll();
    f.close();
    if (m_ownedPdfBytes.isEmpty())
        return false;

    FPDF_DOCUMENT doc = FPDF_LoadMemDocument64(m_ownedPdfBytes.constData(),
                                            static_cast<size_t>(m_ownedPdfBytes.size()),
                                            nullptr);
    if (!doc) {
        qWarning("PdfiumEngine: FPDF_LoadMemDocument64 failed, lastError=%lu",
                 static_cast<unsigned long>(FPDF_GetLastError()));
        m_ownedPdfBytes.clear();
        return false;
    }
    m_doc = doc;
    return true;
}

void PdfiumEngine::closeDocument()
{
    QMutexLocker lock(&m_mutex);
    if (m_doc) {
        FPDF_CloseDocument(static_cast<FPDF_DOCUMENT>(m_doc));
        m_doc = nullptr;
    }
    m_ownedPdfBytes.clear();
}

int PdfiumEngine::pageCount() const
{
    QMutexLocker lock(&m_mutex);
    if (!m_doc)
        return 0;
    return FPDF_GetPageCount(static_cast<FPDF_DOCUMENT>(m_doc));
}

static QImage bitmapToQImage(FPDF_BITMAP bitmap, int width, int height)
{
    void *buf = FPDFBitmap_GetBuffer(bitmap);
    if (!buf || width <= 0 || height <= 0)
        return QImage();
    const int stride = FPDFBitmap_GetStride(bitmap);
    QImage out(width, height, QImage::Format_ARGB32);
    const auto *srcBase = static_cast<const unsigned char *>(buf);
    for (int y = 0; y < height; ++y) {
        auto *dst = reinterpret_cast<QRgb *>(out.scanLine(y));
        const unsigned char *src = srcBase + y * stride;
        for (int x = 0; x < width; ++x) {
            const unsigned char b = src[x * 4 + 0];
            const unsigned char g = src[x * 4 + 1];
            const unsigned char r = src[x * 4 + 2];
            dst[x] = qRgba(r, g, b, 255);
        }
    }
    return out;
}

QImage PdfiumEngine::renderPageToImage(int pageIndex, int maxWidthPixels)
{
    QMutexLocker lock(&m_mutex);
    if (!m_doc || pageIndex < 0 || maxWidthPixels < 32)
        return QImage();

    const int total = FPDF_GetPageCount(static_cast<FPDF_DOCUMENT>(m_doc));
    if (pageIndex >= total)
        return QImage();

    FPDF_PAGE page = FPDF_LoadPage(static_cast<FPDF_DOCUMENT>(m_doc), pageIndex);
    if (!page)
        return QImage();

    const double pw = FPDF_GetPageWidthF(page);
    const double ph = FPDF_GetPageHeightF(page);
    if (pw <= 0.0 || ph <= 0.0) {
        FPDF_ClosePage(page);
        return QImage();
    }

    const int w = qMin(maxWidthPixels, 8192);
    const int h = qMax(1, static_cast<int>(ph * (static_cast<double>(w) / pw)));

    FPDF_BITMAP bitmap = FPDFBitmap_CreateEx(w, h, FPDFBitmap_BGRA, nullptr, 0);
    if (!bitmap) {
        FPDF_ClosePage(page);
        return QImage();
    }
    FPDFBitmap_FillRect(bitmap, 0, 0, w, h, 0xFFFFFFFF);
    FPDF_RenderPageBitmap(bitmap, page, 0, 0, w, h, 0, FPDF_ANNOT);

    QImage img = bitmapToQImage(bitmap, w, h);
    FPDFBitmap_Destroy(bitmap);
    FPDF_ClosePage(page);
    return img;
}
