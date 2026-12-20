import 'dart:math';

import 'package:material_ui/material_ui.dart';

const Color _dark = Color(0xFF315F49);
const Color _okGreen = Color(0xFF3F8068);

// ============================================================
// لعبة: بطل الهبوط والارتفاع
// الفكرة (مثل لعبة Re-Mission): اللعب يحاكي التصرف الصحيح في الواقع.
// لا توجد جرعات ولا أرقام علاجية. الهدف تعليم التصرف الآمن:
// "أخبر شخصًا بالغًا + اتبع خطة الطبيب".
// يجب أن يراجع الطبيب هذا المحتوى قبل النشر.
// ============================================================

class HeroScenario {
  final String id;
  final String emoji;
  final String story;

  /// 'low' | 'high' | 'neutral'
  final String state;
  final List<String> answers;
  final int correct;
  final String explanation;

  const HeroScenario({
    required this.id,
    required this.emoji,
    required this.story,
    required this.state,
    required this.answers,
    required this.correct,
    required this.explanation,
  });
}

const List<HeroScenario> heroScenarios = [
  HeroScenario(
    id: 'g1',
    emoji: '⚽',
    story:
        'كريم يلعب كرة القدم، وفجأة شعر برجفة وعرق وجوع شديد. ماذا يفعل البطل؟',
    state: 'low',
    answers: [
      'يتوقف ويخبر شخصًا بالغًا فورًا ويتبع خطته',
      'يكمل اللعب حتى تنتهي المباراة',
      'يجلس وحده دون أن يخبر أحدًا',
    ],
    correct: 0,
    explanation:
        'هذه علامات هبوط السكر. التصرف السريع مع مساعدة الكبار وخطة الطبيب هو الأمان.',
  ),
  HeroScenario(
    id: 'g2',
    emoji: '🥤',
    story:
        'سلمى عطشانة جدًا منذ الصباح وتذهب للحمام كثيرًا وتشعر بالتعب. ماذا تفعل؟',
    state: 'high',
    answers: [
      'تخبر ولي أمرها ليقيسوا السكر ويتصرفوا حسب الخطة',
      'تشرب عصيرًا محلى بكميات كبيرة',
      'تخفي الأمر حتى لا يقلق أحد',
    ],
    correct: 0,
    explanation:
        'العطش وكثرة التبول والتعب من علامات ارتفاع السكر. القياس وإخبار الكبار هما الخطوة الأولى.',
  ),
  HeroScenario(
    id: 'g3',
    emoji: '🏫',
    story:
        'آدم في الحصة ويشعر بدوخة وصداع وشحوب في وجهه. ماذا يفعل؟',
    state: 'low',
    answers: [
      'يرفع يده ويخبر المعلم أو ممرض المدرسة',
      'ينتظر حتى نهاية اليوم الدراسي',
      'يخرج إلى الملعب وحده',
    ],
    correct: 0,
    explanation:
        'لا تنتظر! المعلم أو الممرض يستطيعان مساعدتك بسرعة حسب خطتك الطبية.',
  ),
  HeroScenario(
    id: 'g4',
    emoji: '🧑‍🤝‍🧑',
    story:
        'صديقك المصاب بالسكري يرتجف ويتكلم بارتباك. ماذا تفعل أنت؟',
    state: 'low',
    answers: [
      'أنادي معلمًا أو شخصًا بالغًا فورًا',
      'أعطيه دواءً من حقيبتي',
      'أضحك وأتركه',
    ],
    correct: 0,
    explanation:
        'البطل الحقيقي يطلب المساعدة. لا تعطِ أي دواء أو طعام بنفسك، فالكبار يعرفون الخطة.',
  ),
  HeroScenario(
    id: 'g5',
    emoji: '🏅',
    story:
        'ريم ستشارك في سباق الجري بعد قليل. ما التصرف الأذكى قبل البدء؟',
    state: 'neutral',
    answers: [
      'تخبر المدرب وولي أمرها وتتبع خطتها',
      'تركض دون أن تخبر أحدًا',
      'تلغي السباق وتبقى حزينة',
    ],
    correct: 0,
    explanation:
        'الحركة قد تغيّر مستوى السكر. التخطيط مع الكبار يجعلك تلعب بأمان وتستمتع.',
  ),
  HeroScenario(
    id: 'g6',
    emoji: '🤒',
    story:
        'عمر عنده حرارة وقيء منذ الصباح. ماذا يفعل؟',
    state: 'high',
    answers: [
      'يخبر ولي أمره ويتواصلون مع الطبيب',
      'يخفي الأمر ويوقف علاجه بنفسه',
      'ينتظر يومين ليرى ماذا سيحدث',
    ],
    correct: 0,
    explanation:
        'أيام المرض تحتاج متابعة خاصة من الطبيب. لا توقف أي علاج بنفسك.',
  ),
  HeroScenario(
    id: 'g7',
    emoji: '😌',
    story:
        'ليلى شعرت بهبوط وعالجته حسب خطتها بمساعدة الكبار وبدأت تشعر بتحسن. ما التصرف الصحيح بعد ذلك؟',
    state: 'low',
    answers: [
      'تتبع الخطة في إعادة القياس وتخبر الكبار بما حدث',
      'تنسى الموضوع تمامًا',
      'تبدأ سباق جري فورًا',
    ],
    correct: 0,
    explanation:
        'بعد العلاج نتأكد أن السكر عاد لمستواه الآمن، ونخبر الكبار حتى يتابعوا معنا.',
  ),
  HeroScenario(
    id: 'g8',
    emoji: '🧼',
    story:
        'يوسف سيقيس سكره بالوخز، لكن يده عليها بقايا عصير. ماذا يفعل؟',
    state: 'neutral',
    answers: [
      'يغسل يديه ويجففهما أولًا',
      'يقيس فورًا',
      'يمسح يده في ملابسه ويقيس',
    ],
    correct: 0,
    explanation:
        'بقايا السكر على الإصبع قد تعطي قراءة مرتفعة خطأ. اليدان النظيفتان تعطيان قياسًا أدق.',
  ),
];

