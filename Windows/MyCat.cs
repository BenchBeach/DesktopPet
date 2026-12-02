using System;
using System.Diagnostics;
using System.IO;
using System.Runtime.InteropServices;
using System.Threading;
using System.Windows;
using System.Windows.Input;
using System.Windows.Interop;
using System.Windows.Media;
using System.Windows.Media.Imaging;
using System.Windows.Threading;
using System.Xml.Serialization;
using Forms = System.Windows.Forms;

namespace MyCat {
    public class Settings {
        public bool Compact, Quiet, PassThrough, Inverted, KeepsFeather, FollowInput;
        // Keep the v0.12 saved value 1 assigned to the tabby (now Huahua).
        internal static readonly string[] CoatKeys = { "orange", "huahua", "xiaomi", "songshu" };
        internal static readonly string[] CoatNames = { "橘猫", "花花", "小咪", "松鼠" };
        internal string CatKey { get { return CoatKeys[Coat] + "-"; } }
        public int Scale = 2, Coat, Landscape;
        public double Left = double.NaN, Top = double.NaN, BoxX = 43, BoxY = 111;
        static readonly string FileName = Path.Combine(Environment.GetFolderPath(
            Environment.SpecialFolder.LocalApplicationData), "MyCat", "settings.xml");

        internal static Settings Load() {
            try {
                using (var input = File.OpenRead(FileName)) {
                    var p = (Settings)new XmlSerializer(typeof(Settings)).Deserialize(input);
                    p.Scale = Math.Max(1, Math.Min(3, p.Scale));
                    if (p.Coat < 0 || p.Coat >= CoatKeys.Length) p.Coat = 0;
                    p.Landscape = Math.Max(0, Math.Min(2, p.Landscape));
                    if (!(p.BoxX >= 15 && p.BoxX <= 176 && p.BoxY >= 89 && p.BoxY <= 111)) {
                        p.BoxX = 43; p.BoxY = 111;
                    }
                    return p;
                }
            } catch (IOException) {} catch (InvalidOperationException) {} catch (UnauthorizedAccessException) {}
            return new Settings();
        }
        internal void Save() {
            try {
                Directory.CreateDirectory(Path.GetDirectoryName(FileName));
                string temp = FileName + ".tmp";
                using (var file = File.Create(temp)) new XmlSerializer(typeof(Settings)).Serialize(file, this);
                if (File.Exists(FileName)) File.Replace(temp, FileName, null);
                else File.Move(temp, FileName);
            } catch (IOException) {} catch (UnauthorizedAccessException) {}
        }
    }

    sealed class PetWindow : Window {
        [DllImport("user32.dll", EntryPoint = "GetWindowLongW")]
        static extern int GetStyle(IntPtr hwnd, int index);
        [DllImport("user32.dll", EntryPoint = "SetWindowLongW")]
        static extern int SetStyle(IntPtr hwnd, int index, int style);
        [StructLayout(LayoutKind.Sequential)]
        struct InputTime { public uint Size, Tick; }
        [DllImport("user32.dll")]
        static extern bool GetLastInputInfo(ref InputTime info);
        uint lastInput;
        System.Drawing.Point previousCursor;
        bool haveInputSample;
        readonly DispatcherTimer timer = new DispatcherTimer();
        readonly Stopwatch clock = Stopwatch.StartNew();
        readonly Forms.NotifyIcon tray;
        readonly Forms.ContextMenuStrip menu = new Forms.ContextMenuStrip();
        readonly Settings prefs;
        readonly bool testing;
        internal readonly Scene Pet;
        bool pressed, dragged;
        Target target;
        Point down, origin;

