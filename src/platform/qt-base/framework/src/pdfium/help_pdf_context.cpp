#include "help_pdf_context.h"

#include "help_pdfium_controller.h"
#include "help_pdfium_controller_noop.h"
#include "pdf_page_list_model.h"
#include "pdf_page_paint_item.h"
#include "pdf_page_paint_item_noop.h"
#include "pdfium_engine.h"
#include "pdfium_runtime.h"

#include <QQmlApplicationEngine>
#include <QQmlContext>
#include <QQmlEngine>
#include <QtGlobal>

#include <memory>

class HelpPdfContext::Impl
{
public:
    Impl()
    {
#if defined(EC_HOST_HAVE_PDFIUM)
        PdfiumInitRuntime();
#endif
        m_pageModel = std::make_unique<PdfPageListModel>();
    }

    ~Impl()
    {
#if defined(EC_HOST_HAVE_PDFIUM)
        PdfiumShutdownRuntime();
#endif
    }

    void attachToEngine(QQmlApplicationEngine *engine)
    {
        if (!engine || !m_pageModel)
            return;

        engine->rootContext()->setContextProperty(QStringLiteral("helpPdfPageModel"), m_pageModel.get());
        QQmlEngine::setObjectOwnership(m_pageModel.get(), QQmlEngine::CppOwnership);

#if defined(EC_HOST_HAVE_PDFIUM)
        m_controller = std::make_unique<HelpPdfiumController>(&m_engine, m_pageModel.get());
        PdfPagePaintItem::setSharedEngine(&m_engine);
        qmlRegisterType<PdfPagePaintItem>("qtbase", 1, 0, "PdfPagePaintItem");
        engine->rootContext()->setContextProperty(QStringLiteral("helpPdfiumAvailable"), QVariant(true));
        engine->rootContext()->setContextProperty(QStringLiteral("helpPdfiumController"), m_controller.get());
        QQmlEngine::setObjectOwnership(m_controller.get(), QQmlEngine::CppOwnership);
#else
        m_controllerNoop = std::make_unique<HelpPdfiumControllerNoop>();
        qmlRegisterType<PdfPagePaintItemNoop>("qtbase", 1, 0, "PdfPagePaintItem");
        engine->rootContext()->setContextProperty(QStringLiteral("helpPdfiumAvailable"), QVariant(false));
        engine->rootContext()->setContextProperty(QStringLiteral("helpPdfiumController"), m_controllerNoop.get());
        QQmlEngine::setObjectOwnership(m_controllerNoop.get(), QQmlEngine::CppOwnership);
#endif
    }

#if defined(EC_HOST_HAVE_PDFIUM)
    PdfiumEngine m_engine;
    std::unique_ptr<HelpPdfiumController> m_controller;
#else
    std::unique_ptr<HelpPdfiumControllerNoop> m_controllerNoop;
#endif
    std::unique_ptr<PdfPageListModel> m_pageModel;
};

HelpPdfContext::HelpPdfContext()
    : m_impl(new Impl())
{
}

HelpPdfContext::~HelpPdfContext()
{
    delete m_impl;
    m_impl = nullptr;
}

void HelpPdfContext::attachToEngine(QQmlApplicationEngine *engine)
{
    if (m_impl)
        m_impl->attachToEngine(engine);
}