class HeroGameResult {
  final int correct;
  final int total;

  const HeroGameResult({required this.correct, required this.total});
}

class _GameItem {
  final HeroScenario scenario;
  final List<int> order;
  _GameItem(this.scenario, this.order);
}

class HeroGameScreen extends StatefulWidget {
  const HeroGameScreen({super.key});

  @override
  State<HeroGameScreen> createState() => _HeroGameScreenState();
}

class _HeroGameScreenState extends State<HeroGameScreen> {
  static const int roundSize = 6;

  final Random _rng = Random();
  late final List<_GameItem> items;

  int index = 0;
  int? pickedPosition;
  int correctCount = 0;
  bool finished = false;
  late double meterX;

  double _meterFor(String state) {
    switch (state) {
      case 'low':
        return -0.82;
      case 'high':
        return 0.82;
      default:
        return 0.0;
    }
  }

  @override
  void initState() {
    super.initState();
    final pool = List<HeroScenario>.from(heroScenarios)..shuffle(_rng);
    items = pool.take(roundSize).map((s) {
      final order = List<int>.generate(s.answers.length, (i) => i)
        ..shuffle(_rng);
      return _GameItem(s, order);
    }).toList();
    meterX = _meterFor(items.first.scenario.state);
  }

  void pick(int position) {
    if (pickedPosition != null) return;
    final item = items[index];
    final isRight = item.order[position] == item.scenario.correct;
    setState(() {
      pickedPosition = position;
      if (isRight) {
        correctCount++;
        meterX = 0.0; // يعود البطل إلى المنطقة الآمنة
      }
    });
  }

  void next() {
    setState(() {
      if (index + 1 >= items.length) {
        finished = true;
      } else {
        index++;
        pickedPosition = null;
        meterX = _meterFor(items[index].scenario.state);
      }
    });
  }

