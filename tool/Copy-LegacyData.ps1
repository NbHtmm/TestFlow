# PowerShell 7: copy to a new root without touching the original.
[CmdletBinding()]
param(
    [Parameter(Mandatory)][string]$LegacyDirectory,
    [Parameter(Mandatory)][string]$Destination
)
Set-StrictMode -Version Latest
$ErrorActionPreference='Stop'
$old=(Resolve-Path -LiteralPath $LegacyDirectory).Path
$new=$ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Destination)
if (Test-Path -LiteralPath $new) { throw '移行先は未作成のフォルダーを指定してください。' }
if ($new.StartsWith([IO.Path]::TrimEndingDirectorySeparator($old)+[IO.Path]::DirectorySeparatorChar,[StringComparison]::OrdinalIgnoreCase)) {
    throw '移行先は旧版フォルダーの外にしてください。'
}
foreach ($db in @('cache.sqlite3','trial-workspace.sqlite3')) {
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

$watch=Join-Path $new 'Kawattayo.Watch'
$map=Join-Path $new 'Kawattayo.Communication'
$trial=Join-Path $new 'Kawattayo.TestWorkspace'
foreach ($directory in @($watch,$map,$trial)) { [void][IO.Directory]::CreateDirectory($directory) }
function CopyFiles([string]$To,[string[]]$Names) {
    foreach ($name in $Names) { CopyEntry (Join-Path $old $name) (Join-Path $To $name) }
}
CopyFiles $watch @('cache.sqlite3','hooks.json','trial-restore')
CopyFiles $map @('communication-map.json','traffic-definitions','captures','plugins')
CopyFiles $trial @('trial-workspace.sqlite3','trial-evidence')
if ($null -ne $config) {
    $communicationKeys=@('TrafficNodeExecutable','NameTranslation','MessageDesignChecksOff')
    $displayKeys=@('Version','DarkMode','TextSizePoints')
    $trialKeys=$displayKeys+@('CollectorRecursive','CollectorExclusions','WinMergeExecutable')
    $watchConfig=[ordered]@{}; $mapConfig=[ordered]@{}; $trialConfig=[ordered]@{}
    foreach ($key in $config.Keys) {
        if ($key -notin $communicationKeys) { $watchConfig[$key]=$config[$key] }
        if ($key -in ($communicationKeys+$displayKeys)) { $mapConfig[$key]=$config[$key] }
        if ($key -in $trialKeys) { $trialConfig[$key]=$config[$key] }
    }
    $watchConfig | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath (Join-Path $watch 'settings.json') -Encoding utf8NoBOM
    $mapConfig | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath (Join-Path $map 'settings.json') -Encoding utf8NoBOM
    $trialConfig | ConvertTo-Json -Depth 100 | Set-Content -LiteralPath (Join-Path $trial 'settings.json') -Encoding utf8NoBOM
}
Write-Output '旧版は変更していません。各アプリの配布ファイルを対応するフォルダーへ配置してください。'
Write-Output '過去のチェックポイントも試験で使う場合は、試験アプリの初回起動より前に --import-checkpoints で旧キャッシュのコピーを読み込んでください。'
