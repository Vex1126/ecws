#include "verificationresult.h"

VerificationResult::VerificationResult()
    : m_success(false)
{
}

VerificationResult::VerificationResult(bool success, const QString &message)
    : m_success(success)
    , m_message(message)
{
}
