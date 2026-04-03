/**
 * Workstation 协议栈自测（无真机）：加密开、往返编解码、错误密钥、feed 粘包/拆包。
 * 对应验证清单 A/B/C/E 中可在 CI/本地自动执行的部分。
 */
#include "workstation/WorkstationProtocolClient.h"

#include <QtCore/QCoreApplication>
#include <QtCore/QDebug>
#include <cstdlib>

namespace {

bool fail(const char *what)
{
    qWarning() << "FAIL:" << what;
    return false;
}

bool test_roundtrip(Ms::WorkstationProtocolClient &client)
{
    Workstation::Message in;
    in.set_type(Workstation::TypeVersionRequest);
    const QByteArray framed = client.packMessage(in);
    if (framed.isEmpty())
        return fail("packMessage returned empty");

    Workstation::Message out;
    QString err;
    if (!client.unpackFrame(framed, out, &err))
        return fail(qPrintable(QStringLiteral("unpackFrame: ") + err));
    if (out.type() != in.type())
        return fail("type mismatch after roundtrip");
    return true;
}

bool test_wrong_key(Ms::WorkstationProtocolClient &client)
{
    Workstation::Message in;
    in.set_type(Workstation::TypeVersionRequest);
    const QByteArray framed = client.packMessage(in);

    QByteArray badKey(16, 'A');
    QByteArray badIv(16, 'B');
    client.setAesKeyIv(badKey, badIv);

    Workstation::Message out;
    QString err;
    const bool ok = client.unpackFrame(framed, out, &err);
    // 恢复默认密钥供后续测试
    client.setAesKeyIv(QByteArrayLiteral("INESA Scientific"), QByteArrayLiteral("0123456789abcdef"));

    if (ok)
        return fail("wrong key should not unpack successfully");
    if (err.isEmpty())
        return fail("wrong key should set error string");
    return true;
}

bool test_feed_split(Ms::WorkstationProtocolClient &client)
{
    Workstation::Message in;
    in.set_type(Workstation::TypeVersionRequest);
    const QByteArray framed = client.packMessage(in);
    if (framed.size() < 4)
        return fail("framed too short");

    const int cut = framed.size() / 2;
    QString err;
    QList<Workstation::Message> a = client.feed(framed.left(cut), &err);
    if (!a.isEmpty())
        return fail("first partial feed should not emit complete message");
    QList<Workstation::Message> b = client.feed(framed.mid(cut), &err);
    if (b.size() != 1)
        return fail("split feed should yield exactly one message");
    if (b[0].type() != Workstation::TypeVersionRequest)
        return fail("split feed message type mismatch");
    return true;
}

bool test_data_request_matches_proto(Ms::WorkstationProtocolClient &client)
{
    Workstation::Message m = client.makeDataRequest(0, 42);
    if (!m.has_datarequest())
        return fail("makeDataRequest missing datarequest");
    if (m.datarequest().length() != 42u)
        return fail("DataRequest.length mismatch");
    return true;
}

} // namespace

int main(int argc, char *argv[])
{
    QCoreApplication app(argc, argv);

#if !defined(MS_EC_HAS_OPENSSL)
    qWarning() << "SKIP: MS_EC_HAS_OPENSSL not defined — build with OpenSSL for encryption tests";
    return 77;
#endif
#if !defined(MS_EC_WORKSTATION_PROTO_ENABLED)
    qWarning() << "SKIP: MS_EC_WORKSTATION_PROTO_ENABLED not defined";
    return 77;
#endif

    Ms::WorkstationProtocolClient client;
    client.setCryptoEnabled(true);

    int failed = 0;
    if (!test_roundtrip(client))
        ++failed;
    if (!test_wrong_key(client))
        ++failed;
    if (!test_feed_split(client))
        ++failed;
    if (!test_data_request_matches_proto(client))
        ++failed;

    if (failed) {
        qWarning() << "ec_workstation_selftest:" << failed << "case(s) failed";
        return 1;
    }
    qInfo() << "ec_workstation_selftest: all cases passed";
    return 0;
}
