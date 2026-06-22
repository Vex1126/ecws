# OpenSSL 设置说明

本项目需要OpenSSL开发库来进行RSA签名验证。

## Windows 设置

### 方法1：下载预编译版本（推荐）

1. 访问 https://slproweb.com/products/Win32OpenSSL.html
2. 下载适合你系统的版本（推荐 Win64 OpenSSL v3.x.x）
3. 安装到默认位置（通常是 `C:/Program Files/OpenSSL-Win64`）
4. 设置环境变量 `OPENSSL_ROOT_DIR` 指向安装目录

### 方法2：使用CMake变量

在配置CMake时指定OpenSSL路径：

```bash
cmake -DOPENSSL_ROOT_DIR="C:/Program Files/OpenSSL-Win64" ..
```

### 方法3：使用vcpkg（如果已安装）

```bash
vcpkg install openssl:x64-windows
cmake -DCMAKE_TOOLCHAIN_FILE=<vcpkg路径>/scripts/buildsystems/vcpkg.cmake ..
```

## Linux 设置

### Ubuntu/Debian

```bash
sudo apt-get update
sudo apt-get install libssl-dev
```

### RHEL/CentOS/Fedora

```bash
sudo yum install openssl-devel
# 或 Fedora
sudo dnf install openssl-devel
```

### 手动指定路径

如果OpenSSL安装在非标准位置：

```bash
cmake -DOPENSSL_ROOT_DIR=/usr/local/openssl ..
```

## macOS 设置

### 使用Homebrew（推荐）

```bash
brew install openssl
export OPENSSL_ROOT_DIR=$(brew --prefix openssl)
cmake -DOPENSSL_ROOT_DIR=$OPENSSL_ROOT_DIR ..
```

### 手动指定路径

```bash
cmake -DOPENSSL_ROOT_DIR=/usr/local/opt/openssl ..
```

## 验证安装

配置CMake后，你应该看到类似以下输出：

```
-- Found OpenSSL: <path> (found version "3.x.x")
  Include: <path>/include
  Libraries: <path>/lib/libssl.a;<path>/lib/libcrypto.a
```

## 常见问题

### 问题：找不到OpenSSL

**解决方案：**
1. 确认已安装OpenSSL开发库（不仅仅是运行时库）
2. 设置 `OPENSSL_ROOT_DIR` 环境变量或CMake变量
3. 检查OpenSSL安装路径是否正确

### 问题：链接错误

**解决方案：**
1. 确认OpenSSL版本兼容（推荐3.x或1.1.x）
2. 检查库文件是否存在（libssl和libcrypto）
3. 在Windows上，确保使用相同编译器编译的OpenSSL版本

## 最小版本要求

- OpenSSL 1.1.0 或更高版本（推荐 3.x）
