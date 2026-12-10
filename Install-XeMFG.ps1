#Requires -Version 5.1
[CmdletBinding()]
param(
    [Parameter(Mandatory)]
    [string]$LarpDirectory,

    [string]$Destination,
    [string]$ArchiveDirectory,
    [switch]$SkipCache,
    [switch]$DesktopShortcut
)

$ErrorActionPreference = 'Stop'

function Copy-Directory([string]$Source, [string]$Target) {
    & robocopy.exe $Source $Target /E /XJ /COPY:DAT /R:1 /W:1 /NFL /NDL /NJH /NJS /NP
    if ($LASTEXITCODE -ge 8) {
        throw "Robocopy exit code $LASTEXITCODE while copying $Source"
    }
}

function Set-IniValues([string]$Path, [string]$Section, [System.Collections.IDictionary]$Values) {
    $lines = [System.Collections.Generic.List[string]]::new()
    if (Test-Path -LiteralPath $Path -PathType Leaf) {
        $lines.AddRange([IO.File]::ReadAllLines($Path))
    }

    $start = 0
    $end = $lines.Count
    if ($Section) {
        $header = '^\s*\[' + [regex]::Escape($Section) + '\]\s*$'
        $start = -1
        for ($i = 0; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match $header) {
                $start = $i + 1
                break
            }
        }
        if ($start -lt 0) {
            if ($lines.Count) { $lines.Add('') }
            $lines.Add("[$Section]")
            $start = $lines.Count
        }
        $end = $lines.Count
        for ($i = $start; $i -lt $lines.Count; $i++) {
            if ($lines[$i] -match '^\s*\[') {
                $end = $i
                break
            }
        }
    }

    foreach ($key in $Values.Keys) {
        $entry = "$key = $($Values[$key])"
        $pattern = '^\s*' + [regex]::Escape($key) + '\s*='
        $found = $false
        for ($i = $start; $i -lt $end; $i++) {
            if ($lines[$i] -match $pattern) {
                $lines[$i] = $entry
                $found = $true
            }
        }
        if (-not $found) {
            $lines.Insert($end, $entry)
            $end++
        }
    }
    [IO.File]::WriteAllLines($Path, $lines, [Text.UTF8Encoding]::new($false))
}

