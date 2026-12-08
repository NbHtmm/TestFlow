# 試験ワークスペース

試験仕様、実施結果、証跡を管理します。

[取扱説明書](docs/user/README.md) · [開発仕様](docs/developer/storage.md)

## ソースを取得する

```powershell
git clone --recurse-submodules https://github.com/NbHtmm/TestFlow.git
cd TestFlow
```

すでに通常の `git clone` で取得した場合は、アプリのフォルダーで `git submodule update --init --recursive` を実行してください。アプリと共通ライブラリの ToolCore の両方にアクセス権が必要です。

## ビルドと試験

Windows x64、.NET 10 SDK、PowerShell 7 が必要です。Native AOTの配布には、Visual Studio Build Tools の C++ ビルドツールと Windows SDK も必要です。

```powershell
dotnet test tests/Unit/Kawattayo.TestWorkspace.Tests.csproj -c Release -p:KawattayoLocalRestore=true
pwsh -File tool/build.ps1
```

配布一式は `publish/TestFlow/` に出力します。出力先には未作成のフォルダーを指定してください。他アプリのリポジトリは不要です。共通コードは `shared` の固定コミットを使用します。

### 出力先

- 各プロジェクトの `build/`：復元・コンパイル時の中間ファイル。リポジトリ直下の `build/` は試験や配布パッケージ組み立ての作業領域にも使用します。
- 各プロジェクトの `bin/`：通常ビルドの EXE・DLL。
- `publish/`：配布物。配布スクリプトはリポジトリ直下に出力します。`dotnet publish` を直接実行した場合は、対象プロジェクト直下の `publish/<構成>/<フレームワーク>/<RID>/` に出力します（RID 未指定時は RID の階層なし）。出力先は明示指定で変更できます。

生成物は Git に登録しません。
