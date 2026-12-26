[CmdletBinding()]
param(
    [string]$JarPath,
    [switch]$SkipGuiTest
)

Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

Add-Type -AssemblyName System.Drawing
if (-not ('LogisimIconTools' -as [type])) {
    Add-Type -ReferencedAssemblies System.Drawing -TypeDefinition @'
using System;
using System.Drawing;
using System.Drawing.Imaging;
using System.IO;
using System.Runtime.InteropServices;

public static class LogisimIconTools
{
    public static byte[] PngToDib(byte[] pngBytes)
    {
        using (var input = new MemoryStream(pngBytes))
        using (var source = new Bitmap(input))
        using (var bitmap = source.Clone(
            new Rectangle(0, 0, source.Width, source.Height),
            PixelFormat.Format32bppArgb))
        {
            int width = bitmap.Width;
            int height = bitmap.Height;
            int rowBytes = width * 4;
            int maskStride = ((width + 31) / 32) * 4;
            byte[] pixels = new byte[rowBytes * height];

            BitmapData data = bitmap.LockBits(
                new Rectangle(0, 0, width, height),
                ImageLockMode.ReadOnly,
                PixelFormat.Format32bppArgb);
            try
            {
                for (int y = 0; y < height; y++)
                {
                    Marshal.Copy(
                        IntPtr.Add(data.Scan0, y * data.Stride),
                        pixels,
                        y * rowBytes,
                        rowBytes);
                }
            }
            finally
            {
                bitmap.UnlockBits(data);
            }

            using (var output = new MemoryStream())
            using (var writer = new BinaryWriter(output))
            {
                writer.Write((uint)40);
                writer.Write(width);
                writer.Write(height * 2);
                writer.Write((ushort)1);
                writer.Write((ushort)32);
                writer.Write((uint)0);
                writer.Write((uint)(pixels.Length + (maskStride * height)));
                writer.Write(0);
                writer.Write(0);
                writer.Write((uint)0);
                writer.Write((uint)0);

                for (int y = height - 1; y >= 0; y--)
                {
                    writer.Write(pixels, y * rowBytes, rowBytes);
                }

                byte[] mask = new byte[maskStride];
                for (int y = height - 1; y >= 0; y--)
                {
                    Array.Clear(mask, 0, mask.Length);
                    int rowBase = y * rowBytes;
                    for (int x = 0; x < width; x++)
                    {
                        if (pixels[rowBase + (x * 4) + 3] == 0)
                        {
                            mask[x >> 3] |= (byte)(0x80 >> (x & 7));
                        }
                    }
                    writer.Write(mask, 0, mask.Length);
                }

                return output.ToArray();
            }
        }
    }
}
'@
}

$AppName = 'Logisim'
$BaseVersion = '2.7.1'
$AppVersion = '4.0.2'
$ReleaseName = 'v2.7.1.cn-v4.2'
$MainClass = 'com.cburch.logisim.Main'
$Vendor = 'SecondCat'
$UpgradeUuid = '6f71f286-9c20-4c64-a1f7-30db2a6886d2'
$OutputBase = 'Logisim2.7.1.cn-v4.2'

$JdkVersion = '21.0.13.1+2'
$JdkFolder = 'jdk-21.0.13.1+2'
$JdkArchiveName = 'microsoft-jdk-21.0.13.1-1-windows-x64.zip'
$JdkArchiveSha256 = '206E1FFF36E6651CF3317901F185B66E755B4A4CBAC916260B3595444DEB5452'
$JdkUrl = 'https://aka.ms/download-jdk/microsoft-jdk-21.0.13.1-1-windows-x64.zip'

$WixArchiveName = 'wix.3.14.1.nupkg'
$WixArchiveSha256 = '15D50463C73DCE31FBEA5440AC33AF47E92D54D4188166D207E9E39577B8FE0F'
$WixUrl = 'https://api.nuget.org/v3-flatcontainer/wix/3.14.1/wix.3.14.1.nupkg'

$RuntimeModules = @(
    'java.base',
    'java.desktop',
    'java.logging',
    'java.prefs',
    'java.xml',
    'jdk.charsets',
    'jdk.localedata'
)

