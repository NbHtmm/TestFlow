[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$LegacyDirectory,
    [Parameter(Mandatory)][string]$Destination
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$old=(Resolve-Path -LiteralPath $LegacyDirectory).Path
$new=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
if ($old -eq $new -or (Test-Path -LiteralPath $new)) { throw '移行先は未作成のフォルダーを指定してください。' }
if ($new.StartsWith([IO.Path]::TrimEndingDirectorySeparator($old)+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) {
    throw '移行先は旧版フォルダーの外にしてください。'
}
foreach ($db in @('trial-workspace.sqlite3')) {
    foreach ($suffix in @('-wal','-shm','-journal')) {
        if (Test-Path -LiteralPath (Join-Path $old ($db+$suffix))) {
            throw 'DBが使用中または復旧待ちです。旧版を正常終了してからやり直してください。'
        }
    }
}
function CopyEntry([string]$Source,[string]$Target) {
    if (!(Test-Path -LiteralPath $Source)) { return }
    $item=Get-Item -LiteralPath $Source -Force
    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) {
        throw "リンクは自動コピーしません: $Source"
    }
    if ($item.PSIsContainer) {
        [void][IO.Directory]::CreateDirectory($Target)
        foreach ($child in Get-ChildItem -LiteralPath $Source -Force) {
            CopyEntry $child.FullName (Join-Path $Target $child.Name)
        }
    } else {
        [IO.File]::Copy($Source,$Target,$false)
    }
}
# Parse before creating outputs. Never silently replace broken JSON with defaults.
$configPath=Join-Path $old 'settings.json'
$backupPath=Join-Path $old 'settings.json.bak'
if (!(Test-Path -LiteralPath $configPath) -and (Test-Path -LiteralPath $backupPath)) {
    throw '旧版を起動して設定を復元し、終了してから移行してください。'
}
if (Test-Path -LiteralPath $configPath) {
    $config=Get-Content -LiteralPath $configPath -Raw -Encoding utf8 | ConvertFrom-Json -AsHashtable
    if ($config -isnot [System.Collections.IDictionary] -or $config['Version'] -ne 1) {
        throw '旧設定の形式が不明です。元データは変更していません。'
    }
} else { $config=$null }

[void][IO.Directory]::CreateDirectory($new)
foreach ($name in @('trial-workspace.sqlite3','trial-evidence')) { CopyEntry (Join-Path $old $name) (Join-Path $new $name) }
if ($null -ne $config) {
    $communicationKeys=@('TrafficNodeExecutable','NameTranslation','MessageDesignChecksOff')
    $displayKeys=@('Version','DarkMode','TextSizePoints')
    $selected=[ordered]@{}
    foreach ($key in $config.Keys) {
        if ($key -in ($displayKeys+@('CollectorRecursive','CollectorExclusions','WinMergeExecutable'))) { $selected[$key]=$config[$key] }
    }
    $selected | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath (Join-Path $new 'settings.json') -Encoding utf8NoBOM
}
Write-Output $new
