import 'dart:math';

import 'package:material_ui/material_ui.dart';

const Color _dark = Color(0xFF315F49);
const Color _okGreen = Color(0xFF3F8068);

// ============================================================
// لعبة: طبق سكريتو (الكربوهيدرات والطبق المتوازن)
// الجزء 1: صنّف الأطعمة (فيها كربوهيدرات / قليل أو بدون)
// الجزء 2: اختر الطبق المتوازن (نصف خضار، ربع بروتين، ربع نشويات)
// لا توجد جرامات ولا جرعات. الكمية المناسبة لكل طفل يحددها
// الطبيب وأخصائي التغذية. يجب مراجعة المحتوى طبيًا قبل النشر.
// ============================================================

class _Food {
  final String emoji;
  final String name;
  final bool hasCarbs;
  final String note;

  const _Food(this.emoji, this.name, this.hasCarbs, this.note);
}

const List<_Food> _foods = [
  // فيها كربوهيدرات
  _Food('🍚', 'الأرز', true, 'الأرز من النشويات، وفيه كربوهيدرات كثيرة.'),
  _Food('🍞', 'الخبز', true, 'الخبز من النشويات، وفيه كربوهيدرات.'),
  _Food('🍝', 'المكرونة', true, 'المكرونة من النشويات، وفيها كربوهيدرات.'),
  _Food('🥔', 'البطاطس', true, 'البطاطس من النشويات، حتى لو كانت مسلوقة.'),
  _Food('🍌', 'الموز', true, 'الفاكهة فيها سكر طبيعي، فهي تحتوي على كربوهيدرات.'),
  _Food('🍎', 'التفاح', true, 'الفاكهة فيها سكر طبيعي، فهي تحتوي على كربوهيدرات.'),
  _Food(
    '🥛',
    'الحليب',
    true,
    'الحليب فيه سكر طبيعي اسمه اللاكتوز، فهو يحتوي على كربوهيدرات.',
  ),
  _Food(
    '🧃',
    'عصير البرتقال',
    true,
    'العصير كربوهيدرات تدخل الدم بسرعة. ويستخدمه الكبار أحيانًا لعلاج الهبوط فقط، حسب خطة الطبيب.',
  ),
  _Food('🌽', 'الذرة', true, 'الذرة من النشويات، وفيها كربوهيدرات.'),
  _Food('🍪', 'البسكويت', true, 'الحلويات والبسكويت فيها دقيق وسكر، أي كربوهيدرات.'),

  // قليلة أو بدون كربوهيدرات
  _Food('🥚', 'البيض', false, 'البيض بروتين ودهون، وكربوهيدراته قليلة جدًا.'),
  _Food('🍗', 'الدجاج', false, 'الدجاج بروتين، وتقريبًا بدون كربوهيدرات.'),
  _Food('🐟', 'السمك', false, 'السمك بروتين، وتقريبًا بدون كربوهيدرات.'),
  _Food('🥩', 'اللحم', false, 'اللحم بروتين، وتقريبًا بدون كربوهيدرات.'),
  _Food('🥒', 'الخيار', false, 'الخضروات غير النشوية كربوهيدراتها قليلة.'),
  _Food('🥬', 'الخس', false, 'الخضروات الورقية كربوهيدراتها قليلة.'),
  _Food('🥦', 'البروكلي', false, 'الخضروات غير النشوية كربوهيدراتها قليلة.'),
  _Food('🧀', 'الجبنة', false, 'الجبن بروتين ودهون، وكربوهيدراته قليلة.'),
];

class _PlateScenario {
  final String prompt;
  final List<String> options;
  final int correct;
  final String explanation;

  const _PlateScenario(this.prompt, this.options, this.correct, this.explanation);
}

const String _plateRule =
    'الطبق المتوازن: نصفه خضار، وربعه بروتين، وربعه نشويات. والكمية المناسبة لك يحددها طبيبك وأخصائي التغذية.';