if ([string]::IsNullOrWhiteSpace($JarPath)) {
    $JarPath = Join-Path $PSScriptRoot 'Logisim.jar'
}

function Write-Step {
    param([string]$Message)
    Write-Host "`n==> $Message" -ForegroundColor Cyan
}

function Assert-FileHash {
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$ExpectedHash
    )

    $actual = (Get-FileHash -Algorithm SHA256 -LiteralPath $Path).Hash
    if ($actual -ne $ExpectedHash) {
        throw "SHA-256 mismatch for $Path. Expected $ExpectedHash, got $actual"
    }
}

function Get-PinnedArchive {
    param(
        [Parameter(Mandatory)] [string]$Path,
        [Parameter(Mandatory)] [string]$Url,
        [Parameter(Mandatory)] [string]$Sha256
    )

    if (Test-Path -LiteralPath $Path) {
        try {
            Assert-FileHash -Path $Path -ExpectedHash $Sha256
            return
        } catch {
            Write-Warning "Cached archive failed validation and will be downloaded again: $Path"
            Remove-Item -LiteralPath $Path -Force
        }
    }

    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    if (-not $curl) {
        throw 'curl.exe is required to download the pinned build tools.'
    }

    Write-Host "Downloading $Url"
    & $curl.Source --fail --location --retry 3 --output $Path $Url
    if ($LASTEXITCODE -ne 0) {
        throw "Download failed with exit code ${LASTEXITCODE}: $Url"
    }
    Assert-FileHash -Path $Path -ExpectedHash $Sha256
}

function Expand-ZipArchive {
    param(
        [Parameter(Mandatory)] [string]$Archive,
        [Parameter(Mandatory)] [string]$Destination
    )

    New-Item -ItemType Directory -Force -Path $Destination | Out-Null
    & tar.exe -xf $Archive -C $Destination
    if ($LASTEXITCODE -ne 0) {
        throw "Failed to extract $Archive"
    }
}

function New-AppIcon {
    param(
        [Parameter(Mandatory)] [string]$Jar,
        [Parameter(Mandatory)] [string]$AssetsDir,
        [Parameter(Mandatory)] [string]$Destination
    )

    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $jarSizes = @(16, 20, 24, 48, 64, 128)
    $assetSizes = @(32, 40, 256)
    $sizes = @(16, 20, 24, 32, 40, 48, 64, 128, 256)
    $zip = [System.IO.Compression.ZipFile]::OpenRead($Jar)
    $images = @()
    try {
        foreach ($size in $sizes) {
            if ($jarSizes -contains $size) {
                $entryName = "resources/logisim/img/logisim-icon-$size.png"
                $entry = $zip.GetEntry($entryName)
                if (-not $entry) {
                    throw "Icon resource is missing from JAR: $entryName"
                }
                $input = $entry.Open()
                $buffer = New-Object System.IO.MemoryStream
                try {
                    $input.CopyTo($buffer)
                    $bytes = $buffer.ToArray()
                } finally {
                    $input.Dispose()
                    $buffer.Dispose()
                }
            } elseif ($assetSizes -contains $size) {
                $assetPath = Join-Path $AssetsDir "Logisim-icon-$size.png"
                if (-not (Test-Path -LiteralPath $assetPath -PathType Leaf)) {
                    throw "Original icon asset is missing: $assetPath"
                }
                $bytes = [System.IO.File]::ReadAllBytes($assetPath)
                if ($bytes.Length -lt 24 -or $bytes[0] -ne 0x89 -or $bytes[1] -ne 0x50 -or $bytes[2] -ne 0x4E -or $bytes[3] -ne 0x47) {
                    throw "Icon asset is not a PNG file: $assetPath"
                }
                $width = ([int]$bytes[16] -shl 24) -bor ([int]$bytes[17] -shl 16) -bor ([int]$bytes[18] -shl 8) -bor [int]$bytes[19]
                $height = ([int]$bytes[20] -shl 24) -bor ([int]$bytes[21] -shl 16) -bor ([int]$bytes[22] -shl 8) -bor [int]$bytes[23]
                if ($width -ne $size -or $height -ne $size) {
                    throw "Unexpected icon size for ${assetPath}: ${width}x${height}, expected ${size}x${size}"
                }
            } else {
                throw "No icon source configured for size $size"
            }

            if ($size -lt 256) {
                $bytes = [LogisimIconTools]::PngToDib([byte[]]$bytes)
            }

                $images += [pscustomobject]@{
                    Size = $size
                    Bytes = [byte[]]$bytes
                }
        }
    } finally {
        $zip.Dispose()
    }

    New-Item -ItemType Directory -Force -Path (Split-Path -Parent $Destination) | Out-Null
    $stream = [System.IO.File]::Create($Destination)
    $writer = New-Object System.IO.BinaryWriter($stream)
    try {
        $writer.Write([uint16]0)
        $writer.Write([uint16]1)
        $writer.Write([uint16]$images.Count)

        $offset = 6 + (16 * $images.Count)
        foreach ($image in $images) {
            $encodedSize = if ($image.Size -eq 256) { [byte]0 } else { [byte]$image.Size }
            $writer.Write($encodedSize)
            $writer.Write($encodedSize)
            $writer.Write([byte]0)
            $writer.Write([byte]0)
            $writer.Write([uint16]1)
            $writer.Write([uint16]32)
            $writer.Write([uint32]$image.Bytes.Length)
            $writer.Write([uint32]$offset)
            $offset += $image.Bytes.Length
        }

        foreach ($image in $images) {
            $writer.Write($image.Bytes)
        }
    } finally {
        $writer.Dispose()
        $stream.Dispose()
    }
}

