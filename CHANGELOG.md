# Changelog

## [0.1.0](https://github.com/modpapi/scripthook-vi-ps5/releases/tag/v0.1.0) (2026-12-11)

First release from this repository. The PS5 port moved here from
[modpapi/scripthook-vi](https://github.com/modpapi/scripthook-vi) (v0.2.0 was the last release that
shipped it there); it now builds against the engine in `vendor/scripthook-vi`.

### Features

* **release:** player zip `scripthook-vi-<v>-ps5.zip` (the layout `shvi install --layer ps5` reads),
  the loader payloads, and the PS5 SDK add-on `shvi-sdk-ps5-<v>` for mod authors, unpacked over
  `shvi-sdk-<engine>`
* **sdk:** `sdk/cmake/ShviModPs5.cmake`: `shvi_add_mod()` builds a self-contained PS5 mod image and
  `shvi_add_ps5_loader()` builds `ScriptHookVI.elf` and `shvi_loader.elf`, on top of the engine SDK
* **tests:** every PS5 unit test and the desktop dry run of the runtime run under ctest on Linux and Windows;
  the PS5 pad-mapping test moved here from the engine tests
