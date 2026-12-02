using System;
using System.Collections.Generic;
using System.IO;
using System.Globalization;
using System.Reflection;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace MyCat {
    sealed class Artwork {
        internal readonly Dictionary<string, BitmapSource> Sprites = new Dictionary<string, BitmapSource>();

        internal readonly Dictionary<string, Point> Contacts = new Dictionary<string, Point>();
        internal readonly Dictionary<string, Rect> NearPaws = new Dictionary<string, Rect>();

        internal Artwork() {
            var assembly = Assembly.GetExecutingAssembly();
            BitmapFrame sheet;
            using (var input = assembly.GetManifestResourceStream("Sprites.png"))
                sheet = BitmapFrame.Create(input, BitmapCreateOptions.None, BitmapCacheOption.OnLoad);
            sheet.Freeze();
            using (var reader = new StreamReader(assembly.GetManifestResourceStream("Sprites.txt"))) {
                string line;
                while ((line = reader.ReadLine()) != null) {
                    var item = line.Split(' ');
                    var rect = new Int32Rect(int.Parse(item[1]), int.Parse(item[2]), int.Parse(item[3]), int.Parse(item[4]));
                    var frame = new CroppedBitmap(sheet, rect);
                    frame.Freeze();
                    Sprites.Add(item[0], frame);
                    if (item.Length >= 7) {
                        Contacts.Add(item[0], new Point(ParsePixel(item[5]), ParsePixel(item[6])));
                        if (item.Length == 11) NearPaws.Add(item[0], new Rect(ParsePixel(item[7]), ParsePixel(item[8]),
                            ParsePixel(item[9]), ParsePixel(item[10])));
                    }
                }
            }
        }
        static double ParsePixel(string value) { return double.Parse(value, CultureInfo.InvariantCulture); }
    }

    enum Activity { Idle, Pet, Feed, Plush, Yarn, Box, Feather, Neighbor, ClockOut, Walk, Wash, Scratch, Nap, Nuzzle }
    enum Target { Desktop, Cat, Plush, Box, Yarn, Monitor, Keyboard, Person, Feather }

    sealed class Scene : FrameworkElement {
        static readonly int[] WashFrames = { 3, 0, 0, 1, 2, 2, 1, 0, 0, 1, 2, 2, 1, 3, 3 };
        const int WashFrameDuration = 210;
        readonly Artwork art;
        readonly Settings prefs;
        public Activity Action { get; private set; }
        public Point Toy, Box;
        public bool MovingToy, MovingBox;
        public bool Resting { get { return Action == Activity.ClockOut; } }
        public double CanvasWidth { get { return prefs.Compact ? 96 : 192; } }
        public double CanvasHeight { get { return prefs.Compact ? 48 : 120; } }
        Point Home { get { return prefs.Compact ? new Point(32, 43) : new Point(51, 91.5); } }
        Point paws, start, destination, visibleToy;
        Rect catRect, toyRect, featherRect;
        long now, since, nextIdle, personUntil;
        int idleIndex, channel, progress, approachMs;
        bool wrestle, nextWrestle;
        Point toyOrigin, catchToy;
        double PlaySize { get { return 48 * (prefs.Compact ? 0.88 : 0.73); } }
        bool facingLeft, washRequested;
        string person = "rest";
        long hoverSince = -1, lastStroke = -1000;
        bool hoverPlayed;
        public void ClearHover() { hoverSince = -1; hoverPlayed = false; }
        public void Hover(Point point) {
            if (!catRect.Contains(point)) { ClearHover(); return; }
            if (Action == Activity.Idle && !hoverPlayed && hoverSince < 0) hoverSince = now;
        }
        public void InputPulse(bool cursorMoved) {
            person = cursorMoved ? "reach" : "type";
            personUntil = now + 650;
            if (!cursorMoved && now - lastStroke > 700) {
                AdvanceScreen();
                lastStroke = now;
            }
        }
        void AdvanceScreen() { progress = (progress + 1) % ((channel == 1 || channel == 2) ? 9 : 7); }
        public Scene(Settings settings, Artwork artwork) {
            prefs = settings;
            art = artwork;
            RenderOptions.SetBitmapScalingMode(this, BitmapScalingMode.NearestNeighbor);
            Reset();
        }
        public void Reset() {
            ClearHover();
            paws = Home;
            facingLeft = false;
            Toy = prefs.Compact ? new Point(66, 40) : new Point(148.5, 108.4);
            Box = new Point(prefs.BoxX, prefs.BoxY);
            MovingToy = MovingBox = false;
            Start(Activity.Idle);
        }
        static double Clamp(double n, double lo, double hi) { return Math.Max(lo, Math.Min(hi, n)); }
        static Point Mix(Point a, Point b, double t, double arc) {
            t = Clamp(t, 0, 1);
            return new Point(a.X + (b.X - a.X) * t, a.Y + (b.Y - a.Y) * t - Math.Sin(t * Math.PI) * arc);
        }
        public void Start(Activity action, bool? droppedWrestle = null) {
            washRequested = false;
            Action = action;
            since = now;
            start = paws;
            destination = start;
            switch (action) {
                case Activity.Idle: nextIdle = now + 7500; break;
                case Activity.Plush:
                    BeginChase(droppedWrestle);
                    break;
                case Activity.Box: destination = Box; break;
                case Activity.ClockOut: destination = new Point(110, 91); break;
                case Activity.Yarn: destination = new Point(157, 75); break;
                case Activity.Walk:
                    destination = Math.Abs(paws.X - Home.X) > 5 ? Home :
                        (prefs.Compact ? new Point(61, 43) : new Point(82, 110)); break;
                case Activity.Feather:
                    destination = prefs.Compact ? new Point(58, 43) : new Point(73, 96); break;
            }
            if (action != Activity.Plush && Math.Abs(destination.X - start.X) > 1) facingLeft = destination.X < start.X;
            InvalidateVisual();
        }
        void BeginChase(bool? droppedWrestle) {
            wrestle = droppedWrestle ?? nextWrestle;
            nextWrestle = !wrestle;
            toyOrigin = Toy;
            double floor = prefs.Compact ? 43 : 111.4;
            double x = Toy.X;
            double half = PlaySize / 2;
            Point catchPixel;
            double reach = art.Contacts.TryGetValue(prefs.CatKey + "hunt2", out catchPixel)
                ? (catchPixel.X - 48) * PlaySize / 96 : 11.5 * PlaySize / (48 * 0.73);
            if (droppedWrestle.HasValue) {
                facingLeft = x < half + reach || (x <= CanvasWidth - half - reach && x < paws.X);
            } else {
                facingLeft = x >= CanvasWidth / 2;
                x += (facingLeft ? -1 : 1) * (prefs.Compact ? 24 : 36);
            }
            catchToy = new Point(Clamp(x, 8, CanvasWidth - 8), floor - 3);
            destination = new Point(Clamp(catchToy.X + (facingLeft ? reach : -reach), half, CanvasWidth - half), floor);
            approachMs = (int)Clamp((destination - start).Length * 15, 280, 1200);
            Toy = catchToy;
        }
        public void InvitePlush() {
            if (Action != Activity.Plush || now - since >= approachMs + 2000) Start(Activity.Plush);
        }
        public void RequestWash() {
            if (Resting || Action == Activity.Wash) return;
            if (Action == Activity.Idle || Action == Activity.Scratch || Action == Activity.Nap) Start(Activity.Wash);
            else washRequested = true;
        }
        public void Tick(long elapsed) {
            now = elapsed;
            long age = now - since;
            if (Action == Activity.Idle && hoverSince >= 0 && !hoverPlayed && now - hoverSince >= 550) {
                hoverPlayed = true;
                Start(Activity.Nuzzle);
            } else if (Action == Activity.Idle && now >= nextIdle && !prefs.Quiet && !MovingToy && !MovingBox) {
                Activity[] routine = { Activity.Wash, Activity.Walk, Activity.Scratch, Activity.Nap, Activity.Walk };
                Start(routine[idleIndex++ % routine.Length]);
            } else {
                int length;
                switch (Action) {
                    case Activity.Nuzzle: case Activity.Pet: case Activity.Feed: length = 1600; break;
                    case Activity.Plush: length = approachMs + 2450; break;
                    case Activity.Box: case Activity.Feather: length = 4300; break;
                    case Activity.Wash: length = WashFrames.Length * WashFrameDuration; break;
                    case Activity.Yarn: case Activity.Scratch: length = 3000; break;
                    case Activity.Walk: length = 1250; break;
                    case Activity.Nap: case Activity.Neighbor: length = 6500; break;
                    default: length = 0; break;
                }
                if (length > 0 && age >= length) {
                    paws = Action == Activity.Box ? Home : destination;
                    Start(washRequested ? Activity.Wash : Activity.Idle);
                }
            }
            InvalidateVisual();
        }
        public void MoveProp(Target target, Point p) {
            if (target == Target.Plush) {
                MovingToy = true;
                Toy = new Point(Clamp(p.X, 18, CanvasWidth - 18), Clamp(p.Y, 9, CanvasHeight - 4));
            } else if (target == Target.Box) {
                MovingBox = true;
                Box = new Point(Clamp(p.X, 15, 176), Clamp(p.Y + 6, 89, 111));
            }
            InvalidateVisual();
        }
        public void DropProp(Target target) {
            if (target == Target.Plush) {
                MovingToy = false;
                Start(Activity.Plush, (Toy - paws).Length < 22);
            } else if (target == Target.Box) {
                MovingBox = false;
                prefs.BoxX = Box.X;
                prefs.BoxY = Box.Y;
                Start(Activity.Box);
            }
        }
        public Point Local(Point point) {
            return new Point(point.X * CanvasWidth / ActualWidth, point.Y * CanvasHeight / ActualHeight);
        }
        public Target Hit(Point p) {
            if (Resting) return Target.Desktop;
            if (featherRect.Contains(p)) return Target.Feather;
            if (toyRect.Contains(p)) return Target.Plush;
            if (!prefs.Compact && BoxRect.Contains(p)) return Target.Box;
            if (catRect.Contains(p)) return Target.Cat;
            if (!prefs.Compact) {
                if (new Rect(163, 67, 15, 13).Contains(p)) return Target.Yarn;
                if (new Rect(123, 41, 41, 25).Contains(p)) return Target.Monitor;
                if (new Rect(121, 72, 34, 9).Contains(p)) return Target.Keyboard;
                if (new Rect(92, 41, 31, 66).Contains(p)) return Target.Person;
            }
            return Target.Desktop;
        }
        Rect BoxRect { get { return new Rect(Box.X - 12, Box.Y - 13, 24, 13); } }
        public void Click(Target target) {
            switch (target) {
                case Target.Cat: Start(Activity.Pet); break;
                case Target.Plush: InvitePlush(); break;
                case Target.Box: prefs.Inverted = !prefs.Inverted; Start(Activity.Box); break;
                case Target.Yarn: Start(Activity.Yarn); break;
                case Target.Monitor: channel = (channel + 1) % 4; progress = 0; break;
                case Target.Keyboard:
                    AdvanceScreen();
                    person = "type"; personUntil = now + 1200; break;
                case Target.Person: person = "wave"; personUntil = now + 1700; break;
                case Target.Feather: prefs.KeepsFeather = true; Start(Activity.Feather); break;
            }
            InvalidateVisual();
        }

        void Draw(DrawingContext dc, string key, double x, double y, double w, double h) {
            dc.DrawImage(art.Sprites[key], new Rect(x, y, w, h));
        }
        void Room(DrawingContext dc, long age) {
            Draw(dc, "room", 0, 0, 192, 120);
            int hour = DateTime.Now.Hour;
            string phase = hour < 5 || hour >= 20 ? "night" : hour < 10 ? "morning" : hour < 17 ? "day" : "dusk";
            Draw(dc, "sky" + prefs.Landscape + "-" + phase, 17.5, 12, 70, 61);
            if (prefs.Landscape != 2) Draw(dc, "balcony", 17.5, prefs.Landscape == 0 ? 54 : 51.5, 28, 9);
            if (Action == Activity.Neighbor) {
                bool dog = prefs.Landscape == 2;
                int step = age < 1200 ? 2 + (int)(age / 200 % 4) : age % 2300 < 700 ? 1 : 0;
                Draw(dc, (dog ? "dog" : "neighbor") + step, 20 + Math.Min(1, age / 1200.0) * 7,
                     dog ? 59 : prefs.Landscape == 0 ? 38 : 35.5, dog ? 12 : 22, dog ? 6 : 21.5);
            }
            if (!Resting || age < 600)
                Draw(dc, "screen" + channel + "-" + progress, 123.5, 41.5, 39.5, 23.5);
            bool typing = now < personUntil && person == "type";
            Draw(dc, "keyboard" + (typing ? (now / 160 % 4) : 0), 122.5, 74.5, 21, 4.5);
            Draw(dc, "mouse", 146, 74, 7.5, 5);
            if (Resting) {
                Draw(dc, "chair", 88, 36.5, 72, 80);
                if (age < 2000) {
                    double walk = Clamp((age - 600) / 1400.0, 0, 1);
                    int step = age < 600 ? (int)(age / 300) : 2 + (int)(age / 250 % 2);
                    Draw(dc, "walker" + step, 91 + walk * 105, 23, 56, 90);
                }
                Draw(dc, "headphones", 115, 71, 7, 5);
            } else {
                string pose = now >= personUntil ? "rest" : typing && now / 160 % 2 == 1 ? "typeDown" : person;
                Draw(dc, "person-" + pose, 88, 36.5, 72, 80);
            }
            Draw(dc, "yarn" + (Action == Activity.Yarn ? age / 150 % 4 : 0), 166, 69, 9, 9);
        }

        // Draw in the right-facing cat tile. The parent transform mirrors the cat,
        // mouse and foreground paw together when the cat turns left.
        void DrawHeldMouse(DrawingContext dc, string key, double size, double grip) {
            Point contact;
            if (!art.Contacts.TryGetValue(key, out contact))
                contact = wrestle ? new Point(66, 73) : new Point(73, 60);
            var anchor = new Point(catRect.X + contact.X * size / 96, catRect.Y + contact.Y * size / 96);
            var ground = new Point(facingLeft ? 2 * paws.X - catchToy.X : catchToy.X, catchToy.Y);
            anchor = Mix(ground, anchor, grip, 0);
            // Register the mouse's belly or back seam to the grip pixel.
            double anchorX = 5.5 + (wrestle ? 0.5 * 11 / 27 : 0) * grip;
            double anchorY = 3.5 + (wrestle ? 2 : -2) * 7.0 / 18 * grip;
            dc.PushTransform(new RotateTransform((wrestle ? 12 : 14) * grip, anchor.X, anchor.Y));
            Draw(dc, "plush", anchor.X - anchorX, anchor.Y - anchorY, 11, 7);
            dc.Pop();
            Rect patch;
            if (grip > 0.45 && art.NearPaws.TryGetValue(key, out patch)) {
                double scale = size / 96;
                var paw = new Rect(catRect.X + patch.X * scale, catRect.Y + patch.Y * scale,
                                   patch.Width * scale, patch.Height * scale);
                dc.PushClip(new RectangleGeometry(paw, paw.Height / 2, paw.Height / 2));
                dc.DrawImage(art.Sprites[key], catRect);
                dc.Pop();
            }
        }

        protected override void OnRender(DrawingContext dc) {
            dc.PushTransform(new ScaleTransform(ActualWidth / CanvasWidth, ActualHeight / CanvasHeight));
            dc.PushClip(new RectangleGeometry(new Rect(0, 0, CanvasWidth, CanvasHeight)));
            long age = Math.Max(0, now - since);
            if (!prefs.Compact) Room(dc, age);
            string pose = "sit";
            double size = prefs.Compact ? 42 : 48;
            double grip = -1;
            visibleToy = Toy;
            featherRect = Rect.Empty;
            switch (Action) {
                case Activity.Idle: pose = age % 4100 > 3900 ? "blink" : "sit"; break;
                case Activity.Nuzzle:
                    paws = new Point(start.X + (facingLeft ? -1 : 1) * Math.Sin(Math.PI * age / 1600.0) * 3, start.Y);
                    pose = "rub" + age / 260 % 3; break;
                case Activity.Pet: pose = "pet" + age / 240 % 4; break;
                case Activity.Feed: pose = "eat" + Math.Min(5, age / 240); break;
                case Activity.Wash: pose = "wash" + WashFrames[age / WashFrameDuration]; break;
                case Activity.Scratch: pose = "scratch" + age / 170 % 4; break;
                case Activity.Nap: pose = "nap"; break;
                case Activity.Neighbor: pose = "gaze" + age / 600 % 3; break;
                case Activity.ClockOut:
                    paws = Mix(start, destination, (age - 1800) / 800.0, 14);
                    pose = age < 1800 ? "gaze2" : age < 2600 ? "leap" : age < 4600 ? "knead" + age / 340 % 3 : "nap";
                    size -= 10 * Clamp((age - 1800) / 800.0, 0, 1); break;
                case Activity.Walk:
                    paws = Mix(start, destination, age / 1250.0, 1);
                    pose = "step" + age / 150 % 4; break;
                case Activity.Plush:
                    long playAge = age - approachMs;
                    double approach = Clamp((double)age / approachMs, 0, 1);
                    paws = Mix(start, destination, approach, prefs.Compact ? 2 : 6);
                    visibleToy = Mix(toyOrigin, catchToy, Clamp(approach * 1.35, 0, 1), 2);
                    double onFloor = approach * (1 - Clamp((playAge - 2020) / 430.0, 0, 1));
                    size += (PlaySize - size) * onFloor;
                    if (playAge < 0) pose = approach < 0.7 ? "step" + age / 140 % 4 : "hunt1";
                    else if (playAge < 2000) {
                        grip = Clamp(playAge / 200.0, 0, 1) * Clamp((2000 - playAge) / 280.0, 0, 1);
                        if (wrestle) pose = playAge < 260 || playAge > 1860 ? "wrestle0" : "wrestle" + (1 + playAge / 150 % 3);
                        else pose = playAge < 260 || playAge >= 1720 ? "mouth0" : "mouth" + (1 + playAge / 220 % 2);
                    } else pose = "hunt2";
                    break;
                case Activity.Box: case Activity.Yarn: case Activity.Feather:
                    paws = Mix(start, destination, age / 1100.0, prefs.Compact ? 2 : 10);
                    if (age < 1100) pose = "step" + age / 140 % 4;
                    else if (Action == Activity.Yarn || Action == Activity.Feather) pose = age % 800 < 380 ? "bat" : "crouch";
                    else pose = "nap";
                    break;
            }
            catRect = new Rect(paws.X - size * 0.5, paws.Y - size * 86 / 96, size, size);
            dc.PushTransform(new ScaleTransform(facingLeft ? -1 : 1, 1, paws.X, paws.Y));
            string catKey = prefs.CatKey + pose;
            if (!(Action == Activity.Box && age >= 1100))
                dc.DrawImage(art.Sprites[catKey], catRect);
            if (grip >= 0) DrawHeldMouse(dc, catKey, size, grip);
            if (pose == "nap" && Action != Activity.Box) {
                double bubble = 4 + (Math.Sin(age / 420.0) + 1) * 1.8;
                Draw(dc, "bubble", paws.X + size * 0.25, paws.Y - size * 0.34, bubble, bubble);
            }
            dc.Pop();
            catRect.Inflate(-size * 0.1, -size * 0.12);
            if (!prefs.Compact) {
                if (Action == Activity.Box && age >= 1100) Draw(dc, prefs.CatKey + "tail", Box.X + 10, Box.Y - 6, 8, 5);
                dc.DrawImage(art.Sprites[prefs.Inverted ? "box1" : "box0"], BoxRect);
            }
            toyRect = Rect.Empty;
            if (grip < 0) {
                toyRect = new Rect(visibleToy.X - 5.5, visibleToy.Y - 3.5, 11, 7);
                dc.DrawImage(art.Sprites["plush"], toyRect);
                toyRect.Inflate(1.5, 1.5);
            }
            if (Action == Activity.Feather || prefs.KeepsFeather) {
                double x = prefs.Compact ? 74 : 85, y = prefs.Compact ? 34 : 87;
                if (Action == Activity.Feather && age < 1400) {
                    Draw(dc, "bird" + age / 160 % 2, CanvasWidth * age / 1400.0, 3, 13, 10);
                    y = 7 + (y - 7) * age / 1400.0;
                }
                featherRect = new Rect(x - 5, y - 4, 10, 8);
                dc.DrawImage(art.Sprites["feather"], featherRect);
            }
            dc.Pop();
            dc.Pop();
        }
    }
}
