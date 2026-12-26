import 'dart:async';
import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'progress_service.dart';

Future<void> _reward(int points) async {
  if (points <= 0) return;
  final p = await ProgressService.load('');
  p.points += min(points, 20);
  ProgressService.save(p);
}

// ---------------- مطبخ سكريتو ----------------
class KitchenGame extends StatefulWidget {
  const KitchenGame({super.key});
  @override
  State<KitchenGame> createState() => _KitchenState();
}

class _KitchenState extends State<KitchenGame> {
  static const recipes = [
    ('سلطة ملونة', ['🥒', '🍅', '🥬']),
    ('فطار البطلة', ['🥚', '🍞', '🥒']),
    ('غدا متوازن', ['🍗', '🥦', '🍚']),
  ];
  static const shelf = ['🥒', '🍅', '🥬', '🥚', '🍞', '🍗', '🥦', '🍚', '🍭', '🥤'];
  int level = 0;
  final pot = <String>{};
  String words = 'اسحبي المكونات جوه الحلة';

  void add(String food) {
    final need = recipes[level].$2;
    setState(() {
      if (!need.contains(food)) {
        words = '$food مش في الوصفة دي';
        return;
      }
      pot.add(food);
      words = 'شاطرة يا شيف! 👩‍🍳';
      if (pot.length == need.length) _reward(6);
    });
  }