function New-RestrictedProcessInfo {
    param([Parameter(Mandatory)] [string]$FileName)

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $FileName
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $psi.EnvironmentVariables['PATH'] = "$env:SystemRoot\System32;$env:SystemRoot"
    $psi.EnvironmentVariables.Remove('JAVA_HOME')
    return $psi
}

function Invoke-ShortVersionCheck {
    param([Parameter(Mandatory)] [string]$Executable)

    $psi = New-RestrictedProcessInfo -FileName $Executable
    $psi.Arguments = '-version'
    $process = [System.Diagnostics.Process]::Start($psi)
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    if (-not $process.WaitForExit(15000)) {
        try { $process.Kill() } catch { }
        throw "Launcher did not exit after -version: $Executable"
    }
    $stdout = $stdoutTask.GetAwaiter().GetResult()
    $stderr = $stderrTask.GetAwaiter().GetResult()
    if ($process.ExitCode -ne 0) {
        throw "Launcher -version failed with exit code $($process.ExitCode): $stderr"
    }
    if (($stdout + $stderr) -notmatch '2\.7\.1') {
        throw "Launcher -version did not report 2.7.1. Output: $stdout $stderr"
    }
}

function Get-JavaVersionLine {
    param([Parameter(Mandatory)] [string]$JavaExecutable)

    $psi = New-Object System.Diagnostics.ProcessStartInfo
    $psi.FileName = $JavaExecutable
    $psi.Arguments = '-version'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.RedirectStandardError = $true
    $process = [System.Diagnostics.Process]::Start($psi)
    $stdoutTask = $process.StandardOutput.ReadToEndAsync()
    $stderrTask = $process.StandardError.ReadToEndAsync()
    if (-not $process.WaitForExit(15000)) {
        try { $process.Kill() } catch { }
        throw "java -version timed out: $JavaExecutable"
    }
    $text = $stdoutTask.GetAwaiter().GetResult() + "`n" + $stderrTask.GetAwaiter().GetResult()
    if ($process.ExitCode -ne 0) {
        throw "java -version failed with exit code $($process.ExitCode)"
    }
    return (($text -split '\r?\n' | Where-Object { -not [string]::IsNullOrWhiteSpace($_) } | Select-Object -First 1).Trim())
}

