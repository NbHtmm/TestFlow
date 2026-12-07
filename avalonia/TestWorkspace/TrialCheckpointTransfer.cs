namespace ShareFileWatch;

/// <summary>旧DBから試験で参照するチェックポイントだけをコピーする。</summary>
internal static class TrialCheckpointTransfer
{
    internal static int Import(string source, string directory)
    {
        source = Path.GetFullPath(source);
        string target = new WindowsAppPaths(directory).Cache;
        if (File.Exists(target) || Directory.Exists(target))
            throw new IOException("試験側のDBが存在するため上書きしません。新しいフォルダーで移行してください。");
        foreach (var suffix in new[] { "-journal", "-wal", "-shm" })
            if (File.Exists(source + suffix) || File.Exists(target + suffix))
                throw new IOException("DBが使用中、または復旧待ちです。旧版を正常終了してやり直してください。");

        string part = Path.Combine(directory, ".checkpoint-import-" + Guid.NewGuid().ToString("N"));
        Directory.CreateDirectory(part);
        var oldFile = Path.Combine(part, "source.sqlite3");
        var newFile = Path.Combine(part, "result.sqlite3");
        try
        {
            using (var input = new FileStream(source, FileMode.Open, FileAccess.Read, FileShare.Read))
            using (var output = new FileStream(oldFile, FileMode.CreateNew, FileAccess.Write, FileShare.None))
                input.CopyTo(output);
            int count = 0;
            // SQLite のスキーマ確認や旧版の補完はコピーにしか触れない。
            using (var oldDb = new InventoryDb(oldFile, create: false))
            using (var newDb = new InventoryDb(newFile, create: true))
            {
                foreach (var checkpoint in oldDb.ListCheckpoints())
                {
                    var (info, files) = oldDb.ReadCheckpoint(checkpoint.Id, default);
                    newDb.SaveCheckpoint(info, files, default);
                    count++;
                }
            }
            File.Move(newFile, target, overwrite: false);
            return count;
        }
        finally
        {
            foreach (var path in new[] { oldFile, newFile })
                foreach (var suffix in new[] { "", "-journal", "-wal", "-shm" })
                    File.Delete(path + suffix);
            Directory.Delete(part);
        }
    }
}
