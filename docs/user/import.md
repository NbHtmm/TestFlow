# データの取り込み

試験ワークスペースの設定と保存データを取り込みます。別の場所に保存した .kwtest や証跡は別途コピーし、アプリから開き直してください。旧キャッシュのチェックポイントを利用するには、初回起動前に `Kawattayo.TestWorkspace.exe --import-checkpoints <cache.sqlite3のコピー>` で取り込めます。

1. 元のアプリを通知領域からも終了し、データをバックアップします。
2. PowerShell 7 で `Copy-LegacyData.ps1` を実行し、元の EXE がある場所と、まだ存在しない保存先を指定します。元のファイルは変更しません。

   ```powershell
   .\Copy-LegacyData.ps1 -LegacyDirectory 'C:\SourceApp' -Destination 'C:\ImportedApp'
   ```

3. 出力先にこのアプリの配布ファイルを置いて起動します。データや設定を上書きしないでください。