  @override
  Widget build(BuildContext context) {
    final (title, need) = recipes[level];
    final done = pot.length == need.length;
    return Scaffold(
      appBar: AppBar(title: const Text('مطبخ سكريتو')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(14),
              child: Text(
                'الوصفة: $title\n${need.join('  ')}',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22),
              ),
            ),
          ),
          DragTarget<String>(
            onAcceptWithDetails: (d) => add(d.data),
            builder: (context, hovering, _) => AnimatedContainer(
              duration: const Duration(milliseconds: 250),
              height: 190,
              margin: EdgeInsets.all(hovering.isEmpty ? 24 : 8),
              alignment: Alignment.center,
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [Color(0xFFFF8FAB), Color(0xFFE35D83)],
                ),
                borderRadius: BorderRadius.vertical(
                  top: Radius.circular(20),
                  bottom: Radius.circular(90),
                ),
              ),
              child: Text(
                done ? '✨🍽️✨' : pot.join(' '),
                style: const TextStyle(fontSize: 46),
              ),
            ),
          ),
          Text(
            done ? 'الأكلة جاهزة! +6 نقاط' : words,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 19),
          ),
          const SizedBox(height: 14),
          if (done)
            ElevatedButton(
              onPressed: () => setState(() {
                level = (level + 1) % recipes.length;
                pot.clear();
                words = 'اسحبي المكونات جوه الحلة';
              }),
              child: const Text('الوصفة اللي بعدها'),
            )
          else
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 14,
              runSpacing: 10,
              children: [
                for (final f in shelf)
                  Draggable<String>(
                    data: f,
                    feedback: Material(
                      color: Colors.transparent,
                      child: Text(f, style: const TextStyle(fontSize: 60)),
                    ),
                    childWhenDragging: const SizedBox(width: 52, height: 60),
                    child: Text(f, style: const TextStyle(fontSize: 44)),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}

// ---------------- عروستي ----------------
const _palette = [
  Color(0xFFE35D83),
  Color(0xFF8E6CC8),
  Color(0xFF4AA8D8),
  Color(0xFF3F9D6B),
  Color(0xFFFFB23F),
  Color(0xFF6B4226),
];

class DollGame extends StatefulWidget {
  const DollGame({super.key});
  @override
  State<DollGame> createState() => _DollState();
}

class _DollState extends State<DollGame> {
  final colors = [_palette[0], _palette[5], _palette[1]];
  bool crown = false;
  int part = 0;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('عروستي')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: FittedBox(
                child: CustomPaint(
                  size: const Size(200, 300),
                  painter: _Doll(colors[0], colors[1], colors[2], crown),
                ),
              ),
            ),
            Wrap(
              spacing: 8,
              children: [
                for (final (i, t) in ['الفستان', 'الشعر', 'الجزمة'].indexed)
                  ChoiceChip(
                    label: Text(t),
                    selected: part == i,
                    onSelected: (_) => setState(() => part = i),
                  ),
                FilterChip(
                  label: const Text('👑 تاج'),
                  selected: crown,
                  onSelected: (v) => setState(() => crown = v),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  for (final c in _palette)
                    GestureDetector(
                      onTap: () => setState(() => colors[part] = c),
                      child: CircleAvatar(radius: 22, backgroundColor: c),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Doll extends CustomPainter {
  _Doll(this.dress, this.hair, this.shoes, this.crown);
  final Color dress, hair, shoes;
  final bool crown;

  @override
  void paint(Canvas c, Size s) {
    Paint p(Color color) => Paint()..color = color;
    Paint line(Color color, double w) => Paint()
      ..color = color
      ..strokeWidth = w
      ..strokeCap = StrokeCap.round
      ..style = PaintingStyle.stroke;
    const skin = Color(0xFFFFD3B0);
    c.drawOval(const Rect.fromLTWH(42, 20, 116, 150), p(hair));
    c.drawLine(const Offset(75, 160), const Offset(45, 205), line(skin, 13));
    c.drawLine(const Offset(125, 160), const Offset(155, 205), line(skin, 13));
    c.drawLine(const Offset(85, 230), const Offset(85, 272), line(skin, 15));
    c.drawLine(const Offset(115, 230), const Offset(115, 272), line(skin, 15));
    c.drawOval(const Rect.fromLTWH(65, 268, 32, 18), p(shoes));
    c.drawOval(const Rect.fromLTWH(103, 268, 32, 18), p(shoes));
    c.drawPath(
      Path()
        ..moveTo(80, 138)
        ..lineTo(120, 138)
        ..quadraticBezierTo(140, 200, 165, 238)
        ..quadraticBezierTo(100, 260, 35, 238)
        ..quadraticBezierTo(60, 200, 80, 138),
      p(dress),
    );
    c.drawCircle(const Offset(100, 90), 50, p(skin));
    c.drawArc(const Rect.fromLTWH(48, 36, 104, 80), pi, pi, true, p(hair));
    for (final x in [80.0, 120.0]) {
      c.drawCircle(Offset(x, 93), 8, p(const Color(0xFF3B2A20)));
      c.drawCircle(Offset(x + 3, 90), 3, p(Colors.white));
      c.drawCircle(Offset(x + (x < 100 ? -8 : 8), 110), 7, p(const Color(0x66FF6B8A)));
    }
    c.drawArc(const Rect.fromLTWH(85, 100, 30, 22), 0.2, pi - 0.4, false,
        line(const Color(0xFFC2475E), 3));
    if (crown) {
      c.drawPath(
        Path()
          ..moveTo(70, 42)
          ..lineTo(68, 8)
          ..lineTo(85, 26)
          ..lineTo(100, 2)
          ..lineTo(115, 26)
          ..lineTo(132, 8)
          ..lineTo(130, 42)
          ..close(),
        p(const Color(0xFFFFC93C)),
      );
    }
  }

  @override
  bool shouldRepaint(_Doll old) => true;
}

// ---------------- سباق الأبطال ----------------
class RacingGame extends StatefulWidget {
  const RacingGame({super.key});
  @override
  State<RacingGame> createState() => _RacingState();
}

class _Thing {
  _Thing(this.x, this.good);
  final double x;
  final bool good;
  double y = -0.1;
}

class _RacingState extends State<RacingGame> {
  final rng = Random();
  final things = <_Thing>[];
  Timer? timer;
  double car = 0.5, road = 0;
  int score = 0, lives = 3, ticks = 0;

  @override
  void initState() {
    super.initState();
    start();
  }

  void start() {
    timer?.cancel();
    things.clear();
    score = 0;
    lives = 3;
    ticks = 0;
    timer = Timer.periodic(const Duration(milliseconds: 33), (_) => tick());
  }

  void tick() => setState(() {
    final speed = 0.009 + min(score, 40) * 0.0002;
    road = (road + speed) % 0.2;
    if (++ticks % 30 == 0) {
      things.add(_Thing(0.2 + rng.nextInt(3) * 0.3, rng.nextBool()));
    }
    things.removeWhere((t) {
      t.y += speed;
      if ((t.x - car).abs() < 0.14 && (t.y - 0.82).abs() < 0.07) {
        t.good ? score++ : lives--;
        return true;
      }
      return t.y > 1.1;
    });
    if (lives <= 0) {
      timer?.cancel();
      _reward(score ~/ 2);
    }
  });

  @override
  void dispose() {
    timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('⭐ $score    ${'❤️' * max(lives, 0)}')),
      body: LayoutBuilder(
        builder: (context, box) => GestureDetector(
          onHorizontalDragUpdate: (d) => setState(
            () => car = (car + d.delta.dx / box.maxWidth).clamp(0.14, 0.86),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: CustomPaint(painter: _Road(things, car, road)),
              ),
              Center(
                child: lives <= 0
                    ? ElevatedButton(
                        onPressed: () => setState(start),
                        child: Text('جمعت $score! العب تاني'),
                      )
                    : null,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Road extends CustomPainter {
  _Road(this.things, this.car, this.road);
  final List<_Thing> things;
  final double car, road;

  @override
  void paint(Canvas c, Size s) {
    Paint p(int color) => Paint()..color = Color(color);
    void box(double x, double y, double w, double h, int color, [double r = 8]) {
      c.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromCenter(center: Offset(x, y), width: w, height: h),
          Radius.circular(r),
        ),
        p(color),
      );
    }

    final w = s.width, h = s.height;
    c.drawRect(Offset.zero & s, p(0xFF5DBB63));
    c.drawRect(Rect.fromLTWH(w * 0.06, 0, w * 0.88, h), p(0xFF4A4E57));
    for (var y = road - 0.2; y < 1.1; y += 0.2) {
      for (final x in [0.35, 0.65]) {
        box(w * x, h * y, 6, h * 0.09, 0xFFFFFFFF, 3);
      }
      box(w * 0.07, h * y, 10, h * 0.1, 0xFFE5484D, 2);
      box(w * 0.93, h * y, 10, h * 0.1, 0xFFE5484D, 2);
    }
    for (final t in things) {
      final o = Offset(w * t.x, h * t.y);
      if (t.good) {
        c.drawCircle(o, 22, p(0xFF4FC3F7));
        c.drawCircle(o.translate(-7, -7), 6, p(0xFFFFFFFF));
      } else {
        box(o.dx, o.dy, 30, 48, 0xFFE5484D);
        box(o.dx, o.dy, 30, 14, 0xFFFFFFFF, 0);
      }
    }
    final x = w * car, y = h * 0.82;
    for (final dx in [-30.0, 30.0]) {
      box(x + dx, y - 30, 16, 30, 0xFF1B1B1F);
      box(x + dx, y + 30, 16, 30, 0xFF1B1B1F);
    }
    box(x, y, 54, 108, 0xFF2979FF, 22);
    box(x, y - 14, 38, 28, 0xFFBBDEFB);
    box(x, y + 10, 10, 90, 0xFFFFC93C, 3);
    box(x, y + 28, 36, 20, 0xFF1557C0);
  }

  @override
  bool shouldRepaint(_Road old) => true;
}
