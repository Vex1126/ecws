#include "ClipboardHelper.h"
#include <QGuiApplication>
#include <QClipboard>

void ClipboardHelper::setText(const QString &text)
{
    QGuiApplication::clipboard()->setText(text);
}
