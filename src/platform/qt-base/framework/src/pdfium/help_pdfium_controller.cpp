#include "help_pdfium_controller.h"

#include "pdf_page_list_model.h"
#include "pdfium_engine.h"
#include <QUrl>

HelpPdfiumController::HelpPdfiumController(PdfiumEngine *engine, PdfPageListModel *pageModel, QObject *parent)
    : QObject(parent)
    , m_engine(engine)
    , m_pageModel(pageModel)
{
}

void HelpPdfiumController::reloadFromQrc(const QString &qrcPath)
{
    if (!m_engine) {
        m_loadError = QStringLiteral("内部错误：未初始化 PDF 引擎");
        emit loadErrorChanged();
        emit pageCountChanged();
        return;
    }

    if (qrcPath.isEmpty()) {
        m_loadError = QStringLiteral("未配置 PDF 资源路径");
        m_pageCount = 0;
        if (m_pageModel)
            m_pageModel->setPageCount(0);
        emit loadErrorChanged();
        emit pageCountChanged();
        return;
    }

    if (qrcPath == m_lastSource && m_engine->pageCount() > 0) {
        m_loadError.clear();
        emit loadErrorChanged();
        return;
    }

    m_lastSource = qrcPath;
    m_loadError.clear();
    m_pageCount = 0;
    if (m_pageModel)
        m_pageModel->setPageCount(0);
    emit pageCountChanged();
    emit loadErrorChanged();

    bool loadOk = false;
    const QUrl sourceUrl(qrcPath);
    if (sourceUrl.isValid() && sourceUrl.isLocalFile()) {
        loadOk = m_engine->loadDocument(sourceUrl.toLocalFile());
    } else if (qrcPath.startsWith(QStringLiteral("qrc:")) || qrcPath.startsWith(QStringLiteral(":/"))) {
        loadOk = m_engine->loadDocumentFromQtResource(qrcPath);
    } else {
        loadOk = m_engine->loadDocument(qrcPath);
    }

    if (!loadOk) {
        m_loadError = QStringLiteral("无法打开 PDF 文件或资源");
        emit loadErrorChanged();
        emit pageCountChanged();
        return;
    }

    m_pageCount = m_engine->pageCount();
    if (m_pageModel)
        m_pageModel->setPageCount(m_pageCount);
    emit pageCountChanged();
    emit loadErrorChanged();
}
