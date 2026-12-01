using System;
using System.Collections.Generic;
using System.IO;
using System.Reflection;
using System.Windows;
using System.Windows.Media;
using System.Windows.Media.Imaging;

namespace MyCat {
    sealed class Artwork {
        internal readonly Dictionary<string, BitmapSource> Sprites = new Dictionary<string, BitmapSource>();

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
                }
            }
        }
    }

    enum Activity { Idle, Pet, Feed, Plush, Yarn, Box, Feather, Neighbor, ClockOut, Walk, Wash, Scratch, Nap, Nuzzle }
    enum Target { Desktop, Cat, Plush, Box, Yarn, Monitor, Keyboard, Person, Feather }

    sealed class Scene : FrameworkElement {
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
        int idleIndex, round, channel, progress;
        bool facingLeft;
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
        public void Start(Activity action) {
            Action = action;
            since = now;
            start = paws;
            destination = start;
            switch (action) {
                case Activity.Idle: nextIdle = now + 7500; break;
                case Activity.Plush:
                    round++;
                    destination = new Point(Clamp(Toy.X + (Toy.X >= paws.X ? -8 : 8), 18, CanvasWidth - 18), Toy.Y + 3);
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
            if (Math.Abs(destination.X - start.X) > 1) facingLeft = destination.X < start.X;
            InvalidateVisual();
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
                    case Activity.Plush: case Activity.Box: case Activity.Feather: length = 4300; break;
                    case Activity.Yarn: case Activity.Scratch: case Activity.Wash: length = 3000; break;
                    case Activity.Walk: length = 1250; break;
                    case Activity.Nap: case Activity.Neighbor: length = 6500; break;
                    default: length = 0; break;
                }
                if (length > 0 && age >= length) {
                    paws = Action == Activity.Box ? Home : destination;
                    Start(Activity.Idle);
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
                Toy.Y = prefs.Compact ? 40 : 108.4;
                Start(Activity.Plush);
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
                case Target.Plush: Start(Activity.Plush); break;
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

        protected override void OnRender(DrawingContext dc) {
            dc.PushTransform(new ScaleTransform(ActualWidth / CanvasWidth, ActualHeight / CanvasHeight));
            dc.PushClip(new RectangleGeometry(new Rect(0, 0, CanvasWidth, CanvasHeight)));
            long age = Math.Max(0, now - since);
            if (!prefs.Compact) Room(dc, age);
            string pose = "sit";
            double size = prefs.Compact ? 42 : 48;
            visibleToy = Toy;
            featherRect = Rect.Empty;
            switch (Action) {
                case Activity.Idle: pose = age % 4100 > 3900 ? "blink" : "sit"; break;
                case Activity.Nuzzle:
                    paws = new Point(start.X + (facingLeft ? -1 : 1) * Math.Sin(Math.PI * age / 1600.0) * 3, start.Y);
                    pose = "rub" + age / 260 % 3; break;
                case Activity.Pet: pose = "pet" + age / 240 % 4; break;
                case Activity.Feed: pose = "eat" + Math.Min(5, age / 240); break;
                case Activity.Wash: pose = "wash" + age / 240 % 3; break;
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
                case Activity.Box: case Activity.Yarn: case Activity.Plush: case Activity.Feather:
                    paws = Mix(start, destination, age / 1100.0, prefs.Compact ? 2 : 10);
                    if (age < 1100) pose = "step" + age / 140 % 4;
                    else if (Action == Activity.Plush) {
                        pose = round % 2 == 0 ? "wrestle" + age / 190 % 4 : "mouth" + age / 230 % 3;
                        visibleToy = new Point(paws.X + (facingLeft ? -1 : 1) * size * 0.23, paws.Y - size * 0.28);
                    } else if (Action == Activity.Yarn || Action == Activity.Feather) pose = age % 800 < 380 ? "bat" : "crouch";
                    else pose = "nap";
                    break;
            }
            catRect = new Rect(paws.X - size * 0.5, paws.Y - size * 0.896, size, size);
            dc.PushTransform(new ScaleTransform(facingLeft ? -1 : 1, 1, paws.X, paws.Y));
            if (!(Action == Activity.Box && age >= 1100))
                dc.DrawImage(art.Sprites["cat" + prefs.Coat + "-" + pose], catRect);
            if (pose == "nap" && Action != Activity.Box) {
                double bubble = 4 + (Math.Sin(age / 420.0) + 1) * 1.8;
                Draw(dc, "bubble", paws.X + size * 0.25, paws.Y - size * 0.34, bubble, bubble);
            }
            dc.Pop();
            catRect.Inflate(-size * 0.1, -size * 0.12);
            if (!prefs.Compact) {
                if (Action == Activity.Box && age >= 1100) Draw(dc, "tail", Box.X + 10, Box.Y - 6, 8, 5);
                dc.DrawImage(art.Sprites[prefs.Inverted ? "box1" : "box0"], BoxRect);
            }
            toyRect = new Rect(visibleToy.X - 5.5, visibleToy.Y - 3.5, 11, 7);
            dc.DrawImage(art.Sprites["plush"], toyRect);
            toyRect.Inflate(1.5, 1.5);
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
