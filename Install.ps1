<#
.SYNOPSIS
  Builds and installs the CWStudio FMX Components Library into RAD Studio.

.DESCRIPTION
  Works from any folder the repository is copied or cloned to; nothing is hardcoded.

  1. Finds RAD Studio in the registry and stops if the IDE (bds.exe) is running.
  2. Builds the runtime and design-time packages for Win32 and Win64 with msbuild.
  3. Backs up the affected registry keys to a timestamped .reg file.
  4. Registers the design-time packages (Known Packages and Known Packages x64).
  5. Adds the library paths (Search Path, Browsing Path) for Win32 and Win64
     and removes entries left by a previous install from another location.

  -Uninstall removes exactly the registry entries this script writes.
  BPL, DCP and DCU files are not deleted.

.PARAMETER Uninstall
  Remove the Known Packages entries and the library paths added by this script.
.PARAMETER SkipBuild
  Do not build; only change the registry (BPL and DCU files must already exist).
.PARAMETER Config
  Release (default) or Debug. Release DCUs go to Search Path, Debug DCUs to Debug DCU Path.
.PARAMETER BdsVersion
  RAD Studio registry version, for example 37.0. Default: 37.0 if installed, else the newest installed.
.PARAMETER BackupDir
  Folder for the registry backup (default: %LOCALAPPDATA%\CWStudio\FMX-Installer\Backup).
#>
[CmdletBinding()]
param(
    [switch]$Uninstall,
    [switch]$SkipBuild,
    [ValidateSet('Release', 'Debug')][string]$Config = 'Release',
    [string]$BdsVersion,
    [string]$BackupDir
)

$ErrorActionPreference = 'Stop'

