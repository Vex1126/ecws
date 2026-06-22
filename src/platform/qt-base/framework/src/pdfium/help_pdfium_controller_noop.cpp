#include "help_pdfium_controller_noop.h"

HelpPdfiumControllerNoop::HelpPdfiumControllerNoop(QObject *parent)
    : QObject(parent)
{
}

void HelpPdfiumControllerNoop::reloadFromQrc(const QString &qrcPath)
{
    Q_UNUSED(qrcPath);
}