$original = (Get-Item -LiteralPath $LarpDirectory).FullName.TrimEnd('\')
$build = Get-Content -LiteralPath (Join-Path $original 'BUILD.txt') -Raw
if ($build -notmatch 'iceboerg00/larp-amd, tag amd-4\.6\.1, commit 42f2cf5') {
    throw 'Select the iceboerg00/larp-amd amd-4.6.1 package (commit 42f2cf5).'
}
if (-not $Destination) { $Destination = "$original-XeMFG" }
$destinationPath = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination).TrimEnd('\')
if ((Test-Path -LiteralPath $destinationPath) -or
    $destinationPath.Equals($original, [StringComparison]::OrdinalIgnoreCase) -or
    $destinationPath.StartsWith("$original\", [StringComparison]::OrdinalIgnoreCase)) {
    throw 'Choose a new directory outside the original Larp installation.'
}
$parent = (Get-Item -LiteralPath (Split-Path -Parent $destinationPath)).FullName
$destinationPath = Join-Path $parent (Split-Path -Leaf $destinationPath)

$gamePath = (Get-Content -LiteralPath (Join-Path $original 'game-dir.txt') -TotalCount 1).Trim()
if (-not [IO.Path]::IsPathRooted($gamePath)) {
    $gamePath = Join-Path $original $gamePath
}
$gamePath = (Get-Item -LiteralPath $gamePath).FullName
if (-not (Test-Path -LiteralPath (Join-Path $gamePath 'game_scarlett_master.exe') -PathType Leaf)) {
    throw 'Set game-dir.txt with the original Larp configure.cmd before installing.'
}

$larpExe = Join-Path $original 'bin\larp.exe'
foreach ($file in $larpExe, (Join-Path $original 'bin\launch.ps1'), (Join-Path $original 'series-x.cmd')) {
    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) {
        throw "The original package is missing $file."
    }
}
if (Get-Process -Name larp -ErrorAction SilentlyContinue | Where-Object Path -EQ $larpExe) {
    throw 'Exit the original Larp process before copying its saves.'
}
foreach ($name in 'winmm.dll','dxgi.dll','version.dll','OptiScaler.ini','OptiScaler') {
    if (Test-Path -LiteralPath (Join-Path $original "bin\$name")) {
        throw "Use a stock source folder. It already has bin\$name."
    }
}

$shortcutPath = $null
if ($DesktopShortcut) {
    $desktop = [Environment]::GetFolderPath('DesktopDirectory')
    if (-not $desktop -or -not (Test-Path -LiteralPath $desktop -PathType Container)) {
        throw 'Windows did not resolve a desktop directory.'
    }
    $shortcutPath = Join-Path $desktop ((Split-Path -Leaf $destinationPath) + '.lnk')
    if (Test-Path -LiteralPath $shortcutPath) {
        throw "A shortcut already exists at $shortcutPath. Choose another destination name."
    }
}

$optiName = 'OptiScaler_v10.0.0-pre1_20261208_a50c3d8b.7z'
$mfgName = 'MFGUnlocker-v1.7.3.zip'
$archives = @(
    @{
        Name = $optiName
        Url = "https://github.com/optiscaler/OptiScaler-nightly/releases/download/nightly-20261208/$optiName"
        Sha256 = 'A2C95820C6995330FA6C26CD8C070D1D7AACD7D3F4D260089AB96808A8A9FA66'
    }
    @{
        Name = $mfgName
        Url = "https://github.com/dashdogy/MFG-Unlocker/releases/download/v1.7.3/$mfgName"
        Sha256 = '004A22747FD00AA0EA906B5D9A6F2F7EF35578631B7F3849DA73CBA811CD1222'
    }
)

$scratch = New-Item -ItemType Directory -Path (Join-Path $parent ('.larp-xemfg-' + [guid]::NewGuid()))
$staging = New-Item -ItemType Directory -Path (Join-Path $scratch.FullName 'deployment')
try {
    foreach ($archive in $archives) {
        $path = Join-Path $scratch.FullName $archive.Name
        if ($ArchiveDirectory) {
            $path = Join-Path $ArchiveDirectory $archive.Name
        } else {
            Invoke-WebRequest -Uri $archive.Url -OutFile $path -UseBasicParsing
        }
        if ((Get-FileHash -LiteralPath $path -Algorithm SHA256).Hash -ne $archive.Sha256) {
            throw "SHA-256 mismatch for $($archive.Name)"
        }
        $archive.Path = (Get-Item -LiteralPath $path).FullName
    }

    $opti = New-Item -ItemType Directory -Path (Join-Path $scratch.FullName 'optiscaler')
    & tar.exe -xf $archives[0].Path -C $opti.FullName
    if ($LASTEXITCODE) { throw 'Could not extract the OptiScaler archive.' }
    $mfg = New-Item -ItemType Directory -Path (Join-Path $scratch.FullName 'mfg')
    & tar.exe -xf $archives[1].Path -C $mfg.FullName
    if ($LASTEXITCODE) { throw 'Could not extract the MFG Unlocker archive.' }

    foreach ($folder in 'bin','data','cache') {
        $sourceFolder = Join-Path $original $folder
        if (($folder -ne 'cache' -or -not $SkipCache) -and
            (Test-Path -LiteralPath $sourceFolder -PathType Container)) {
            $item = Get-Item -LiteralPath $sourceFolder
            if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
                throw "Move the $folder directory into the source folder before copying, or use -SkipCache for cache."
            }
            Copy-Directory $sourceFolder (Join-Path $staging.FullName $folder)
        }
    }
    foreach ($name in 'BUILD.txt','README.txt','launcher.cmd','series-x.cmd','series-s.cmd','configure.cmd',
                      'launcher.ini','options.ini','bindings.ini') {
        $sourceFile = Join-Path $original $name
        if (Test-Path -LiteralPath $sourceFile -PathType Leaf) {
            Copy-Item -LiteralPath $sourceFile -Destination $staging.FullName
        }
    }
    $root = $staging.FullName
    $bin = Join-Path $root 'bin'
    [IO.File]::WriteAllText((Join-Path $root 'game-dir.txt'), $gamePath + [Environment]::NewLine, [Text.UTF8Encoding]::new($true))
    Copy-Item -LiteralPath (Join-Path $opti.FullName 'OptiScaler.dll') -Destination (Join-Path $bin 'winmm.dll')
    Copy-Item -LiteralPath (Join-Path $opti.FullName 'OptiScaler') -Destination $bin -Recurse
    Copy-Item -LiteralPath (Join-Path $opti.FullName 'Licenses') -Destination (Join-Path $bin 'OptiScaler\Licenses') -Recurse
    $pluginFolder = New-Item -ItemType Directory -Path (Join-Path $bin 'OptiScaler\plugins') -Force
    Copy-Item -LiteralPath (Join-Path $mfg.FullName 'MFGUnlocker.dll') -Destination (Join-Path $pluginFolder.FullName 'MFGUnlocker.asi')
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'OptiScaler.ini') -Destination $bin
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'Play-XeMFG-4K.cmd') -Destination $root
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'MFG-Unlocker-LICENSE.txt') -Destination $pluginFolder.FullName
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'LICENSE') -Destination (Join-Path $bin 'OptiScaler\COPYING-GPL-3.0.txt')
    Copy-Item -LiteralPath (Join-Path $PSScriptRoot 'README.md') -Destination (Join-Path $root 'XeMFG-README.md')

    $pictureFolder = New-Item -ItemType Directory -Path (Join-Path $root 'data\7952987A') -Force
    Set-IniValues (Join-Path $pictureFolder.FullName 'settings.ini') 'picture' ([ordered]@{
        resolution = '3840x2160'
        upscaler = 'fsr'
        upscaler_mode = 'performance'
        borderless = 'on'
        frame_generation = 'off'
    })
    Set-IniValues (Join-Path $root 'options.ini') '' @{ xess_fg = 'off' }

    if (Test-Path -LiteralPath $destinationPath) {
        throw "The destination was created during setup: $destinationPath"
    }
    if ((Get-Item -LiteralPath $root).FullName -ne (Join-Path $scratch.FullName 'deployment') -or
        (Split-Path -Parent $destinationPath) -ne $parent) {
        throw 'Deployment paths changed during setup.'
    }
    [IO.Directory]::Move($root, $destinationPath)
} finally {
    $resolved = Resolve-Path -LiteralPath $scratch.FullName -ErrorAction SilentlyContinue
    if ($resolved -and $resolved.ProviderPath -eq $scratch.FullName -and
        (Split-Path -Parent $resolved.ProviderPath) -eq $parent -and
        (Split-Path -Leaf $resolved.ProviderPath) -like '.larp-xemfg-*') {
        Remove-Item -LiteralPath $resolved.ProviderPath -Force -Recurse
    }
}

$launcher = Join-Path $destinationPath 'Play-XeMFG-4K.cmd'
if ($shortcutPath) {
    $shell = New-Object -ComObject WScript.Shell
    $link = $shell.CreateShortcut($shortcutPath)
    $link.TargetPath = $launcher
    $link.WorkingDirectory = $destinationPath
    $link.Description = 'Larp AMD 4.6.1 + XeMFG, Xbox Series X, 4K output'
    $link.Save()
}
Write-Output $launcher