function Invoke-GuiSmokeTest {
    param([Parameter(Mandatory)] [string]$Executable)

    $psi = New-RestrictedProcessInfo -FileName $Executable
    $psi.RedirectStandardOutput = $false
    $psi.RedirectStandardError = $false
    $startedAt = (Get-Date).AddSeconds(-2)
    $processName = [System.IO.Path]::GetFileNameWithoutExtension($Executable)
    $process = [System.Diagnostics.Process]::Start($psi)
    $windowProcess = $null
    try {
        $deadline = (Get-Date).AddSeconds(20)
        do {
            Start-Sleep -Milliseconds 250
            $process.Refresh()
            $windowProcess = Get-Process -Name $processName -ErrorAction SilentlyContinue |
                Where-Object { $_.MainWindowHandle -ne 0 -and $_.StartTime -ge $startedAt } |
                Select-Object -First 1
            if ($windowProcess) {
                break
            }
        } while (-not $process.HasExited -and (Get-Date) -lt $deadline)

        if (-not $windowProcess) {
            if ($process.HasExited) {
                throw "GUI launcher exited early with code $($process.ExitCode)"
            }
            throw "GUI launcher did not create a main window: $Executable"
        }
        Write-Host "GUI window detected: '$($windowProcess.MainWindowTitle)'"
    } finally {
        if ($windowProcess -and -not $windowProcess.HasExited) {
            [void]$windowProcess.CloseMainWindow()
            if (-not $windowProcess.WaitForExit(5000)) {
                try { $windowProcess.Kill() } catch { }
            }
            $windowProcess.Dispose()
        }
        if (-not $process.HasExited) {
            [void]$process.CloseMainWindow()
            if (-not $process.WaitForExit(5000)) {
                try { $process.Kill() } catch { }
            }
        }
        $process.Dispose()
    }
}

if (-not (Test-Path -LiteralPath $JarPath -PathType Leaf)) {
    throw "Input JAR not found: $JarPath"
}

$JarPath = (Resolve-Path -LiteralPath $JarPath).Path
$ToolsRoot = Join-Path $PSScriptRoot 'tools'
$AssetsDir = Join-Path $PSScriptRoot 'assets'
$BuildRoot = Join-Path $PSScriptRoot 'build'
$DistRoot = Join-Path $PSScriptRoot 'dist'
New-Item -ItemType Directory -Force -Path $ToolsRoot, $BuildRoot, $DistRoot | Out-Null

Write-Step 'Validating pinned build tools'
$JdkArchive = Join-Path $ToolsRoot $JdkArchiveName
$WixArchive = Join-Path $ToolsRoot $WixArchiveName
Get-PinnedArchive -Path $JdkArchive -Url $JdkUrl -Sha256 $JdkArchiveSha256
Get-PinnedArchive -Path $WixArchive -Url $WixUrl -Sha256 $WixArchiveSha256

$JdkRoot = Join-Path $ToolsRoot 'jdk21'
$WixRoot = Join-Path $ToolsRoot 'wix'
if (-not (Test-Path -LiteralPath (Join-Path $JdkRoot "$JdkFolder\bin\jpackage.exe"))) {
    Expand-ZipArchive -Archive $JdkArchive -Destination $JdkRoot
}
if (-not (Test-Path -LiteralPath (Join-Path $WixRoot 'tools\candle.exe'))) {
    Expand-ZipArchive -Archive $WixArchive -Destination $WixRoot
}

$JdkHome = Join-Path $JdkRoot $JdkFolder
$Jpackage = Join-Path $JdkHome 'bin\jpackage.exe'
$Jlink = Join-Path $JdkHome 'bin\jlink.exe'
$Java = Join-Path $JdkHome 'bin\java.exe'
$WixTools = Join-Path $WixRoot 'tools'
foreach ($required in @($Jpackage, $Jlink, $Java, (Join-Path $WixTools 'candle.exe'), (Join-Path $WixTools 'light.exe'))) {
    if (-not (Test-Path -LiteralPath $required -PathType Leaf)) {
        throw "Required build tool is missing: $required"
    }
}

$env:JAVA_HOME = $JdkHome
$env:WIX = $WixRoot
$env:PATH = "$($JdkHome)\bin;$WixTools;$env:PATH"

$jdkVersion = Get-JavaVersionLine -JavaExecutable $Java
Write-Host $jdkVersion

