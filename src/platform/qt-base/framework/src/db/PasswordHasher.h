#ifndef QT_BASE_PASSWORD_HASHER_H
#define QT_BASE_PASSWORD_HASHER_H

#include "qtbase_export.h"
#include <QString>

namespace PasswordHasher {

/// PBKDF2-HMAC-SHA256，格式：pbkdf2$<iterations>$<saltHex>$<hashHex>
QT_BASE_EXPORT QString hashPassword(const QString& plainPassword);
QT_BASE_EXPORT bool verifyPassword(const QString& storedHash, const QString& plainPassword);
QT_BASE_EXPORT bool isModernHash(const QString& storedHash);

} // namespace PasswordHasher

#endif
