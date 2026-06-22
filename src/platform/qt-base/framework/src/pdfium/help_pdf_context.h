#ifndef HELP_PDF_CONTEXT_H
#define HELP_PDF_CONTEXT_H

#include "qtbase_export.h"

class QQmlApplicationEngine;

/// 帮助 PDF：向 QML 引擎注册 PdfPagePaintItem 与 helpPdf* 上下文属性
class QT_BASE_EXPORT HelpPdfContext
{
public:
    HelpPdfContext();
    ~HelpPdfContext();

    HelpPdfContext(const HelpPdfContext &) = delete;
    HelpPdfContext &operator=(const HelpPdfContext &) = delete;

    void attachToEngine(QQmlApplicationEngine *engine);

private:
    class Impl;
    Impl *m_impl = nullptr;
};

#endif