Write-Step 'Preparing clean build directories'
$RuntimeDir = Join-Path $BuildRoot 'runtime'
$AppImageDest = Join-Path $BuildRoot 'app-image'
$InstallerDest = Join-Path $BuildRoot 'installer'
$StagingDir = Join-Path $BuildRoot 'staging'
foreach ($path in @($RuntimeDir, $AppImageDest, $InstallerDest, $StagingDir)) {
    if (Test-Path -LiteralPath $path) {
        Remove-Item -LiteralPath $path -Recurse -Force
    }
}
New-Item -ItemType Directory -Force -Path $StagingDir | Out-Null
Copy-Item -LiteralPath $JarPath -Destination (Join-Path $StagingDir 'Logisim.jar')

Add-Type -AssemblyName System.IO.Compression.FileSystem
$sourceJarZip = [System.IO.Compression.ZipFile]::OpenRead($JarPath)
try {
    $licenseEntry = $sourceJarZip.GetEntry('COPYING.TXT')
    if ($licenseEntry) {
        $input = $licenseEntry.Open()
        $output = [System.IO.File]::Create((Join-Path $StagingDir 'COPYING.TXT'))
        try { $input.CopyTo($output) } finally { $input.Dispose(); $output.Dispose() }
    }
} finally {
    $sourceJarZip.Dispose()
}

foreach ($iconAsset in @('Logisim-icon-original.svg', 'ICON-SOURCE.txt')) {
    $source = Join-Path $AssetsDir $iconAsset
    if (-not (Test-Path -LiteralPath $source -PathType Leaf)) {
        throw "Required icon provenance asset is missing: $source"
    }
    Copy-Item -LiteralPath $source -Destination (Join-Path $StagingDir $iconAsset)
}

$IconPath = Join-Path $BuildRoot 'Logisim.ico'
New-AppIcon -Jar $JarPath -AssetsDir $AssetsDir -Destination $IconPath

Write-Step 'Building shared Java runtime with jlink'
& $Jlink `
    --add-modules ($RuntimeModules -join ',') `
    --strip-debug `
    --no-man-pages `
    --no-header-files `
    --compress=zip-6 `
    --output $RuntimeDir
if ($LASTEXITCODE -ne 0) {
    throw "jlink failed with exit code $LASTEXITCODE"
}

$runtimeVersion = Get-JavaVersionLine -JavaExecutable (Join-Path $RuntimeDir 'bin\java.exe')
Write-Host "Bundled runtime: $runtimeVersion"

Write-Step 'Building A: portable app image'
& $Jpackage `
    --type app-image `
    --dest $AppImageDest `
    --name $AppName `
    --app-version $AppVersion `
    --vendor $Vendor `
    --description 'Logisim 2.7.1 Chinese edition, self-contained Windows build' `
    --input $StagingDir `
    --main-jar 'Logisim.jar' `
    --main-class $MainClass `
    --runtime-image $RuntimeDir `
    --icon $IconPath
if ($LASTEXITCODE -ne 0) {
    throw "jpackage app-image failed with exit code $LASTEXITCODE"
}

$AppImageDir = Join-Path $AppImageDest $AppName
$PortableExe = Join-Path $AppImageDir 'Logisim.exe'
if (-not (Test-Path -LiteralPath $PortableExe -PathType Leaf)) {
    throw "Portable launcher was not generated: $PortableExe"
}

Write-Step 'Validating bundled runtime and portable launcher'
$psi = New-RestrictedProcessInfo -FileName (Join-Path $RuntimeDir 'bin\java.exe')
$psi.Arguments = "-cp `"$AppImageDir\app\Logisim.jar`" $MainClass -version"
$runtimeProcess = [System.Diagnostics.Process]::Start($psi)
$runtimeOutTask = $runtimeProcess.StandardOutput.ReadToEndAsync()
$runtimeErrTask = $runtimeProcess.StandardError.ReadToEndAsync()
if (-not $runtimeProcess.WaitForExit(15000)) {
    try { $runtimeProcess.Kill() } catch { }
    throw 'Bundled runtime did not exit after -version.'
}
$runtimeOut = $runtimeOutTask.GetAwaiter().GetResult()
$runtimeErr = $runtimeErrTask.GetAwaiter().GetResult()
if ($runtimeProcess.ExitCode -ne 0 -or ($runtimeOut + $runtimeErr) -notmatch '2\.7\.1') {
    throw "Bundled runtime version check failed. stdout=$runtimeOut stderr=$runtimeErr"
}
Invoke-ShortVersionCheck -Executable $PortableExe
if (-not $SkipGuiTest) {
    Invoke-GuiSmokeTest -Executable $PortableExe
}

