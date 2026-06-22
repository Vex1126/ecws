#ifndef HELPPDFIUMCONTROLLERNOOP_H
#define HELPPDFIUMCONTROLLERNOOP_H

#include <QObject>
#include <QString>

/// 未链接 PDFium 时注入 QML，与 HelpPdfiumController 属性/方法名一致，避免 ReferenceError
class HelpPdfiumControllerNoop : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int pageCount READ pageCount NOTIFY pageCountChanged)
    Q_PROPERTY(QString loadError READ loadError NOTIFY loadErrorChanged)

public:
    explicit HelpPdfiumControllerNoop(QObject *parent = nullptr);

    int pageCount() const { return 0; }
    QString loadError() const { return QString(); }

    Q_INVOKABLE void reloadFromQrc(const QString &qrcPath);

signals:
    void pageCountChanged();
    void loadErrorChanged();
};

#endif
