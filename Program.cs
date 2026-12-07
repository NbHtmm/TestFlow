using ShareFileWatch;

internal static class Program
{
    [STAThread]
    private static int Main(string[] args) => SplitDesktopEntry.Start(args);
}
