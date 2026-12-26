# Logisim 2.7.1 中文免 Java 版

这是面向 Windows 的 Logisim 2.7.1 中文整合版。程序内置 Java 运行环境，下载后即可使用，无需在电脑上另外安装 Java。

## 下载

当前版本：**v2.7.1.cn-v4.2**

- [Windows 安装版](https://github.com/SecondCat/Logisim-Chinese-version/releases/download/v4.2/Logisim2.7.1.cn-v4.2-Setup.exe)
- [免安装便携版 ZIP](https://github.com/SecondCat/Logisim-Chinese-version/releases/download/v4.2/Logisim2.7.1.cn-v4.2-portable.zip)
- [查看 v4.2 Release](https://github.com/SecondCat/Logisim-Chinese-version/releases/tag/v4.2)

## 功能特点

- 中文界面，电路元件支持中英文双语对照。
- 内置 Java 运行环境，不需要单独安装 Java。
- 同时提供安装版和免安装便携版。
- 使用 Logisim 原版图标。
- 支持 Windows 10 / Windows 11 x64。

## 使用方法

| 版本 | 使用方式 |
| --- | --- |
| 安装版 | 运行 `Logisim2.7.1.cn-v4.2-Setup.exe`，按提示完成安装。安装后会创建桌面和开始菜单快捷方式，可从 Windows“设置 > 应用”卸载。 |
| 便携版 | 解压 `Logisim2.7.1.cn-v4.2-portable.zip`，运行 `Logisim\Logisim.exe`。 |

## 系统要求

- Windows 10 或 Windows 11，64 位。
- 暂不支持 Windows 7 / Windows 8。
- 当前仅提供 Windows x64 版本。

## 从源码构建

构建环境需要 Windows 10/11 x64、PowerShell 和可访问网络的连接。首次构建会自动下载并校验所需工具。

```powershell
powershell -NoProfile -ExecutionPolicy Bypass -File .\build_logisim.ps1
```

构建完成后，成品位于 `dist/`：

- `Logisim2.7.1.cn-v4.2-Setup.exe`
- `Logisim2.7.1.cn-v4.2-portable.zip`
- `SHA256SUMS.txt`
- `BUILD-INFO.txt`

`tools/`、`build/` 和 `dist/` 都是可重新生成的目录，不提交到 Git 仓库。

## 说明

- 成品未进行代码签名，首次运行可能出现 Windows SmartScreen 提示。
- 内置 Java 运行时的许可文件随程序一同分发。

## 许可证

- Logisim 源码、汉化内容和构建脚本遵循 GPL v2，详见 `LICENSE`。
- Logisim 原版图标由 Carl Burch 创作，采用 CC BY-SA 3.0，详见 `assets/ICON-SOURCE.txt`。
- 更多第三方组件与图标来源见 `THIRD-PARTY-NOTICES.md`。
