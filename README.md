# 試験ワークスペース

試験仕様、実施結果、証跡を管理します。

[取扱説明書](docs/user/README.md) · [開発仕様](docs/developer/storage.md)

## ビルドと試験

Windows x64、.NET 10 SDK、PowerShell 7 が必要です。Native AOTの配布には、Visual Studio Build Tools の C++ ビルドツールと Windows SDK も必要です。

```powershell
git submodule update --init
dotnet test tests/Unit/Kawattayo.TestWorkspace.Tests.csproj -c Release -p:KawattayoLocalRestore=true
pwsh -File tool/build.ps1 -OutputDirectory build/publish
```

出力先には未作成のフォルダーを指定してください。他アプリのリポジトリは不要です。共通コードは `shared` の固定コミットを使用します。