Write-Step 'Packaging A artifacts'
$PortableOut = Join-Path $DistRoot 'portable'
if (Test-Path -LiteralPath $PortableOut) {
    Remove-Item -LiteralPath $PortableOut -Recurse -Force
}
New-Item -ItemType Directory -Force -Path $PortableOut | Out-Null
Copy-Item -LiteralPath $AppImageDir -Destination (Join-Path $PortableOut $AppName) -Recurse

$PortableZip = Join-Path $DistRoot "$OutputBase-portable.zip"
if (Test-Path -LiteralPath $PortableZip) {
    Remove-Item -LiteralPath $PortableZip -Force
}
& tar.exe -a -cf $PortableZip -C $AppImageDest $AppName
if ($LASTEXITCODE -ne 0) {
    throw "Failed to create portable ZIP with exit code $LASTEXITCODE"
}

Write-Step 'Preparing shortcut icon-aware WiX template'
$ShortcutTemplateTemp = Join-Path $BuildRoot 'jpackage-shortcut-template'
$ShortcutTemplateOut = Join-Path $BuildRoot 'jpackage-shortcut-out'
$ShortcutResourceDir = Join-Path $BuildRoot 'jpackage-resources'
foreach ($path in @($ShortcutTemplateTemp, $ShortcutTemplateOut, $ShortcutResourceDir)) {
    if (Test-Path -LiteralPath $path) {
        Remove-Item -LiteralPath $path -Recurse -Force
    }
}
New-Item -ItemType Directory -Force -Path $ShortcutTemplateOut | Out-Null

& $Jpackage `
    --type msi `
    --dest $ShortcutTemplateOut `
    --temp $ShortcutTemplateTemp `
    --name $AppName `
    --app-version $AppVersion `
    --vendor $Vendor `
    --description 'Logisim 2.7.1 Chinese edition, self-contained Windows build' `
    --input $StagingDir `
    --main-jar 'Logisim.jar' `
    --main-class $MainClass `
    --runtime-image $RuntimeDir `
    --icon $IconPath `
    --win-upgrade-uuid $UpgradeUuid `
    --win-menu `
    --win-shortcut `
    --win-menu-group $AppName `
    --win-dir-chooser `
    --win-per-user-install
if ($LASTEXITCODE -ne 0) {
    throw "jpackage shortcut template failed with exit code $LASTEXITCODE"
}

$BundleFragment = Join-Path $ShortcutTemplateTemp 'config\bundle.wxf'
if (-not (Test-Path -LiteralPath $BundleFragment -PathType Leaf)) {
    throw "jpackage did not generate the expected WiX bundle fragment: $BundleFragment"
}
$fragmentText = [System.IO.File]::ReadAllText($BundleFragment, [System.Text.Encoding]::UTF8)
$shortcutPattern = '(<Shortcut\b[^>]*\bAdvertise="no")(\s+Target=")'
$shortcutCount = ([regex]::Matches($fragmentText, $shortcutPattern)).Count
if ($shortcutCount -lt 1) {
    throw 'No jpackage Shortcut elements were found in bundle.wxf.'
}
$fragmentText = [regex]::Replace($fragmentText, $shortcutPattern, '$1 Icon="JpARPPRODUCTICON"$2')
if (([regex]::Matches($fragmentText, '<Shortcut\b[^>]*\bIcon="JpARPPRODUCTICON"')).Count -ne $shortcutCount) {
    throw 'Failed to apply the shortcut icon override to bundle.wxf.'
}
New-Item -ItemType Directory -Force -Path $ShortcutResourceDir | Out-Null
[System.IO.File]::WriteAllText(
    (Join-Path $ShortcutResourceDir 'bundle.wxf'),
    $fragmentText,
    (New-Object System.Text.UTF8Encoding($false))
)
Write-Host "Patched $shortcutCount shortcut element(s) with Icon=JpARPPRODUCTICON"

