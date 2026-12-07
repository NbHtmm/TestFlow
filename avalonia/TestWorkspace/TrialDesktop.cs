using Avalonia.Controls;
using Avalonia.Platform.Storage;

namespace ShareFileWatch;

/// <summary>試験の設定・エビデンス・チェックポイントを、更新監視とは別の配布先で扱う。</summary>
internal sealed class TrialDesktop(string directory)
{
    private readonly StandaloneDesktopSettings _settings = new(directory);
    private readonly Checkpoints _checkpoints = new WindowsAppPaths(directory).CreateCheckpoints();
    private TestWorkspaceWindow? _workspace;

    internal TestWorkspaceWindow CreateMainWindow()
    {
        _workspace = new TestWorkspaceWindow(_checkpoints, directory, CreateCheckpoint,
            commonSettings: owner => _settings.Button(owner, IntegrationControls),
            winMergeExecutable: () => _settings.State.WinMergeExecutable);
        return _workspace;
    }

    private async Task CreateCheckpoint(Window owner)
    {
        var dialog = new CheckpointCreateWindow(_checkpoints, _settings.State.CollectorRecursive, _settings.State.CollectorExclusions);
        if (await dialog.ShowDialog<CheckpointInfo?>(owner) is { } created)
        {
            _workspace?.SelectCreatedCheckpoint(created.Id);
        }
    }

    private Control[] IntegrationControls(Window owner)
    {
        var path = new TextBox { Text = _settings.State.WinMergeExecutable, PlaceholderText = "WinMergeU.exe のパス（任意）" };
        var browse = new Button { Content = "WinMergeを参照…" };
        var save = new Button { Content = "WinMergeの設定を保存" };
        var status = new TextBlock { TextWrapping = Avalonia.Media.TextWrapping.Wrap };
        browse.Click += async (_, _) =>
        {
            var files = await owner.StorageProvider.OpenFilePickerAsync(new()
            {
                Title = "WinMerge実行ファイル", AllowMultiple = false,
                FileTypeFilter = [new FilePickerFileType("実行ファイル") { Patterns = ["*.exe"] }]
            });
            if (files.FirstOrDefault()?.TryGetLocalPath() is { } selected) path.Text = selected;
        };
        save.Click += (_, _) =>
        {
            string old = _settings.State.WinMergeExecutable;
            try
            {
                var entered = path.Text?.Trim() ?? "";
                if (entered.Length != 0)
                {
                    entered = Path.GetFullPath(entered, directory);
                    if (!File.Exists(entered) || !Path.GetExtension(entered).Equals(".exe", StringComparison.OrdinalIgnoreCase))
                        throw new IOException("WinMergeの実行ファイルを選んでください。");
                }
                _settings.State.WinMergeExecutable = entered;
                _settings.Save();
                status.Text = "設定を保存しました。";
            }
            catch (Exception error) when (error is IOException or UnauthorizedAccessException or ArgumentException)
            {
                _settings.State.WinMergeExecutable = old;
                status.Text = "保存できません: " + error.Message;
            }
        };
        return [new TextBlock { Text = "試験エビデンスの比較 · WinMerge" }, path, browse, save, status];
    }
}