        internal PetWindow(Settings settings, bool smoke) {
            prefs = settings;
            testing = smoke;
            Title = "MyCat";
            WindowStyle = WindowStyle.None;
            ResizeMode = ResizeMode.NoResize;
            AllowsTransparency = true;
            Background = Brushes.Transparent;
            Topmost = true;
            ShowInTaskbar = false;
            ShowActivated = false;
            WindowStartupLocation = WindowStartupLocation.Manual;
            Pet = new Scene(prefs, new Artwork());
            Content = Pet;
            ResizePet(false);
            SourceInitialized += delegate { Place(); ApplyStyle(); };
            timer.Interval = TimeSpan.FromMilliseconds(100);
            timer.Tick += delegate {
                Pet.Tick(clock.ElapsedMilliseconds);
                if (prefs.FollowInput && !prefs.Compact && !Pet.Resting) SampleInput();
                else haveInputSample = false;
            };
            IsVisibleChanged += delegate { if (IsVisible && !testing) timer.Start(); else timer.Stop(); };
            tray = new Forms.NotifyIcon {
                Icon = System.Drawing.Icon.ExtractAssociatedIcon(System.Reflection.Assembly.GetExecutingAssembly().Location),
                Text = "MyCat · 桌面小猫", ContextMenuStrip = menu, Visible = true
            };
            tray.MouseClick += delegate(object sender, Forms.MouseEventArgs e) {
                if (e.Button == Forms.MouseButtons.Left) ToggleVisible();
            };
            menu.Opening += delegate { BuildMenu(); };
            // A non-empty menu also opens on the very first tray click.
            menu.Items.Add("MyCat");
            MouseRightButtonUp += delegate(object sender, MouseButtonEventArgs e) {
                menu.Show(Forms.Cursor.Position);
                e.Handled = true;
            };
            MouseLeftButtonDown += Press;
            MouseMove += Move;
            MouseLeave += delegate { Pet.ClearHover(); };
            MouseLeftButtonUp += Release;
            LostMouseCapture += delegate { if (pressed) EndPress(false); };
            Closed += delegate {
                timer.Stop();
                Remember();
                tray.Visible = false;
                var icon = tray.Icon;
                tray.Dispose();
                if (icon != null) icon.Dispose();
                menu.Dispose();
            };
        }
        void SampleInput() {
            var info = new InputTime { Size = (uint)Marshal.SizeOf(typeof(InputTime)) };
            if (!GetLastInputInfo(ref info)) return;
            var cursor = Forms.Cursor.Position;
            if (haveInputSample && info.Tick != lastInput) Pet.InputPulse(cursor != previousCursor);
            previousCursor = cursor;
            lastInput = info.Tick;
            haveInputSample = true;
        }
        void Remember() {
            prefs.Left = Left;
            prefs.Top = Top;
            if (!testing) prefs.Save();
        }
        void ApplyStyle() {
            IntPtr hwnd = new WindowInteropHelper(this).Handle;
            int style = GetStyle(hwnd, -20) | 0x08000000 | 0x80; // WS_EX_NOACTIVATE | WS_EX_TOOLWINDOW
            SetStyle(hwnd, -20, prefs.PassThrough ? style | 0x20 : style & ~0x20);
        }
        Matrix FromDevice {
            get { return PresentationSource.FromVisual(this).CompositionTarget.TransformFromDevice; }
        }
        void Place() {
            var matrix = FromDevice;
            var screen = Forms.Screen.PrimaryScreen;
            if (!double.IsNaN(prefs.Left) && !double.IsNaN(prefs.Top) &&
                !double.IsInfinity(prefs.Left) && !double.IsInfinity(prefs.Top)) {
                foreach (var display in Forms.Screen.AllScreens) {
                    var bounds = display.WorkingArea;
                    var topLeft = matrix.Transform(new Point(bounds.Left, bounds.Top));
                    var bottomRight = matrix.Transform(new Point(bounds.Right, bounds.Bottom));
                    var area = new Rect(topLeft, bottomRight);
                    if (area.Contains(new Point(prefs.Left + Width / 2, prefs.Top + Height / 2))) {
                        Left = Math.Max(area.Left, Math.Min(prefs.Left, area.Right - Width));
                        Top = Math.Max(area.Top, Math.Min(prefs.Top, area.Bottom - Height));
                        return;
                    }
                }
            }
            var corner = matrix.Transform(new Point(screen.WorkingArea.Right, screen.WorkingArea.Bottom));
            Left = corner.X - Width - 18;
            Top = corner.Y - Height - 18;
        }
        void ResizePet(bool anchor) {
            double oldW = Width, oldH = Height;
            Width = Pet.CanvasWidth * prefs.Scale;
            Height = Pet.CanvasHeight * prefs.Scale;
            if (anchor) {
                prefs.Left = Left + oldW - Width;
                prefs.Top = Top + oldH - Height;
                Place();
            }
        }
        void ToggleVisible() {
            if (IsVisible) Hide(); else { Show(); Place(); }
        }
        Forms.ToolStripMenuItem Item(Forms.ToolStripItemCollection items, string title, Action action, bool check = false) {
            var item = new Forms.ToolStripMenuItem(title) { Checked = check };
            item.Click += delegate { action(); Remember(); Pet.InvalidateVisual(); };
            items.Add(item);
            return item;
        }
        void Options(string title, string[] names, int current, Action<int> select) {
            var group = new Forms.ToolStripMenuItem(title);
            menu.Items.Add(group);
            for (int i = 0; i < names.Length; i++) {
                int choice = i;
                Item(group.DropDownItems, names[i], delegate { select(choice); }, current == i);
            }
        }
        void BuildMenu() {
            while (menu.Items.Count > 0) menu.Items[0].Dispose();
            var items = menu.Items;
            Item(items, prefs.Compact ? "展开小屋" : "折叠小屋", delegate {
                prefs.Compact = !prefs.Compact;
                Pet.Reset();
                ResizePet(true);
                Show();
            });
            Item(items, IsVisible ? "隐藏小猫" : "显示小猫", ToggleVisible);
            if (!Pet.Resting) {
                Item(items, "喂小鱼干", delegate { Pet.Start(Activity.Feed); });
                Item(items, "看小猫洗脸", Pet.RequestWash).Enabled = IsVisible;
                Item(items, "和猫玩布老鼠", Pet.InvitePlush);
                Item(items, "陪猫看小鸟", delegate { Pet.Start(Activity.Feather); });
                if (!prefs.Compact) Item(items, "看看窗外的邻居", delegate { Pet.Start(Activity.Neighbor); });
            }
            if (!prefs.Compact) Item(items, Pet.Resting ? "回到书桌" : "今天收工", delegate {
                if (Pet.Resting) Pet.Reset(); else Pet.Start(Activity.ClockOut);
            });
            items.Add(new Forms.ToolStripSeparator());
            Options("显示大小", new[] { "小", "标准", "大" }, prefs.Scale - 1,
                delegate(int i) { prefs.Scale = i + 1; ResizePet(true); });
            Options("猫咪外观", Settings.CoatNames, prefs.Coat, delegate(int i) { prefs.Coat = i; });
            Options("窗外风景", new[] { "暮色小城", "繁华都市", "乡村田园" }, prefs.Landscape,
                delegate(int i) { prefs.Landscape = i; });
            Item(items, "跟随电脑键鼠", delegate { prefs.FollowInput = !prefs.FollowInput; }, prefs.FollowInput);
            Item(items, "安静模式", delegate { prefs.Quiet = !prefs.Quiet; }, prefs.Quiet);
            Item(items, "鼠标穿透", delegate { prefs.PassThrough = !prefs.PassThrough; ApplyStyle(); }, prefs.PassThrough);
            items.Add(new Forms.ToolStripSeparator());
            Item(items, "退出 MyCat", Close);
        }
        void Press(object sender, MouseButtonEventArgs e) {
            Pet.ClearHover();
            target = Pet.Hit(Pet.Local(e.GetPosition(Pet)));
            down = PointToScreen(e.GetPosition(this));
            origin = new Point(Left, Top);
            dragged = false;
            pressed = CaptureMouse();
        }
        void Move(object sender, MouseEventArgs e) {
            if (!pressed) { Pet.Hover(Pet.Local(e.GetPosition(Pet))); return; }
            var delta = FromDevice.Transform(PointToScreen(e.GetPosition(this)) - down);
            if (!dragged && delta.Length < 4) return;
            if (!dragged && (target == Target.Plush || target == Target.Box)) Pet.Start(Activity.Idle);
            dragged = true;
            if (target == Target.Plush || target == Target.Box) Pet.MoveProp(target, Pet.Local(e.GetPosition(Pet)));
            else if (target == Target.Desktop || (prefs.Compact && target == Target.Cat)) {
                Left = origin.X + delta.X;
                Top = origin.Y + delta.Y;
            }
        }
        void Release(object sender, MouseButtonEventArgs e) { if (pressed) EndPress(true); }
        void EndPress(bool click) {
            pressed = false;
            ReleaseMouseCapture();
            if (dragged && (target == Target.Plush || target == Target.Box)) Pet.DropProp(target);
            else if (click && !dragged) Pet.Click(target);
            Remember();
        }
        RenderTargetBitmap CaptureScene() {
            Pet.UpdateLayout();
            var frame = new RenderTargetBitmap((int)Width, (int)Height, 96, 96, PixelFormats.Pbgra32);
            frame.Render(Pet);
            return frame;
        }
        static void SavePreview(BitmapSource image, string name) {
            var encoder = new PngBitmapEncoder();
            encoder.Frames.Add(BitmapFrame.Create(image));
            using (var file = File.Create(name)) encoder.Save(file);
        }
        void CheckCatInteractions(long elapsed) {
            int w = (int)Width, h = (int)Height;
            var sheet = new WriteableBitmap(w * Settings.CoatKeys.Length, h * 3, 96, 96, PixelFormats.Pbgra32, null);
            for (int coat = 0; coat < Settings.CoatKeys.Length; coat++) {
                prefs.Coat = coat;
                for (int row = 0; row < 3; row++) {
                    Pet.Reset();
                    if (row == 0) {
                        Pet.Start(Activity.Feed);
                        Pet.RequestWash();
                        Pet.Tick(elapsed += 1600);
                        if (Pet.Action != Activity.Wash) throw new Exception("Queued wash did not start");
                        Pet.Tick(elapsed += 850);
                    } else {
                        // Drop far to carry facing right, then by the paws to wrestle facing left.
                        Pet.MoveProp(Target.Plush, new Point(row == 1 ? 75 : 23, 40));
                        Pet.DropProp(Target.Plush);
                        Pet.Tick(elapsed += row == 1 ? 1400 : 900);
                        if (Pet.Action != Activity.Plush || Pet.MovingToy) throw new Exception("Plush drop failed");
                    }
                    var pixels = new byte[w * h * 4];
                    CaptureScene().CopyPixels(pixels, w * 4, 0);
                    sheet.WritePixels(new Int32Rect(coat * w, row * h, w, h), pixels, w * 4, 0);
                }
            }
            SavePreview(sheet, "cats.png");
        }
        internal void SmokeTest() {
            UpdateLayout();
            BuildMenu();
            if (!tray.Visible || menu.Items.Count < 8) throw new Exception("Tray menu missing");
            long elapsed = 0;
            foreach (bool compact in new[] { false, true }) {
                prefs.Compact = compact;
                Pet.Reset();
                ResizePet(true);
                UpdateLayout();
                SavePreview(CaptureScene(), compact ? "compact.png" : "room.png");

                for (int coat = 0; coat < Settings.CoatKeys.Length; coat++) {
                    prefs.Coat = coat;
                    foreach (Activity action in Enum.GetValues(typeof(Activity))) {
                        if (compact && (action == Activity.ClockOut || action == Activity.Box || action == Activity.Neighbor || action == Activity.Yarn)) continue;
                        Pet.Start(action);
                        foreach (int step in new[] { 0, 500, 1000, 1800 }) {
                            Pet.Tick(elapsed += step);
                            var frame = CaptureScene();
                            var pixels = new byte[(int)(Width * Height) * 4];
                            frame.CopyPixels(pixels, (int)Width * 4, 0);
                            int opaque = 0;
                            for (int p = 3; p < pixels.Length; p += 4) if (pixels[p] > 0) opaque++;
                            if (opaque < 64 || opaque == pixels.Length / 4) throw new Exception("Invalid alpha in " + action);
                        }
                    }
                }
            }
            CheckCatInteractions(elapsed);
            prefs.PassThrough = true;
            ApplyStyle();
            if ((GetStyle(new WindowInteropHelper(this).Handle, -20) & 0x20) == 0) throw new Exception("Click-through failed");
            Hide(); Show();
        }
    }

    static class Program {
        [STAThread]
        static int Main(string[] args) {
            bool smoke = Array.IndexOf(args, "--smoke-test") >= 0;
            bool first;
            using (var mutex = new Mutex(true, smoke ? null : @"Local\MyCat.DesktopPet.Windows", out first)) {
                if (!first) return 0;
                try {
                    Forms.Application.EnableVisualStyles();
                    var app = new Application();
                    var settings = smoke ? new Settings() : Settings.Load();
                    var window = new PetWindow(settings, smoke);
                    if (smoke) { window.Show(); window.SmokeTest(); window.Close(); return 0; }
                    return app.Run(window);
                } catch (Exception e) {
                    if (smoke) File.WriteAllText("smoke-error.txt", e.ToString());
                    else MessageBox.Show(e.Message, "MyCat", MessageBoxButton.OK, MessageBoxImage.Error);
                    return 1;
                }
            }
        }
    }
}
