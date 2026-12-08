[CmdletBinding()]
param([string]$OutputDirectory)
Set-StrictMode -Version Latest
$ErrorActionPreference = 'Stop'

$repo = Split-Path -Parent $PSScriptRoot
if (!$OutputDirectory) { $OutputDirectory = Join-Path $repo 'publish/TestFlow' }
$publish = Join-Path $repo 'shared/tool/Publish-WindowsDesktop.ps1'
if (!(Test-Path -LiteralPath $publish -PathType Leaf)) {
    throw 'ToolCore がありません。git submodule update --init を実行してください。'
}
& $publish -Project (Join-Path $repo 'Kawattayo.TestWorkspace.csproj') -OutputDirectory $OutputDirectory