Write-Step 'Building B: Windows installer EXE'
& $Jpackage `
    --type exe `
    --dest $InstallerDest `
    --name $AppName `
    --app-version $AppVersion `
    --vendor $Vendor `
    --description 'Logisim 2.7.1 Chinese edition, self-contained Windows build' `
    --input $StagingDir `
    --main-jar 'Logisim.jar' `
    --main-class $MainClass `
    --runtime-image $RuntimeDir `
    --icon $IconPath `
    --resource-dir $ShortcutResourceDir `
    --win-upgrade-uuid $UpgradeUuid `
    --win-menu `
    --win-shortcut `
    --win-menu-group $AppName `
    --win-dir-chooser `
    --win-per-user-install
if ($LASTEXITCODE -ne 0) {
    throw "jpackage installer failed with exit code $LASTEXITCODE"
}

$GeneratedInstaller = Join-Path $InstallerDest "$AppName-$AppVersion.exe"
if (-not (Test-Path -LiteralPath $GeneratedInstaller -PathType Leaf)) {
    throw "Installer was not generated: $GeneratedInstaller"
}
$InstallerOut = Join-Path $DistRoot "$OutputBase-Setup.exe"
Copy-Item -LiteralPath $GeneratedInstaller -Destination $InstallerOut -Force

Write-Step 'Writing checksums and build metadata'
$checksums = @()
foreach ($artifact in @($PortableZip, $InstallerOut)) {
    $hash = (Get-FileHash -Algorithm SHA256 -LiteralPath $artifact).Hash.ToLowerInvariant()
    $checksums += "$hash  $(Split-Path -Leaf $artifact)"
}
$checksumEncoding = New-Object System.Text.UTF8Encoding($false)
[System.IO.File]::WriteAllLines((Join-Path $DistRoot 'SHA256SUMS.txt'), $checksums, $checksumEncoding)

$buildInfo = @(
    "Application: $AppName $BaseVersion",
    "Release: $ReleaseName",
    "Windows package version: $AppVersion",
    "Vendor: $Vendor",
    "Icon: unmodified Carl Burch original artwork (stock JAR sizes plus original SVG renders)",
    "Input JAR SHA-256: $((Get-FileHash -Algorithm SHA256 -LiteralPath $JarPath).Hash.ToLowerInvariant())",
    "JDK: Microsoft Build of OpenJDK $JdkVersion",
    "WiX: 3.14.1",
    "jlink modules: $($RuntimeModules -join ',')",
    "Portable ZIP: $(Split-Path -Leaf $PortableZip)",
    "Installer EXE: $(Split-Path -Leaf $InstallerOut)",
    "Generated: $((Get-Date).ToString('yyyy-MM-dd HH:mm:ss zzz'))"
)
[System.IO.File]::WriteAllLines((Join-Path $DistRoot 'BUILD-INFO.txt'), $buildInfo, $checksumEncoding)

$readme = @'
Logisim 2.7.1 中文版 v4.2 - Windows x64
========================================

发布名称：v2.7.1.cn-v4.2
上游基础版本：Logisim 2.7.1
Windows 包版本：4.0.2

A. 便携版
  解压 Logisim2.7.1.cn-v4.2-portable.zip 后运行 Logisim\Logisim.exe。
  已捆绑精简 Java 运行时，不需要在电脑上安装 Java。

B. 安装版
  运行 Logisim2.7.1.cn-v4.2-Setup.exe。
  默认按当前用户安装，不需要管理员权限；会创建开始菜单和桌面快捷方式。
  安装后可从 Windows“设置 > 应用”卸载。

v4.2 使用 Windows 资源管理器兼容的 DIB 小图标帧，并刷新快捷方式图标缓存。

程序图标使用 Carl Burch 的原作者未修改作品；来源和许可见随程序附带的
ICON-SOURCE.txt 与 Logisim-icon-original.svg。

文件校验值见 SHA256SUMS.txt，构建信息见 BUILD-INFO.txt。
两个成品均为未签名版本。
'@
$readmeEncoding = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText((Join-Path $DistRoot 'README.txt'), $readme, $readmeEncoding)

Write-Step 'Build completed'
Get-ChildItem -LiteralPath $DistRoot -File | Sort-Object Name | Select-Object Name, Length | Format-Table -AutoSize
