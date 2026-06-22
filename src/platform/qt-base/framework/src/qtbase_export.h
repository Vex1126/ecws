#ifndef QT_BASE_EXPORT_H
#define QT_BASE_EXPORT_H

#include <QtCore/qglobal.h>

#if defined(QT_BASE_LIBRARY)
#  define QT_BASE_EXPORT Q_DECL_EXPORT
#else
#  define QT_BASE_EXPORT Q_DECL_IMPORT
#endif

#endif // QT_BASE_EXPORT_H
