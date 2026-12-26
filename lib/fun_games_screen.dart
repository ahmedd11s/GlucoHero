import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'kids_games.dart';
import 'progress_service.dart';

const _dark = Color(0xFF315F49);
const _green = Color(0xFF3F8068);

Widget _page(String title, Widget body) => Scaffold(
  appBar: AppBar(title: Text(title)),
  body: SafeArea(child: body),
);

/// يضيف نقاط اللعبة (بحد أقصى 20 للمرة) إلى تقدم الطفل.
Future<void> _reward(int points) async {
  if (points <= 0) return;
  final progress = await ProgressService.load('');
  progress.points += min(points, 20);
  ProgressService.save(progress);
}

class FunGamesScreen extends StatelessWidget {
  const FunGamesScreen({super.key});

  @override
  Widget build(BuildContext context) {
    Widget item(String emoji, String title, String sub, Widget game) => Card(
      margin: const EdgeInsets.only(bottom: 14),
      child: ListTile(
        contentPadding: const EdgeInsets.all(16),
        leading: Text(emoji, style: const TextStyle(fontSize: 46)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
        subtitle: Text(sub),
        onTap: () => Navigator.push(
          context,
          MaterialPageRoute(builder: (_) => game),
        ),
      ),
    );

    // الألعاب حسب اختيار الطفل عند التسجيل.
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return _page(
      'ملعب سكريتو',
      FutureBuilder(
        future: FirebaseFirestore.instance.collection('users').doc(uid).get(),
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return const Center(child: CircularProgressIndicator());
          }
          final data = snap.data?.data();
          final girl = data?['gender'] == 'girl' ||
              '${data?['avatar']}'.contains('girl');
          return ListView(
            padding: const EdgeInsets.all(18),
            children: [
              if (girl) ...[
                item('👩‍🍳', 'مطبخ سكريتو', 'اطبخي أكلات صحية',
                    const KitchenGame()),
                item('👗', 'عروستي', 'لبّسيها واختاري الألوان',
                    const DollGame()),
              ] else ...[
                item('🏎️', 'سباق الأبطال', 'اسحب العربية واجمع المية',
                    const RacingGame()),
                item('⚽', 'ضربات الجزاء', 'جاوب صح وسدد على المرمى',
                    const PenaltyGame()),
              ],
              item('➕', 'لعبة الحساب', 'جمع وطرح واكسب نقاط',
                  const MathGame()),
            ],
          );
        },
      ),
    );
  }
}

// ---------------- لعبة الحساب ----------------
class MathGame extends StatefulWidget {
  const MathGame({super.key});
  @override
  State<MathGame> createState() => _MathGameState();
}

class _MathGameState extends State<MathGame> {
  static const total = 5;
  final _rng = Random();
  int round = 0, right = 0, a = 0, b = 0;
  bool plus = true;
  List<int> choices = [];
  String words = 'يلا نحسب!';

  int get answer => plus ? a + b : a - b;

  @override
  void initState() {
    super.initState();
    ask();
  }

  void ask() {
    a = _rng.nextInt(10) + 5;
    b = _rng.nextInt(5) + 1;
    plus = _rng.nextBool();
    choices = [answer, answer + 1, answer - 1]..shuffle(_rng);
  }

