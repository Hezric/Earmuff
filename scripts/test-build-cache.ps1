#requires -Version 7.0
$ErrorActionPreference = 'Stop'
$temp = if ($IsWindows) { [Environment]::GetEnvironmentVariable('TEMP', 'Machine') } else { $env:TMPDIR }
if (!$temp) { $temp = if ($IsWindows) { [Environment]::GetEnvironmentVariable('TEMP', 'User') } else { '/tmp' } }
$fixture = Join-Path $temp "build-cache-test-$([Guid]::NewGuid().ToString('N'))"
$repo = Join-Path $fixture 'project'
$cache = $null
function Invoke-Wrapper {
    $global:LASTEXITCODE = 0
    try {
        $output = & $wrapper @args 2>&1 3>&1 6>&1
        $code = if ($null -eq $LASTEXITCODE) { 0 } else { $LASTEXITCODE }
        return [pscustomobject]@{ Code = $code; Output = @($output) }
    } catch {
        return [pscustomobject]@{ Code = 1; Output = @($_.Exception.Message) }
    }
}
$noopTool = if ($IsWindows) { @('cmd.exe', '/d', '/c', 'exit 0') } else { @('/bin/sh', '-c', 'exit 0') }
$exit23Tool = if ($IsWindows) { @('cmd.exe', '/d', '/c', 'exit 23') } else { @('/bin/sh', '-c', 'exit 23') }
function Remove-OwnedTree([string]$Path, [string]$Parent) {
    if (!$Path -or ![IO.Path]::IsPathFullyQualified($Path) -or [IO.Path]::GetDirectoryName([IO.Path]::GetFullPath($Path)) -ne [IO.Path]::GetFullPath($Parent).TrimEnd([IO.Path]::DirectorySeparatorChar)) { throw 'Invalid test cleanup path.' }
    if (!(Test-Path -LiteralPath $Path)) { return }
    $directories = [Collections.Generic.List[IO.DirectoryInfo]]::new()
    $pending = [Collections.Generic.Stack[IO.DirectoryInfo]]::new()
    $pending.Push([IO.DirectoryInfo]::new($Path))
    while ($pending.Count) {
        $directory = $pending.Pop()
        if ($directory.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Test cleanup encountered a reparse point.' }
        $directories.Add($directory)
        foreach ($entry in $directory.EnumerateFileSystemInfos()) {
            if ($entry.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw 'Test cleanup encountered a reparse point.' }
            if ($entry -is [IO.DirectoryInfo]) { $pending.Push($entry) } else { $entry.IsReadOnly = $false; $entry.Delete() }
        }
    }
    $directories.Reverse()
    foreach ($directory in $directories) { $directory.Delete() }
}
try {
    [IO.Directory]::CreateDirectory("$repo/scripts") | Out-Null
    $wrapper = "$repo/scripts/with-build-cache.ps1"
    Copy-Item -LiteralPath "$PSScriptRoot/with-build-cache.ps1" -Destination $wrapper
    if ($IsWindows) {
        $source = [IO.File]::ReadAllText($wrapper)
        $source = $source.Replace("[Environment]::GetEnvironmentVariable('TEMP', 'Machine')", "'$fixture/missing'")
        $source = $source.Replace("[Environment]::GetEnvironmentVariable('TEMP', 'User')", "'$($temp.Replace("'", "''"))'")
        [IO.File]::WriteAllText($wrapper, $source)
    }
    $probeArgs = if ($IsWindows) {
        @('cmd.exe', '/d', '/c', 'echo ok>"%CARGO_BUILD_BUILD_DIR%\probe" && echo %CARGO_BUILD_BUILD_DIR%')
    } else {
        @('/bin/sh', '-c', 'printf ok > "$CARGO_BUILD_BUILD_DIR/probe" && printf "%s\n" "$CARGO_BUILD_BUILD_DIR"')
    }
    $res = Invoke-Wrapper @probeArgs
    if ($res.Code) { throw "First command failed: $($res.Output)" }
    $cache = ("$($res.Output[-1])").Trim()
    if ([IO.Path]::GetDirectoryName($cache) -ne [IO.Path]::GetFullPath($temp).TrimEnd([IO.Path]::DirectorySeparatorChar) -or !(Test-Path -LiteralPath "$cache/probe")) { throw 'Output did not use system temp.' }
    [IO.Directory]::CreateDirectory("$cache/nested/deep") | Out-Null
    [IO.File]::WriteAllText("$cache/nested/deep/readonly", 'test')
    [IO.File]::SetAttributes("$cache/nested/deep/readonly", [IO.FileAttributes]::ReadOnly)
    $marker = Join-Path $cache '.project-root'
    [IO.File]::SetCreationTimeUtc($marker, [DateTime]::UtcNow.AddDays(-30))
    $created = [IO.File]::GetCreationTimeUtc($marker)
    [IO.Directory]::SetLastWriteTimeUtc($cache, [DateTime]::UtcNow.AddDays(-8))
    $res = Invoke-Wrapper @noopTool
    if ($res.Code -or (Test-Path -LiteralPath "$cache/probe")) { throw 'Expired cache was not pruned.' }
    if ((Test-Path -LiteralPath "$cache/nested") -or [IO.File]::GetCreationTimeUtc($marker) -ne $created) { throw 'Prune must preserve the ownership marker and remove read-only files.' }
    $source = [IO.File]::ReadAllText($wrapper)
    $needle = '            $expected = [Collections.Generic.HashSet[string]]::new($comparison)'
    if (!$source.Contains($needle)) { throw 'Prune preflight was not found.' }
    $injection = '            [IO.File]::WriteAllText((Join-Path $cache ''unexpected''), ''new'')' + "`n" + $needle
    [IO.File]::WriteAllText($wrapper, $source.Replace($needle, $injection))
    [IO.File]::WriteAllText("$cache/victim", 'keep')
    [IO.Directory]::SetLastWriteTimeUtc($cache, [DateTime]::UtcNow.AddDays(-8))
    $res = Invoke-Wrapper @noopTool
    if (!$res.Code -or !(Test-Path -LiteralPath "$cache/victim") -or !(Test-Path -LiteralPath $marker)) { throw 'Unexpected cache entry was not rejected before pruning.' }
    [IO.FileInfo]::new((Join-Path $cache 'unexpected')).Delete()
    [IO.FileInfo]::new((Join-Path $cache 'victim')).Delete()
    [IO.File]::WriteAllText($wrapper, $source)
    # Use a tiny threshold in this disposable copy to exercise the same size branch.
    [IO.File]::WriteAllText($wrapper, [IO.File]::ReadAllText($wrapper).Replace('8GB', '128'))
    [IO.File]::WriteAllBytes("$cache/large", [byte[]]::new(256))
    $res = Invoke-Wrapper @noopTool
    if ($res.Code -or (Test-Path -LiteralPath "$cache/large")) { throw 'Oversized cache was not pruned.' }
    [IO.File]::WriteAllText("$cache/held", 'keep')
    [IO.Directory]::SetLastWriteTimeUtc($cache, [DateTime]::UtcNow.AddDays(-8))
    $held = [IO.File]::Open("$cache/held", 'Open', 'Read', 'None')
    try {
        $res = Invoke-Wrapper @noopTool
        if (!$res.Code -or !(Test-Path -LiteralPath "$cache/held")) { throw 'Held cache was not preserved.' }
    } finally { $held.Dispose() }
    [IO.Directory]::SetLastWriteTimeUtc($cache, [DateTime]::UtcNow)
    $res = Invoke-Wrapper @exit23Tool
    if ($res.Code -ne 23) { throw 'Tool exit status was lost.' }
    if ($IsWindows) {
        [IO.File]::WriteAllText("$fixture/arguments.cmd", "@echo off`r`nif `"%~1|%~2`"==`"--|--locked`" (exit /b 0) else (exit /b 17)`r`n")
        $res = Invoke-Wrapper "$fixture/arguments.cmd" '--' '--locked'
    } else {
        [IO.File]::WriteAllText("$fixture/arguments.sh", '#!/bin/sh' + "`n" + '[ "$1|$2" = "--|--locked" ] || exit 17' + "`n")
        $res = Invoke-Wrapper '/bin/sh' "$fixture/arguments.sh" '--' '--locked'
    }
    if ($res.Code) { throw 'Tool argument separator was not preserved.' }
    $busy = [IO.File]::Open("$cache.lock", 'Open', 'ReadWrite', 'None')
    try {
        $res = Invoke-Wrapper @noopTool
        if (!$res.Code) { throw 'A busy project cache was not rejected.' }
    } finally { $busy.Dispose() }
    $owner = [IO.File]::ReadAllText("$cache/.project-root")
    [IO.File]::WriteAllText("$cache/.project-root", 'another checkout')
    $res = Invoke-Wrapper @noopTool
    if (!$res.Code -or !(Test-Path -LiteralPath "$cache/held")) { throw 'Foreign cache was not preserved.' }
    [IO.File]::WriteAllText("$cache/.project-root", $owner)
    if ($IsWindows) {
        [IO.Directory]::CreateDirectory("$fixture/linked") | Out-Null
        $null = New-Item -ItemType Junction -Path "$cache/link" -Target "$fixture/linked"
        try {
            $res = Invoke-Wrapper @noopTool
            if (!$res.Code -or !(Test-Path -LiteralPath "$fixture/linked")) { throw 'Linked cache was not rejected.' }
        } finally {
            if (!$cache -or ![IO.Path]::IsPathFullyQualified($cache)) { throw 'Invalid test cache path.' }
            $link = Join-Path $cache 'link'
            [IO.DirectoryInfo]::new($link).Delete()
        }
    }
    [IO.File]::WriteAllText("$repo/Cargo.toml", "[package]`nname = `"cache-probe`"`nversion = `"0.1.0`"`nedition = `"2021`"`n[profile.dev]`ndebug = false`nincremental = false`n")
    [IO.Directory]::CreateDirectory("$repo/src") | Out-Null
    [IO.File]::WriteAllText("$repo/src/lib.rs", 'pub fn probe() {}')
    $res = Invoke-Wrapper cargo build --lib --offline --target-dir "$repo/target"
    if ($res.Code) { throw 'Cargo build failed.' }
    $artifact = "$repo/target/debug/libcache_probe.rlib"
    # Cargo's internal directory layout varies across toolchains. Check the probe's dependency file.
    $depInfo = Get-ChildItem -LiteralPath $cache -Recurse -File -Filter 'cache_probe*.d'
    if (!(Test-Path -LiteralPath $artifact) -or !$depInfo) { throw 'Cargo did not separate final and intermediate artifacts.' }
    Write-Output 'Build cache checks passed: temp fallback, age, size, held files, busy lock, ownership, reparse, exit status, Cargo output separation.'
} finally {
    if ($cache -and [IO.Path]::GetDirectoryName($cache) -eq [IO.Path]::GetFullPath($temp).TrimEnd([IO.Path]::DirectorySeparatorChar) -and (Split-Path $cache -Leaf) -match '^project-cargo-[a-f0-9]{16}$') {
        Remove-OwnedTree $cache $temp
        $lockPath = "$cache.lock"
        if (Test-Path -LiteralPath $lockPath) { [IO.FileInfo]::new($lockPath).Delete() }
    }
    Remove-OwnedTree $fixture $temp
}
