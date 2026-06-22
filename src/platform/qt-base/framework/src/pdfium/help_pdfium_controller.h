#ifndef HELPPDFIUMCONTROLLER_H
#define HELPPDFIUMCONTROLLER_H

#include <QObject>
#include <QString>

class PdfiumEngine;
class PdfPageListModel;

/// 从 Qt 资源路径或本地文件路径加载帮助 PDF，更新 PdfPageListModel
class HelpPdfiumController : public QObject
{
    Q_OBJECT
    Q_PROPERTY(int pageCount READ pageCount NOTIFY pageCountChanged)
    Q_PROPERTY(QString loadError READ loadError NOTIFY loadErrorChanged)

public:
    explicit HelpPdfiumController(PdfiumEngine *engine, PdfPageListModel *pageModel, QObject *parent = nullptr);

    int pageCount() const { return m_pageCount; }
    QString loadError() const { return m_loadError; }

    Q_INVOKABLE void reloadFromQrc(const QString &qrcPath);

signals:
    void pageCountChanged();
    void loadErrorChanged();

private:
    PdfiumEngine *m_engine = nullptr;
    PdfPageListModel *m_pageModel = nullptr;
    int m_pageCount = 0;
    QString m_loadError;
    QString m_lastSource;
};

#endif
