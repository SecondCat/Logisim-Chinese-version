# Changelog

## v2.7.1.cn-v4.2 - 2026-12-26

- 使用 jpackage 和 jlink 生成便携版及当前用户安装版。
- 内置 Microsoft Build of OpenJDK 21.0.13.1 精简运行时，不依赖本机 Java。
- 使用 GPL v2 的 Logisim 2.7.1 中文 JAR 作为应用输入。
- 使用 Carl Burch 原装图标，生成 16、20、24、32、40、48、64、128、256 像素 ICO。
- 16–128 像素图标使用 DIB/BMP 帧，256 像素图标使用 PNG 帧，修复资源管理器显示默认图标的问题。
- 通过 WiX `bundle.wxf` 覆盖为快捷方式写入明确图标，修复桌面和开始菜单图标。
- `main` 工作树清理为 v4.2 方案；v3 Python 启动器源码继续保存在 `v3` 标签和原 Release。

## v2.7.1.cn-v3

- 旧版 Python 启动器方案。
- 源码与成品保存在 [v3 标签](https://github.com/SecondCat/Logisim-Chinese-version/tree/v3) 和 [v3 Release](https://github.com/SecondCat/Logisim-Chinese-version/releases/tag/v3)。
