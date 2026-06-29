## third_party/CMakeLists.txt
## 第三方依赖统一管理（本地优先，缺失时再下载）

# ──────────────────────────────────────────────
# PDFium（bblanchon/pdfium-binaries 预编译包，解压至 third_party/pdfium-prebuilt）
# 选项 EC_HOST_USE_PDFIUM / PDFIUM_ROOT / EC_HOST_PDFIUM_LOCAL_DIR / REQUIRE 在根 CMakeLists.txt
# ──────────────────────────────────────────────
set(_ec_host_have_pdfium OFF)
if(INESA_APP_USE_PDFIUM)
    include("${CMAKE_CURRENT_LIST_DIR}/cmake/FetchPdfium.cmake")
    if(PDFIUM_FOUND)
        set(_ec_host_have_pdfium ON)
    endif()
endif()

set(INESA_APP_HAVE_PDFIUM ${_ec_host_have_pdfium} CACHE BOOL
    "PDFium linked for help PDF (auto-detected; OFF means set PDFIUM_ROOT or fix download)" FORCE)
set(INESA_APP_HAVE_PDFIUM ${_ec_host_have_pdfium} PARENT_SCOPE)
set(EC_HOST_HAVE_PDFIUM ${_ec_host_have_pdfium} CACHE BOOL
    "PDFium linked for help PDF in qt-base (auto-detected)" FORCE)
set(EC_HOST_HAVE_PDFIUM ${_ec_host_have_pdfium} PARENT_SCOPE)
