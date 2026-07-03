# bentchtop-prefix

Install prebuilt BentchtopCore and BentchtopPlatform packages here from:

- http://192.168.3.11/si/base/components/qt-bentchtop/bentchtopcore.git
- http://192.168.3.11/si/base/components/qt-bentchtop/bentchtopplatform.git

Developer install helper:

```powershell
python scripts/install_bentchtop_prefix.py --clone --platform windows --build-type Release -j 8
```

Expected layout on Windows:

```text
bentchtop-prefix/
└── windows/
    ├── bin/
    ├── include/
    ├── lib/cmake/BentchtopCore/BentchtopCoreConfig.cmake
    ├── lib/cmake/BentchtopPlatform/BentchtopPlatformConfig.cmake
    ├── qml/Bentchtop/
    └── plugins/bentchtop/
```

`ec-host` consumes these packages through `find_package`; it does not build
BentchtopCore or BentchtopPlatform from source during the normal configure/build path.