const List<_PlateScenario> _plates = [
  _PlateScenario('أي طبق غداء هو الأقرب للطبق المتوازن؟', [
    '🍚🍝🍞\nطبق كله أرز ومكرونة وخبز',
    '🥗🥒 نصف الطبق خضار\n🍗 ربع بروتين\n🍚 ربع أرز',
    '🍟🥤\nبطاطس مقلية ومشروب غازي',
  ], 1, _plateRule),
  _PlateScenario('أي طبق هو الأقرب للطبق المتوازن؟', [
    '🍗🍗🍗\nدجاج فقط',
    '🥦🥗 نصف الطبق خضار\n🐟 ربع سمك\n🍞 ربع خبز',
    '🍞🍝🍚\nخبز ومكرونة وأرز معًا',
  ], 1, _plateRule),
  _PlateScenario('أي فطار فيه توازن بين الخضار والبروتين والنشويات؟', [
    '🍌🍞🧃\nموز وخبز وعصير',
    '🥚 بيض\n🥒🍅 خيار وطماطم\n🍞 رغيف صغير',
    '🍪🍫🥤\nبسكويت وشوكولاتة ومشروب غازي',
  ], 1, _plateRule),
];

class CarbGameResult {
  final int correct;
  final int total;

  const CarbGameResult({required this.correct, required this.total});
}

class _Step {
  final String section;
  final String emoji;
  final String prompt;
  final List<String> options;
  final List<int> order;
  final int correct;
  final String explanation;

  const _Step({
    required this.section,
    required this.emoji,
    required this.prompt,
    required this.options,
    required this.order,
    required this.correct,
    required this.explanation,
  });
}

class CarbGameScreen extends StatefulWidget {
  const CarbGameScreen({super.key});

  @override
  State<CarbGameScreen> createState() => _CarbGameScreenState();
}

class _CarbGameScreenState extends State<CarbGameScreen> {
  final Random _rng = Random();
  late final List<_Step> steps;

  int index = 0;
  int? pickedPosition;
  int correctCount = 0;
  bool finished = false;

  @override
  void initState() {
    super.initState();

    final withCarbs = _foods.where((f) => f.hasCarbs).toList()..shuffle(_rng);
    final withoutCarbs = _foods.where((f) => !f.hasCarbs).toList()
      ..shuffle(_rng);
    final pickedFoods = [...withCarbs.take(4), ...withoutCarbs.take(4)]
      ..shuffle(_rng);

    final plateList = List<_PlateScenario>.from(_plates)..shuffle(_rng);

    steps = [
      for (final f in pickedFoods)
        _Step(
          section: 'الجزء 1: صنّف الطعام',
          emoji: f.emoji,
          prompt: 'هل ${f.name} فيه كربوهيدرات؟',
          options: const ['نعم، فيه كربوهيدرات', 'لا، قليل أو بدون'],
          order: const [0, 1],
          correct: f.hasCarbs ? 0 : 1,
          explanation: f.note,
        ),
      for (final p in plateList)
        _Step(
          section: 'الجزء 2: ابنِ طبقك',
          emoji: '🍽️',
          prompt: p.prompt,
          options: p.options,
          order: List<int>.generate(p.options.length, (i) => i)
            ..shuffle(_rng),
          correct: p.correct,
          explanation: p.explanation,
        ),
    ];
  }

  void pick(int position) {
    if (pickedPosition != null) return;
    final step = steps[index];
    final isRight = step.order[position] == step.correct;
    setState(() {
      pickedPosition = position;
      if (isRight) correctCount++;
    });
  }

  void next() {
    setState(() {
      if (index + 1 >= steps.length) {
        finished = true;
      } else {
        index++;
        pickedPosition = null;
      }
    });
  }

