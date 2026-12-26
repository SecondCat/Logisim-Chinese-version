# Third-Party Notices

## Logisim 2.7.1

- Author: Carl Burch
- Project: <https://www.cburch.com/logisim/>
- License: GNU General Public License v2
- Files: `Logisim.jar` and the resulting application bundles

The Chinese localization is maintained in this repository under GPL v2. See `LICENSE` for the full license text.

## Logisim icon artwork

- Author: Carl Burch
- Original file: `Logisim-icon.svg`
- Source: <https://commons.wikimedia.org/wiki/File:Logisim-icon.svg>
- License: Creative Commons Attribution-ShareAlike 3.0 Unported (CC BY-SA 3.0)
- License URL: <https://creativecommons.org/licenses/by-sa/3.0/>

The original SVG is distributed unmodified in `assets/Logisim-icon-original.svg`. Frames at 32, 40 and 256 pixels were rendered directly from that SVG without changing colors or shapes. Frames at 16, 20, 24, 48, 64 and 128 pixels come from the stock Logisim 2.7.1 JAR icon resources. `assets/Logisim.ico` contains the compiled Windows icon frames. Additional attribution and the original SVG SHA-256 are in `assets/ICON-SOURCE.txt`.

## Microsoft Build of OpenJDK 21

- Product: Microsoft Build of OpenJDK 21.0.13.1
- Project: <https://learn.microsoft.com/java/openjdk/>
- License: GNU General Public License v2 with the Classpath Exception

The packaged application embeds a jlink runtime created from this JDK. JDK license notices are included inside the application image under `runtime/legal/`. The JDK archive itself is not redistributed in this source repository; `build_logisim.ps1` downloads the pinned official archive and verifies its SHA-256.

## WiX Toolset 3.14.1

- Project: <https://github.com/wixtoolset/wix3>
- Use: build-time creation of Windows MSI/EXE installer

WiX Toolset is used only during the build to create the installer. The build script downloads the pinned NuGet package and verifies its SHA-256.