  String get face {
    if (meterX < -0.4) return '😟';
    if (meterX > 0.4) return '😓';
    return '😄';
  }

  Widget buildMeter() {
    // العداد دائمًا من اليسار لليمين: منخفض - مناسب - مرتفع
    return Directionality(
      textDirection: TextDirection.ltr,
      child: Column(
        children: [
          SizedBox(
            height: 40,
            child: Stack(
              alignment: Alignment.center,
              children: [
                Container(
                  height: 16,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(20),
                    gradient: const LinearGradient(
                      colors: [
                        Color(0xFF6FA8DC),
                        Color(0xFF7BC47F),
                        Color(0xFF7BC47F),
                        Color(0xFFF2A65A),
                      ],
                      stops: [0.0, 0.35, 0.65, 1.0],
                    ),
                  ),
                ),
                AnimatedAlign(
                  duration: const Duration(milliseconds: 600),
                  curve: Curves.easeInOut,
                  alignment: Alignment(meterX, 0),
                  child: Container(
                    width: 38,
                    height: 38,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: _dark, width: 3),
                    ),
                    child: Center(
                      child: Text(face, style: const TextStyle(fontSize: 19)),
                    ),
                  ),
                ),
              ],
            ),
          ),
          const Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text('منخفض', style: TextStyle(fontSize: 12, color: Colors.black54)),
              Text('المنطقة الآمنة', style: TextStyle(fontSize: 12, color: _dark)),
              Text('مرتفع', style: TextStyle(fontSize: 12, color: Colors.black54)),
            ],
          ),
        ],
      ),
    );
  }

  Widget answerButton(_GameItem item, int position) {
    final answered = pickedPosition != null;
    final isCorrectPosition = item.order[position] == item.scenario.correct;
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
            item.scenario.answers[item.order[position]],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 15, height: 1.4),
          ),
        ),
      ),
    );
  }

  Widget buildScenario() {
    final item = items[index];
    final s = item.scenario;
    final answered = pickedPosition != null;
    final correctPosition = item.order.indexOf(s.correct);
    final wasRight = answered && pickedPosition == correctPosition;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Text(
              'موقف ${index + 1} من ${items.length}',
              style: const TextStyle(color: Colors.black54),
            ),
            Text(
              '⭐ $correctCount',
              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
            ),
          ],
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.fromLTRB(16, 14, 16, 8),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5EAE6)),
          ),
          child: buildMeter(),
        ),
        const SizedBox(height: 18),
        Text(s.emoji, textAlign: TextAlign.center, style: const TextStyle(fontSize: 58)),
        const SizedBox(height: 8),
        Text(
          s.story,
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: _dark,
            height: 1.6,
          ),
        ),
        const SizedBox(height: 16),
        for (int position = 0; position < item.order.length; position++)
          answerButton(item, position),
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
              '${wasRight ? '✅ تصرف بطل!' : '💡 تعلّم معي:'}\n${s.explanation}',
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
            child: Text(index + 1 >= items.length ? 'شوف نتيجتك' : 'الموقف التالي'),
          ),
        ],
        const SizedBox(height: 18),
        const Text(
          'لعبة تعليمية. اتبع دائمًا خطة طبيبك.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 12, color: Colors.grey),
        ),
      ],
    );
  }

  Widget buildFinished() {
    final ratio = correctCount / items.length;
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
          'انتهت المهمة يا بطل!',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 26, fontWeight: FontWeight.bold, color: _dark),
        ),
        const SizedBox(height: 10),
        Text(
          'تصرفت بشكل صحيح في $correctCount من ${items.length} مواقف',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18),
        ),
        const SizedBox(height: 28),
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
            HeroGameResult(correct: correctCount, total: items.length),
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
            'بطل الهبوط والارتفاع',
            style: TextStyle(color: _dark, fontWeight: FontWeight.bold),
          ),
        ),
        body: finished ? buildFinished() : buildScenario(),
      ),
    );
  }
}
