# License Client C++ Library

这是一个C++版本的License客户端库，从Java版本改写而来，用于验证License。

## 功能特性

- 硬件指纹生成（基于MAC地址、CPU信息、系统UUID）
- RSA签名验证
- License信息解析和验证
- 跨平台支持（Windows/Linux/macOS）

## 依赖

- **Qt 6.5 或更高版本** (Core, Network)
- **C++17 或更高版本**
- **OpenSSL** (用于RSA签名验证) - 需要开发库

### OpenSSL 安装

**Windows:**
- 下载并安装：https://slproweb.com/products/Win32OpenSSL.html
- 设置环境变量 `OPENSSL_ROOT_DIR` 指向安装目录
- 或在CMake配置时指定：`cmake -DOPENSSL_ROOT_DIR="C:/Program Files/OpenSSL-Win64" ..`

**Linux:**
```bash
# Ubuntu/Debian
sudo apt-get install libssl-dev

# RHEL/CentOS/Fedora
sudo yum install openssl-devel
```

**macOS:**
```bash
brew install openssl
export OPENSSL_ROOT_DIR=$(brew --prefix openssl)
```

详细说明请参考 [OPENSSL_SETUP.md](OPENSSL_SETUP.md)

## 构建

### Windows

```bash
mkdir build
cd build
cmake .. -DCMAKE_PREFIX_PATH=<Qt安装路径>
cmake --build . --config Release
```

生成的DLL文件位于 `build/Release/license-client.dll` (或 `build/Debug/license-client.dll`)

### Linux

```bash
mkdir build
cd build
cmake ..
make
```

生成的共享库位于 `build/liblicense-client.so`

## API 接口

### LicenseClient::verifyLicense()

使用公钥文件验证License。

```cpp
#include "licenseclient.h"

QDateTime expireDate = QDateTime::currentDateTime().addYears(1);
VerificationResult result = LicenseClient::verifyLicense(
    licenseStr,           // License字符串
    "public_key.pem",     // 公钥文件路径
    "MyCustomer",         // 客户名称
    "MyProduct",          // 产品名称
    "1.0.0",             // 产品版本
    1,                   // 产品模块
    expireDate,          // 过期时间
    100,                 // 最大并发用户数
    10L                  // 最大数量
);

if (result.success()) {
    qDebug() << "License验证成功:" << result.message();
} else {
    qDebug() << "License验证失败:" << result.message();
}
```

### LicenseClient::verifyLicenseWithKey()

使用Base64编码的公钥字符串验证License。

```cpp
QString publicKeyBase64 = "MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...";
QDateTime expireDate = QDateTime::currentDateTime().addYears(1);

VerificationResult result = LicenseClient::verifyLicenseWithKey(
    licenseStr,
    publicKeyBase64,
    "MyCustomer",
    "MyProduct",
    "1.0.0",
    1,
    expireDate,
    100,
    10L
);
```

### LicenseClient::getHardwareHash()

获取当前机器的硬件指纹。

```cpp
QString hardwareHash = LicenseClient::getHardwareHash();
qDebug() << "硬件指纹:" << hardwareHash;
```

### LicenseClient::createSampleLicenseInfo()

创建示例License信息对象。

```cpp
LicenseInfo licenseInfo = LicenseClient::createSampleLicenseInfo(
    "MyCustomer",   // 客户名称
    "MyProduct",    // 产品名称
    "1.0.0",       // 产品版本
    1,             // 产品模块
    100,           // 最大并发用户数
    10L            // 最大数量
);

qDebug() << "客户名称:" << licenseInfo.customerName();
qDebug() << "产品名称:" << licenseInfo.productName();
qDebug() << "硬件指纹:" << licenseInfo.hardwareHash();
qDebug() << "过期时间:" << licenseInfo.expireDate();
```

## License格式

License字符串格式：`<JSON数据>#<Base64签名>`

示例：
```
{"customerName":"MyCustomer","hardwareHash":"abc123...","productName":"MyProduct",...}#MIIBIjANBgkqhkiG9w0BAQEFAAOCAQ8AMIIBCgKCAQEA...
```

## 错误处理

所有方法都包含异常处理，失败时会返回包含错误信息的VerificationResult对象。

可能的错误原因：
- License格式错误
- 签名验证失败
- 硬件不匹配
- 产品信息不匹配
- License已过期

## 注意事项

1. 确保公钥文件路径正确且文件存在
2. 硬件指纹基于当前机器生成，更换硬件可能导致验证失败
3. 客户名称、产品名称、版本和模块必须与服务端生成License时使用的信息完全一致
4. License字符串必须是完整的，包含签名信息

## 集成到其他项目

### CMake项目

```cmake
add_subdirectory(path/to/license-client)
target_link_libraries(your-target PRIVATE license-client)
```

### qmake项目

```pro
INCLUDEPATH += path/to/license-client
LIBS += -Lpath/to/license-client/build -llicense-client
```

## 平台支持

- Windows (使用wmic获取硬件信息)
- Linux (从/sys/class/dmi/id读取硬件信息)
- macOS (使用system_profiler获取硬件信息)

## 许可证

请参考项目许可证文件。