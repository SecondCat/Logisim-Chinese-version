# Logisim 2.7.1 中文免 Java 版

这是基于经典 **Logisim 2.7.1** 的中文版 Windows 打包项目。程序已经内置精简 Java 运行时，用户无需另外安装 Java。

## 下载

当前推荐版本：**v2.7.1.cn-v4.2**

- [下载安装版 Setup](https://github.com/SecondCat/Logisim-Chinese-version/releases/download/v4.2/Logisim2.7.1.cn-v4.2-Setup.exe)
- [下载免安装便携版 ZIP](https://github.com/SecondCat/Logisim-Chinese-version/releases/download/v4.2/Logisim2.7.1.cn-v4.2-portable.zip)
- [查看 v4.2 Release](https://github.com/SecondCat/Logisim-Chinese-version/releases/tag/v4.2)

## 特性

- 基于经典 Logisim 2.7.1 汉化版本。
- 中文界面，电路元件支持中英文双语对照。
- 使用 `jpackage` 打包，内置精简 Java 21 运行时。
- 同时提供便携版和安装版，不依赖电脑上已有的 Java。
- 安装版按当前用户安装，并创建桌面和开始菜单快捷方式。
- 使用 Carl Burch 的原作者图标，不添加角标，不重绘。
- 支持 Windows 10 / Windows 11 x64。

## 两个版本怎么选

| 版本 | 使用方法 |
| --- | --- |
| 安装版 | 运行 `Logisim2.7.1.cn-v4.2-Setup.exe`，按提示安装；可从 Windows“设置 > 应用”卸载。 |
| 便携版 | 解压 `Logisim2.7.1.cn-v4.2-portable.zip`，运行 `Logisim\Logisim.exe`。 |

## v4.2 更新

- 改用 jpackage + jlink 构建便携版和安装版。
- 使用原始 Logisim 2.7.1 中文 JAR，不再保留 v3 Python 启动器。
- 图标采用 Carl Burch 原作品，并生成 16–256 像素多尺寸 ICO。
- 小尺寸图标使用 Windows 资源管理器兼容的 DIB/BMP 帧。
- 修复桌面和开始菜单快捷方式没有显式引用程序图标的问题。
- 安装版和便携版均不依赖本机 Java。

## 旧版 v3

v3 是旧版 Python 启动器方案，源码和成品继续保存在原标签与原 Release 中：

- [v3 发布页面](https://github.com/SecondCat/Logisim-Chinese-version/releases/tag/v3)
- [v3 源码 ZIP](https://github.com/SecondCat/Logisim-Chinese-version/archive/refs/tags/v3.zip)

v4.2 的 `main` 工作树只保留新的 jpackage 方案；`v3` 标签不会被删除或移动。

## 从源码构建

环境要求：Windows 10/11 x64、PowerShell、可访问网络。首次构建会从官方来源下载固定版本的 Microsoft OpenJDK 21.0.13.1 和 WiX Toolset 3.14.1，并校验 SHA-256。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build_logisim.ps1
```

构建完成后，成品位于 `dist/`：

- `Logisim2.7.1.cn-v4.2-Setup.exe`
- `Logisim2.7.1.cn-v4.2-portable.zip`
- `SHA256SUMS.txt`
- `BUILD-INFO.txt`

`tools/`、`build/`、`dist/` 都是可重新生成的目录，不提交到 Git 仓库。

## 项目结构

```text
.
├─ Logisim.jar                  汉化后的 Logisim 2.7.1 JAR
├─ build_logisim.ps1            便携版与安装版统一构建脚本
├─ assets/                      原装图标源文件、PNG 帧和最终 ICO
├─ README.md
├─ CHANGELOG.md
├─ THIRD-PARTY-NOTICES.md
└─ LICENSE                      GPL v2
```

## 已知说明

- 成品未进行代码签名，首次运行可能出现 Windows SmartScreen 提示。
- 不支持 Windows 7 / Windows 8，请使用 Windows 10 或更高版本。
- 当前只提供 Windows x64 构建。

## 许可证

- Logisim 源码、汉化内容与构建脚本遵循 GPL v2，详见 `LICENSE`。
- 原装 Logisim 图标由 Carl Burch 创作，采用 CC BY-SA 3.0，详见 `assets/ICON-SOURCE.txt`。
- 内置 Java 运行时的许可信息随程序 `runtime/legal/` 一同分发。

更多第三方组件与图标来源见 `THIRD-PARTY-NOTICES.md`。