$RepoRoot = $PSScriptRoot.TrimEnd('\')
$Platforms = @('Win32', 'Win64')
$DefaultVersion = '37.0'
$RuntimeProject = 'CWSFMXComponents'
$DesignProject  = 'dclCWSFMXComponents'
$MarkerKey = 'Software\CWStudio\FMXComponents'

function Write-Step($m) { Write-Host ''; Write-Host "== $m" -ForegroundColor Cyan }
function Fail($m)       { Write-Host "ERROR: $m" -ForegroundColor Red; exit 1 }

# ---------------------------------------------------------------- find RAD Studio
function Get-RegString([Microsoft.Win32.RegistryHive]$hive, [Microsoft.Win32.RegistryView]$view, [string]$sub, [string]$name) {
    $base = [Microsoft.Win32.RegistryKey]::OpenBaseKey($hive, $view)
    try {
        $k = $base.OpenSubKey($sub)
        if (-not $k) { return $null }
        try { return $k.GetValue($name, $null) } finally { $k.Close() }
    } finally { $base.Close() }
}

function Get-BdsRoot([string]$ver) {
    $sub = "Software\Embarcadero\BDS\$ver"
    $cands = @(
        (Get-RegString 'CurrentUser' 'Default' $sub 'RootDir'),
        (Get-RegString 'LocalMachine' 'Registry32' "SOFTWARE\Embarcadero\BDS\$ver" 'RootDir'),
        (Get-RegString 'LocalMachine' 'Registry64' "SOFTWARE\Embarcadero\BDS\$ver" 'RootDir')
    )
    foreach ($c in $cands) {
        if ($c) {
            $c = ([string]$c).TrimEnd('\')
            if (Test-Path -LiteralPath (Join-Path $c 'bin\rsvars.bat')) { return $c }
        }
    }
    return $null
}

function Get-InstalledVersions {
    $names = @()
    $hk = [Microsoft.Win32.RegistryKey]::OpenBaseKey('CurrentUser', 'Default')
    $k = $hk.OpenSubKey('Software\Embarcadero\BDS'); if ($k) { $names += $k.GetSubKeyNames(); $k.Close() }
    $hk.Close()
    foreach ($view in 'Registry32', 'Registry64') {
        $hm = [Microsoft.Win32.RegistryKey]::OpenBaseKey('LocalMachine', $view)
        $k = $hm.OpenSubKey('SOFTWARE\Embarcadero\BDS'); if ($k) { $names += $k.GetSubKeyNames(); $k.Close() }
        $hm.Close()
    }
    $names | Where-Object { $_ -match '^\d+\.\d+$' } | Select-Object -Unique | Sort-Object { [version]$_ } -Descending
}

if ($BdsVersion) {
    $BdsRoot = Get-BdsRoot $BdsVersion
    if (-not $BdsRoot) { Fail "RAD Studio $BdsVersion was not found in the registry (no RootDir with bin\rsvars.bat)." }
} else {
    $BdsVersion = $DefaultVersion
    $BdsRoot = Get-BdsRoot $BdsVersion
    if (-not $BdsRoot) {
        foreach ($v in @(Get-InstalledVersions)) {
            $r = Get-BdsRoot $v
            if ($r) { $BdsVersion = $v; $BdsRoot = $r; break }
        }
        if (-not $BdsRoot) { Fail 'No RAD Studio installation found in the registry. Install RAD Studio first.' }
        Write-Host "RAD Studio $DefaultVersion not found; using the newest installed version $BdsVersion." -ForegroundColor Yellow
    }
}
Write-Host "RAD Studio $BdsVersion : $BdsRoot"
$BdsKey = "Software\Embarcadero\BDS\$BdsVersion"

# ---------------------------------------------------------------- 1. IDE check
Write-Step 'Checking that the IDE is closed'
$ide = @(Get-Process -Name bds -ErrorAction SilentlyContinue)
if ($ide.Count -gt 0) {
    Fail ("RAD Studio (bds.exe, PID {0}) is running. Close it and run the installer again. " -f ($ide.Id -join ', ') +
          'Otherwise the BPL files are locked and the IDE would overwrite the registry settings on exit.')
}
Write-Host 'bds.exe is not running.'

# ---------------------------------------------------------------- RAD Studio environment (rsvars.bat)
function Import-RsVars {
    $rsvars = Join-Path $BdsRoot 'bin\rsvars.bat'
    $psi = New-Object Diagnostics.ProcessStartInfo
    $psi.FileName = $env:ComSpec
    $psi.Arguments = '/d /s /c ""' + $rsvars + '" >nul && set"'
    $psi.UseShellExecute = $false
    $psi.RedirectStandardOutput = $true
    $psi.CreateNoWindow = $true
    $psi.StandardOutputEncoding = [Text.Encoding]::GetEncoding([Globalization.CultureInfo]::CurrentCulture.TextInfo.OEMCodePage)
    $p = [Diagnostics.Process]::Start($psi)
    $out = $p.StandardOutput.ReadToEnd()
    $p.WaitForExit()
    foreach ($line in ($out -split "`r?`n")) {
        if ($line -match '^([^=\s][^=]*)=(.*)$') {
            if ([Environment]::GetEnvironmentVariable($Matches[1], 'Process') -ne $Matches[2]) {
                [Environment]::SetEnvironmentVariable($Matches[1], $Matches[2], 'Process')
            }
        }
    }
}
Import-RsVars

# ---------------------------------------------------------------- BPL folders (from the IDE settings)
$commonDir = $env:BDSCOMMONDIR
if (-not $commonDir) { $commonDir = Join-Path $env:PUBLIC "Documents\Embarcadero\Studio\$BdsVersion" }
$commonDir = $commonDir.TrimEnd('\')

function Get-BplDir([string]$pl) {
    $raw = $null
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$BdsKey\Library\$pl")
    if ($k) { $raw = $k.GetValue('Package DPL Output', $null); $k.Close() }
    if ($raw) {
        $expanded = [regex]::Replace([string]$raw, '\$\(([^)]+)\)', {
            param($m)
            $n = $m.Groups[1].Value
            if ($n -ieq 'Platform') { return $pl }
            $v = [Environment]::GetEnvironmentVariable($n, 'Process')
            if ($v) { return $v.TrimEnd('\') } else { return $m.Value }
        })
        if ($expanded -notmatch '\$\(') { return $expanded.TrimEnd('\') }
    }
    if ($pl -eq 'Win32') { return Join-Path $commonDir 'Bpl' }
    return Join-Path (Join-Path $commonDir 'Bpl') $pl
}

# ---------------------------------------------------------------- package metadata from the .dpk files
function Read-Dpk([string]$name) {
    $file = Join-Path $RepoRoot "Packages\$name.dpk"
    if (-not (Test-Path -LiteralPath $file)) { Fail "Missing $file" }
    $text = Get-Content -LiteralPath $file -Raw -Encoding UTF8
    $desc = $name
    if ($text -match "(?i)\{\`$DESCRIPTION\s+'([^']*)'\s*\}") { $desc = $Matches[1] }
    $suffix = $null     # $null = AUTO / none
    if ($text -match "(?i)\{\`$LIBSUFFIX\s+'([^']*)'\s*\}") { $suffix = $Matches[1] }
    elseif ($text -notmatch '(?i)\{\$LIBSUFFIX\s+AUTO\s*\}') { $suffix = '' }
    @{ Name = $name; Description = $desc; ExplicitSuffix = $suffix }
}
$designPkg = Read-Dpk $DesignProject

function Find-Bpl([hashtable]$pkg, [string]$dir, [datetime]$notOlderThan) {
    if (-not (Test-Path -LiteralPath $dir)) { return $null }
    if ($null -ne $pkg.ExplicitSuffix) {
        $f = Join-Path $dir ($pkg.Name + $pkg.ExplicitSuffix + '.bpl')
        if (Test-Path -LiteralPath $f) { return $f } else { return $null }
    }
    $f = Get-ChildItem -LiteralPath $dir -Filter ($pkg.Name + '*.bpl') -File |
         Where-Object { $_.Name -match ('^' + [regex]::Escape($pkg.Name) + '\d+\.bpl$') -and $_.LastWriteTime -ge $notOlderThan } |
         Sort-Object LastWriteTime -Descending | Select-Object -First 1
    if ($f) { return $f.FullName } else { return $null }
}

# ---------------------------------------------------------------- library paths
$catalogRoot = $null
$envKey = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$BdsKey\Environment Variables")
if ($envKey) { $catalogRoot = $envKey.GetValue('BDSCatalogRepository'); $envKey.Close() }
if (-not $catalogRoot) {
    $catalogRoot = Join-Path ([Environment]::GetFolderPath('MyDocuments')) "Embarcadero\Studio\$BdsVersion\CatalogRepository"
}
$catalogRoot = ([string]$catalogRoot).TrimEnd('\')

# Paths we own for a given repo root: the macro form (when under the catalog repository) comes first.
function Get-LibPaths([string]$root) {
    $root = $root.TrimEnd('\')
    $base = $root
    if ($root.StartsWith($catalogRoot + '\', [StringComparison]::OrdinalIgnoreCase)) {
        $base = '$(BDSCatalogRepository)' + $root.Substring($catalogRoot.Length)
    }
    @{
        'Search Path'    = $base + '\Lib\$(Platform)\Release'
        'Debug DCU Path' = $base + '\Lib\$(Platform)\Debug'
        'Browsing Path'  = $base + '\Source'
    }
}
function Get-Forms([string]$p) {   # macro and absolute form of one path
    @($p, $p.Replace('$(BDSCatalogRepository)', $catalogRoot)) | Select-Object -Unique
}
function Get-Norm([string]$s) { $s.Trim().TrimEnd('\').ToLowerInvariant() }

# Entries of a previous install from another location that clearly belong to this library.
$staleRegex = @{
    'Search Path'    = '(?i)\\CWStudio-FMX-Components-Library\\Lib\\(\$\(Platform\)|Win32|Win64)\\Release\\?$'
    'Debug DCU Path' = '(?i)\\CWStudio-FMX-Components-Library\\Lib\\(\$\(Platform\)|Win32|Win64)\\Debug\\?$'
    'Browsing Path'  = '(?i)\\CWStudio-FMX-Components-Library\\Source\\?$'
}

$current = Get-LibPaths $RepoRoot
$previousRoot = $null
$mk = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$MarkerKey\$BdsVersion")
if ($mk) { $previousRoot = $mk.GetValue('RepoRoot', $null); $mk.Close() }
$previous = $null
if ($previousRoot) { $previous = Get-LibPaths ([string]$previousRoot) }

# ---------------------------------------------------------------- 2. build
function Invoke-Build([string]$proj, [string]$platform) {
    $name = "$proj $platform $Config"
    $log  = Join-Path $env:TEMP ("cwsfmx-build-{0}-{1}-{2}.log" -f $proj, $platform, $Config)
    $sw = [Diagnostics.Stopwatch]::StartNew()
    Push-Location (Join-Path $RepoRoot 'Packages')
    $ErrorActionPreference = 'Continue'
    try {
        & msbuild.exe "$proj.dproj" /t:Build "/p:Config=$Config" "/p:Platform=$platform" /v:minimal /nologo 2>&1 |
            Out-File -FilePath $log -Encoding utf8
        $code = $LASTEXITCODE
    } finally { $ErrorActionPreference = 'Stop'; Pop-Location }
    $sw.Stop()
    $text = Get-Content -LiteralPath $log -Raw
    $lines = @($text -split '\r?\n')
    $warn = @($lines | Where-Object { $_ -match ': warning ' }).Count
    $err  = @($lines | Where-Object { $_ -match ': error ' }).Count
    $state = if ($code -eq 0) { 'OK' } else { 'FAILED' }
    $color = if ($code -eq 0) { 'Green' } else { 'Red' }
    Write-Host ("[{0}] {1}: {2} warning(s), {3} error(s), {4:N1}s  (log: {5})" -f $state, $name, $warn, $err, $sw.Elapsed.TotalSeconds, $log) -ForegroundColor $color
    if ($code -ne 0) {
        ($text -split "`r?`n" | Where-Object { $_ -match 'error' } | Select-Object -First 15) | ForEach-Object { Write-Host "  $_" -ForegroundColor Red }
        Fail "Build failed: $name"
    }
}

$buildStart = Get-Date
if (-not $Uninstall -and -not $SkipBuild) {
    Write-Step "Building ($Config)"
    if (-not (Get-Command msbuild.exe -ErrorAction SilentlyContinue)) { Fail 'msbuild.exe not found after rsvars.bat.' }
    foreach ($proj in $RuntimeProject, $DesignProject) {
        foreach ($pl in $Platforms) { Invoke-Build $proj $pl }
    }
}

# design-time BPL per platform (file name comes from the build output, not from a hardcoded suffix)
$designBpl = @{}
if (-not $Uninstall) {
    Write-Step 'Checking build output'
    $since = if ($SkipBuild) { [datetime]::MinValue } else { $buildStart.AddMinutes(-1) }
    foreach ($pl in $Platforms) {
        $dir = Get-BplDir $pl
        $f = Find-Bpl $designPkg $dir $since
        if (-not $f) { Fail "Design-time package $($designPkg.Name)*.bpl not found in $dir (build first, or run without -SkipBuild)." }
        $designBpl[$pl] = $f
        $dcuDir = Join-Path $RepoRoot "Lib\$pl\$Config"
        if (-not (Get-ChildItem -LiteralPath $dcuDir -Filter 'CWSFMX.WinUI.*.dcu' -ErrorAction SilentlyContinue | Select-Object -First 1)) {
            Fail "No DCU files in $dcuDir"
        }
        Write-Host "  $pl : $f"
    }
}

# ---------------------------------------------------------------- 3. registry backup
Write-Step 'Backing up registry'
if (-not $BackupDir) { $BackupDir = Join-Path $env:LOCALAPPDATA 'CWStudio\FMX-Installer\Backup' }
New-Item -ItemType Directory -Force -Path $BackupDir | Out-Null
$stamp  = Get-Date -Format 'yyyyMMdd-HHmmss'
$backup = Join-Path $BackupDir "BDS-$BdsVersion-registry-$stamp.reg"
$parts  = @()
foreach ($sub in 'Library', 'Known Packages', 'Known Packages x64') {
    $tmp = Join-Path $env:TEMP ("cwsfmx-reg-{0}-{1}.reg" -f $stamp, $parts.Count)
    & reg.exe export "HKCU\$BdsKey\$sub" $tmp /y | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "reg export failed for HKCU\$BdsKey\$sub (start the IDE once so that the key exists)." }
    $parts += $tmp
}
$merged = @(Get-Content -LiteralPath $parts[0] -Encoding Unicode)
foreach ($p in $parts[1..($parts.Count - 1)]) { $merged += @(Get-Content -LiteralPath $p -Encoding Unicode | Select-Object -Skip 1) }
Set-Content -LiteralPath $backup -Value $merged -Encoding Unicode
$parts | ForEach-Object { Remove-Item -LiteralPath $_ -Force -ErrorAction SilentlyContinue }
Write-Host "Backup: $backup"

# ---------------------------------------------------------------- registry helpers
function Open-Key([string]$sub) {
    $k = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey("$BdsKey\$sub", $true)
    if (-not $k) { Fail "Registry key HKCU\$BdsKey\$sub not found (start the IDE once)." }
    $k
}

# Edit one ';' separated path list: optionally append $add, remove entries equal to $removeForms
# (and entries matching $regex), never touching entries equal to $add.
function Edit-PathList([string]$pl, [string]$name, [string]$add, [string[]]$removeForms, [string]$regex) {
    $sub = "Library\$pl"
    $key = Open-Key $sub
    try {
        $v = $key.GetValue($name, $null, [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
        $cur = if ($null -eq $v) { '' } else { [string]$v }
        $items = @($cur -split ';' | Where-Object { $_ -ne '' })
        $addNorm = @(); if ($add) { $addNorm = @(Get-Forms $add | ForEach-Object { Get-Norm $_ }) }
        $remNorm = @(); foreach ($f in $removeForms) { if ($f) { $remNorm += @(Get-Forms $f | ForEach-Object { Get-Norm $_ }) } }
        $keep = @(); $changed = $false; $present = $false
        foreach ($i in $items) {
            $n = Get-Norm $i
            if ($addNorm -contains $n) { $present = $true; $keep += $i; continue }
            if (($remNorm -contains $n) -or ($regex -and $i -match $regex)) {
                Write-Host "  [-] $sub\$name : $i" -ForegroundColor Yellow
                $changed = $true
            } else { $keep += $i }
        }
        if ($add) {
            if ($present) { Write-Host "  [=] $sub\$name : already present" }
            else { $keep += $add; $changed = $true; Write-Host "  [+] $sub\$name : $add" -ForegroundColor Green }
        }
        if ($changed) { $key.SetValue($name, ($keep -join ';'), [Microsoft.Win32.RegistryValueKind]::String) }
    } finally { $key.Close() }
}

# ---------------------------------------------------------------- Uninstall
if ($Uninstall) {
    Write-Step 'Removing Known Packages entries'
    $pat = '(?i)\\' + [regex]::Escape($DesignProject) + '\d*\.bpl$'
    foreach ($sub in 'Known Packages', 'Known Packages x64') {
        $key = Open-Key $sub
        try {
            $found = $false
            foreach ($n in $key.GetValueNames()) {
                if ($n -match $pat) { $key.DeleteValue($n); $found = $true; Write-Host "  [-] $sub : $n" -ForegroundColor Yellow }
            }
            if (-not $found) { Write-Host "  [=] $sub : not registered" }
        } finally { $key.Close() }
    }
    Write-Step 'Removing library paths'
    foreach ($pl in $Platforms) {
        foreach ($name in $current.Keys) {
            $rem = @($current[$name]); if ($previous) { $rem += $previous[$name] }
            Edit-PathList $pl $name $null $rem $null
        }
    }
    [Microsoft.Win32.Registry]::CurrentUser.DeleteSubKeyTree("$MarkerKey\$BdsVersion", $false)
    Write-Host ''
    Write-Host 'Uninstalled. BPL, DCP and DCU files were left in place.' -ForegroundColor Green
    Write-Host "Registry backup: $backup"
    exit 0
}

# ---------------------------------------------------------------- 4. Known Packages
Write-Step 'Registering design-time packages'
$knownMap = @{ 'Win32' = 'Known Packages'; 'Win64' = 'Known Packages x64' }
foreach ($pl in $Platforms) {
    $sub = $knownMap[$pl]
    $bpl = $designBpl[$pl]
    $key = Open-Key $sub
    try {
        # drop entries of this package that point to another file (e.g. another BPL folder)
        $pat = '(?i)\\' + [regex]::Escape($DesignProject) + '\d*\.bpl$'
        foreach ($n in $key.GetValueNames()) {
            if (($n -match $pat) -and ($n -ine $bpl)) {
                $key.DeleteValue($n); Write-Host "  [-] $sub : $n" -ForegroundColor Yellow
            }
        }
        $existing = $key.GetValue($bpl, $null)
        if ($null -eq $existing) {
            $key.SetValue($bpl, $designPkg.Description, [Microsoft.Win32.RegistryValueKind]::String)
            Write-Host "  [+] $sub : $bpl = $($designPkg.Description)" -ForegroundColor Green
        } elseif ([string]$existing -cne $designPkg.Description) {
            $key.SetValue($bpl, $designPkg.Description, [Microsoft.Win32.RegistryValueKind]::String)
            Write-Host "  [~] $sub : $bpl description '$existing' -> '$($designPkg.Description)'" -ForegroundColor Green
        } else {
            Write-Host "  [=] $sub : already registered ($bpl)"
        }
    } finally { $key.Close() }
}

# ---------------------------------------------------------------- 5. library paths
Write-Step 'Updating library paths'
foreach ($pl in $Platforms) {
    foreach ($name in 'Search Path', 'Debug DCU Path', 'Browsing Path') {
        $add = $null
        if ($name -eq 'Browsing Path' -or ($name -eq 'Search Path' -and $Config -eq 'Release') -or ($name -eq 'Debug DCU Path' -and $Config -eq 'Debug')) {
            $add = $current[$name]
        }
        # stale entries: the previous location recorded by this script, or this library's folder name elsewhere
        $rem = @(); if ($previous -and ($previous[$name] -ine $current[$name])) { $rem += $previous[$name] }
        $rx = $staleRegex[$name]
        if (-not $add) { $rx = $null; $rem = @() }   # leave the list alone when this config does not own the value
        Edit-PathList $pl $name $add $rem $rx
    }
}

# remember where the paths point to, so that a later install from another folder can clean up
$mk = [Microsoft.Win32.Registry]::CurrentUser.CreateSubKey("$MarkerKey\$BdsVersion")
$mk.SetValue('RepoRoot', $RepoRoot, [Microsoft.Win32.RegistryValueKind]::String)
$mk.Close()

Write-Host ''
Write-Host 'Installed. Start RAD Studio (32-bit and 64-bit IDE) to use the components.' -ForegroundColor Green
Write-Host "Registry backup: $backup"
exit 0