  void pick(int value) {
    setState(() {
      if (value == answer) {
        right++;
        words = 'برافو! 🎉';
      } else {
        words = 'الإجابة $answer، حاول في اللي بعده';
      }
      round++;
      if (round < total) {
        ask();
      } else {
        _reward(right * 2);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return _page(
      'لعبة الحساب',
      Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(words, style: const TextStyle(fontSize: 20)),
            const SizedBox(height: 24),
            if (round < total) ...[
              Text(
                '$a ${plus ? '+' : '-'} $b = ؟',
                textDirection: TextDirection.ltr,
                style: const TextStyle(fontSize: 48, color: _dark),
              ),
              const SizedBox(height: 24),
              Wrap(
                spacing: 12,
                children: [
                  for (final c in choices)
                    FilledButton(
                      onPressed: () => pick(c),
                      child: Text('$c', style: const TextStyle(fontSize: 26)),
                    ),
                ],
              ),
            ] else ...[
              Text(
                '🏆 $right من $total (+${right * 2} نقطة)',
                style: const TextStyle(fontSize: 26),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => setState(() {
                  round = 0;
                  right = 0;
                  ask();
                }),
                child: const Text('العب تاني'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

// ---------------- سباق العربيات ----------------
class CarGame extends StatefulWidget {
  const CarGame({super.key});
  @override
  State<CarGame> createState() => _CarGameState();
}

class _Item {
  _Item(this.lane, this.emoji, this.good);
  final int lane;
  final String emoji;
  final bool good;
  double y = -1.1;
}

class _CarGameState extends State<CarGame> {
  final _rng = Random();
  final _items = <_Item>[];
  Timer? _timer;
  int lane = 1, score = 0, lives = 3, ticks = 0;

  @override
  void initState() {
    super.initState();
    start();
  }

  void start() {
    _timer?.cancel();
    _items.clear();
    lane = 1;
    score = 0;
    lives = 3;
    ticks = 0;
    _timer = Timer.periodic(const Duration(milliseconds: 40), (_) => tick());
  }

  void tick() {
    setState(() {
      ticks++;
      // السرعة تزيد تدريجيًا مع النقاط.
      final speed = 0.025 + min(score, 30) * 0.0008;
      for (final i in _items) {
        i.y += speed;
      }
      _items.removeWhere((i) {
        if (i.lane == lane && i.y > 0.65 && i.y < 0.95) {
          i.good ? score++ : lives--;
          return true;
        }
        return i.y > 1.2;
      });
      if (ticks % 28 == 0) {
        final good = _rng.nextBool();
        final list = good ? ['💧', '🥦', '🥒', '👟'] : ['🥤', '🍭', '🧁'];
        _items.add(
          _Item(_rng.nextInt(3), list[_rng.nextInt(list.length)], good),
        );
      }
      if (lives <= 0) {
        _timer?.cancel();
        _reward(score ~/ 2);
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void move(int d) => setState(() => lane = (lane + d).clamp(0, 2));

  double x(int l) => (l - 1) * 0.7;

  @override
  Widget build(BuildContext context) {
    return _page(
      'سباق سكريتو',
      Column(
        children: [
          Text('⭐ $score    ${'❤️' * max(lives, 0)}',
              style: const TextStyle(fontSize: 22)),
          Expanded(
            child: Container(
              margin: const EdgeInsets.all(12),
              clipBehavior: Clip.hardEdge,
              decoration: BoxDecoration(
                color: const Color(0xFF55605A),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Stack(
                children: [
                  for (final i in _items)
                    Align(
                      alignment: Alignment(x(i.lane), i.y),
                      child: Text(i.emoji, style: const TextStyle(fontSize: 40)),
                    ),
                  Align(
                    alignment: Alignment(x(lane), 0.82),
                    child: const RotatedBox(
                      quarterTurns: 1,
                      child: Text('🏎️', style: TextStyle(fontSize: 56)),
                    ),
                  ),
                  if (lives <= 0)
                    Center(
                      child: ElevatedButton(
                        onPressed: () => setState(start),
                        child: Text('جمعت $score! العب تاني'),
                      ),
                    ),
                ],
              ),
            ),
          ),
          Row(
            textDirection: TextDirection.ltr,
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              IconButton.filled(
                iconSize: 44,
                onPressed: () => move(-1),
                icon: const Icon(Icons.keyboard_arrow_left),
              ),
              IconButton.filled(
                iconSize: 44,
                onPressed: () => move(1),
                icon: const Icon(Icons.keyboard_arrow_right),
              ),
            ],
          ),
          const SizedBox(height: 12),
        ],
      ),
    );
  }
}

// ---------------- ضربات الجزاء ----------------
class PenaltyGame extends StatefulWidget {
  const PenaltyGame({super.key});
  @override
  State<PenaltyGame> createState() => _PenaltyGameState();
}

// (السؤال، هل الإجابة "صح"؟)
const _facts = [
  ('الماء اختيار ممتاز وأنا بلعب رياضة', true),
  ('لو حسيت برجفة ودوخة أكمل اللعب ومقولش لحد', false),
  ('السكري بينتقل بالعدوى', false),
  ('أقول للمدرب إن عندي سكري قبل التمرين', true),
  ('أقدر ألعب رياضة وأنا متبع خطة الطبيب', true),
  ('أغير علاجي من نفسي من غير ما أسأل الطبيب', false),
];

class _PenaltyGameState extends State<PenaltyGame> {
  final _rng = Random();
  final _questions = [..._facts]..shuffle();
  int index = 0, goals = 0;
  bool? answeredRight;
  int? shot;
  int keeper = 1;

  void answer(bool value) =>
      setState(() => answeredRight = value == _questions[index].$2);

  void shoot(int corner) {
    setState(() {
      shot = corner;
      // الإجابة الصح: الحارس يروح ناحية تانية دايمًا.
      keeper = answeredRight!
          ? (corner + 1 + _rng.nextInt(2)) % 3
          : corner;
      if (answeredRight!) goals++;
    });
  }

  void next() => setState(() {
    if (index + 1 == _questions.length) _reward(goals * 2);
    index++;
    answeredRight = null;
    shot = null;
    keeper = 1;
  });

  @override
  Widget build(BuildContext context) {
    if (index >= _questions.length) {
      return _page(
        'ضربات الجزاء',
        Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text('🏆', style: TextStyle(fontSize: 90)),
              Text('سجلت $goals من ${_questions.length} أهداف',
                  style: const TextStyle(fontSize: 22)),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: () => setState(() {
                  index = 0;
                  goals = 0;
                  _questions.shuffle();
                }),
                child: const Text('العب تاني'),
              ),
            ],
          ),
        ),
      );
    }

    double x(int c) => (c - 1) * 0.75;
    const move = Duration(milliseconds: 400);

    return _page(
      'ضربات الجزاء',
      ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text('⚽ أهدافك: $goals', style: const TextStyle(fontSize: 20)),
          const SizedBox(height: 10),
          Container(
            height: 240,
            decoration: BoxDecoration(
              color: const Color(0xFF6BAF78),
              border: Border.all(color: Colors.white, width: 6),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Stack(
              children: [
                AnimatedAlign(
                  duration: move,
                  alignment: Alignment(x(keeper), -0.6),
                  child: const Text('🧤', style: TextStyle(fontSize: 52)),
                ),
                AnimatedAlign(
                  duration: move,
                  alignment: shot == null
                      ? const Alignment(0, 0.9)
                      : Alignment(x(shot!), -0.6),
                  child: const Text('⚽', style: TextStyle(fontSize: 38)),
                ),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _questions[index].$1,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _dark,
            ),
          ),
          const SizedBox(height: 14),
          if (answeredRight == null)
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                FilledButton(
                  onPressed: () => answer(true),
                  child: const Text('صح ✅'),
                ),
                FilledButton(
                  onPressed: () => answer(false),
                  child: const Text('غلط ❌'),
                ),
              ],
            )
          else if (shot == null) ...[
            Text(
              answeredRight!
                  ? 'إجابة صح! اختار ناحية التسديد'
                  : 'إجابة مش صح، الحارس صاحي! جرب تسدد',
              textAlign: TextAlign.center,
            ),
            Row(
              textDirection: TextDirection.ltr,
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final (i, label) in ['شمال', 'نص', 'يمين'].indexed)
                  OutlinedButton(
                    onPressed: () => shoot(i),
                    child: Text(label),
                  ),
              ],
            ),
          ] else ...[
            Text(
              answeredRight! ? 'جووووول 🎉' : 'الحارس صدها 💪',
              textAlign: TextAlign.center,
              style: const TextStyle(fontSize: 24, color: _green),
            ),
            Text(
              'الإجابة الصحيحة: ${_questions[index].$2 ? 'صح' : 'غلط'}',
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 10),
            ElevatedButton(onPressed: next, child: const Text('التالي')),
          ],
        ],
      ),
    );
  }
}
