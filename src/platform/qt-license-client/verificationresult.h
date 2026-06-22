#ifndef VERIFICATIONRESULT_H
#define VERIFICATIONRESULT_H

#include "license-client_global.h"
#include <QString>

class LICENSE_CLIENT_EXPORT VerificationResult
{
public:
    VerificationResult();
    VerificationResult(bool success, const QString &message);
    
    bool success() const { return m_success; }
    QString message() const { return m_message; }
    
    void setSuccess(bool success) { m_success = success; }
    void setMessage(const QString &message) { m_message = message; }

private:
    bool m_success;
    QString m_message;
};

#endif // VERIFICATIONRESULT_H