  Widget answerButton(_Step step, int position) {
    final answered = pickedPosition != null;
    final isCorrectPosition = step.order[position] == step.correct;
    final isPicked = pickedPosition == position;

    Color background = Colors.white;
    Color border = _okGreen.withValues(alpha: 0.4);
    double width = 1;

    if (answered && isCorrectPosition) {
      background = const Color(0xFFE4F1E7);
      border = _okGreen;
      width = 2;
    } else if (answered && isPicked) {
      background = const Color(0xFFFDECEA);
      border = const Color(0xFFD9776B);
      width = 2;
    }

    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: SizedBox(
        width: double.infinity,
        child: OutlinedButton(
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.all(14),
            foregroundColor: _dark,
            backgroundColor: background,
            side: BorderSide(color: border, width: width),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () => pick(position),
          child: Text(
            step.options[step.order[position]],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, height: 1.5),
          ),
        ),
      ),
    );
  }

  Widget buildStep() {
    final step = steps[index];
    final answered = pickedPosition != null;
    final correctPosition = step.order.indexOf(step.correct);
    final wasRight = answered && pickedPosition == correctPosition;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              step.section,
              style: const TextStyle(
                color: _dark,
                fontWeight: FontWeight.bold,
              ),
            ),
            Text(
              '⭐ $correctCount',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: (index + (answered ? 1 : 0)) / steps.length,
            minHeight: 10,
            backgroundColor: const Color(0xFFE8EFE9),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5B9B78)),
          ),
        ),
        const SizedBox(height: 20),
        Text(
          step.emoji,
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 68),
        ),
        const SizedBox(height: 8),
        Text(
          step.prompt,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 21,
            fontWeight: FontWeight.bold,
            color: _dark,
            height: 1.5,
          ),
        ),
        const SizedBox(height: 18),
        for (int position = 0; position < step.order.length; position++)
          answerButton(step, position),
        if (answered) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.all(15),
            decoration: BoxDecoration(
              color: wasRight
                  ? const Color(0xFFE4F1E7)
                  : const Color(0xFFFFF4DD),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Text(
              '${wasRight ? '✅ أحسنت!' : '💡 تعلّم معي:'}\n${step.explanation}',
              style: const TextStyle(fontSize: 15, height: 1.6),
            ),
          ),
          const SizedBox(height: 14),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: _okGreen,
              foregroundColor: Colors.white,
              minimumSize: const Size(double.infinity, 54),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(15),
              ),
            ),
            onPressed: next,
            child: Text(index + 1 >= steps.length ? 'شوف نتيجتك' : 'التالي'),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'لعبة تعليمية. اتبع دائمًا خطة طبيبك وأخصائي التغذية.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget buildFinished() {
    final ratio = correctCount / steps.length;
    final stars = ratio >= 0.85 ? 3 : (ratio >= 0.6 ? 2 : 1);
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Text(
          List.filled(stars, '⭐').join(' '),
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 52),
        ),
        const SizedBox(height: 14),
        const Text(
          'أنت خبير الطبق المتوازن!',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 25,
            fontWeight: FontWeight.bold,
            color: _dark,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'أجبت صح على $correctCount من ${steps.length}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18),
        ),
        const SizedBox(height: 16),
        Container(
          padding: const EdgeInsets.all(15),
          decoration: BoxDecoration(
            color: const Color(0xFFE4F1E7),
            borderRadius: BorderRadius.circular(16),
          ),
          child: const Text(
            '🍽️ تذكّر: نصف الطبق خضار، وربعه بروتين، وربعه نشويات. والكمية المناسبة لك يحددها طبيبك وأخصائي التغذية.',
            style: TextStyle(fontSize: 15, height: 1.6),
          ),
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          style: ElevatedButton.styleFrom(
            backgroundColor: _okGreen,
            foregroundColor: Colors.white,
            minimumSize: const Size(double.infinity, 54),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(15),
            ),
          ),
          onPressed: () => Navigator.pop(
            context,
            CarbGameResult(correct: correctCount, total: steps.length),
          ),
          child: const Text('رجوع إلى الخريطة'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Scaffold(
        backgroundColor: const Color(0xFFF3F8F3),
        appBar: AppBar(
          backgroundColor: const Color(0xFFF3F8F3),
          elevation: 0,
          title: const Text(
            'طبق سكريتو',
            style: TextStyle(color: _dark, fontWeight: FontWeight.bold),
          ),
        ),
        body: finished ? buildFinished() : buildStep(),
      ),
    );
  }
}
