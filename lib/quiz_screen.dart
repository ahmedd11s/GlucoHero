import 'dart:math';

import 'package:material_ui/material_ui.dart';

import 'quiz_bank.dart';

const Color _dark = Color(0xFF315F49);
const Color _okGreen = Color(0xFF3F8068);

class QuizResult {
  final int correct;
  final int total;
  final List<String> missedIds;
  final List<String> masteredIds;

  const QuizResult({
    required this.correct,
    required this.total,
    required this.missedIds,
    required this.masteredIds,
  });

  /// النجاح = 75% أو أكثر
  bool get passed => total > 0 && correct / total >= 0.75;
}

class _QuizItem {
  final QuizQuestion question;
  final List<int> order; // ترتيب عشوائي لعرض الإجابات
  _QuizItem(this.question, this.order);
}

class QuizScreen extends StatefulWidget {
  final int levelIndex;
  final String levelTitle;
  final List<String> missedIds;

  const QuizScreen({
    super.key,
    required this.levelIndex,
    required this.levelTitle,
    required this.missedIds,
  });

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  static const int questionsPerRound = 4;

  final Random _rng = Random();
  late final List<_QuizItem> items;

  int index = 0;
  int? pickedPosition;
  int correctCount = 0;
  bool finished = false;
  final List<String> missed = [];
  final List<String> mastered = [];

  @override
  void initState() {
    super.initState();
    final pool = List<QuizQuestion>.from(
      quizBank[widget.levelIndex] ?? const <QuizQuestion>[],
    );

    // الأسئلة التي أخطأ فيها الطفل سابقًا تظهر أولًا (مراجعة ذكية)
    final priority = pool
        .where((q) => widget.missedIds.contains(q.id))
        .toList()
      ..shuffle(_rng);
    final others = pool
        .where((q) => !widget.missedIds.contains(q.id))
        .toList()
      ..shuffle(_rng);

    final picked = [...priority, ...others].take(questionsPerRound).toList()
      ..shuffle(_rng);

    items = picked.map((q) {
      final order = List<int>.generate(q.answers.length, (i) => i)
        ..shuffle(_rng);
      return _QuizItem(q, order);
    }).toList();
  }

  void pick(int position) {
    if (pickedPosition != null) return;
    final item = items[index];
    final isRight = item.order[position] == item.question.correct;
    setState(() {
      pickedPosition = position;
      if (isRight) {
        correctCount++;
        mastered.add(item.question.id);
      } else {
        missed.add(item.question.id);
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
      }
    });
  }

  QuizResult get result => QuizResult(
    correct: correctCount,
    total: items.length,
    missedIds: List<String>.from(missed),
    masteredIds: List<String>.from(mastered),
  );

  Widget answerButton(_QuizItem item, int position) {
    final answered = pickedPosition != null;
    final isCorrectPosition = item.order[position] == item.question.correct;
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
            padding: const EdgeInsets.all(15),
            foregroundColor: _dark,
            backgroundColor: background,
            side: BorderSide(color: border, width: width),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
          onPressed: () => pick(position),
          child: Text(
            item.question.answers[item.order[position]],
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 16, height: 1.4),
          ),
        ),
      ),
    );
  }

  Widget buildQuestion() {
    final item = items[index];
    final q = item.question;
    final answered = pickedPosition != null;
    final correctPosition = item.order.indexOf(q.correct);
    final wasRight = answered && pickedPosition == correctPosition;

    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          'سؤال ${index + 1} من ${items.length}',
          style: const TextStyle(color: Colors.black54),
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: LinearProgressIndicator(
            value: (index + (answered ? 1 : 0)) / items.length,
            minHeight: 10,
            backgroundColor: const Color(0xFFE8EFE9),
            valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFF5B9B78)),
          ),
        ),
        const SizedBox(height: 22),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFE5EAE6)),
          ),
          child: Text(
            q.text,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: _dark,
              height: 1.5,
            ),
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
              '${wasRight ? '✅ أحسنت!' : '💡 تعلّم معي:'}\n${q.explanation}',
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
            child: Text(index + 1 >= items.length ? 'شوف نتيجتك' : 'التالي'),
          ),
        ],
      ],
    );
  }

  Widget buildFinished() {
    final r = result;
    final passed = r.passed;
    return ListView(
      padding: const EdgeInsets.all(24),
      children: [
        const SizedBox(height: 20),
        Text(
          passed ? '🏆' : '💪',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 76),
        ),
        const SizedBox(height: 14),
        Text(
          passed ? 'أحسنت يا بطل!' : 'اقتربت جدًا!',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 26,
            fontWeight: FontWeight.bold,
            color: _dark,
          ),
        ),
        const SizedBox(height: 10),
        Text(
          'أجبت صح على ${r.correct} من ${r.total}',
          textAlign: TextAlign.center,
          style: const TextStyle(fontSize: 18),
        ),
        const SizedBox(height: 8),
        Text(
          passed
              ? 'أنهيت هذه المرحلة بنجاح.'
              : 'راجع الشرح وحاول مرة أخرى، وستظهر لك الأسئلة التي تحتاج مراجعة أولًا.',
          textAlign: TextAlign.center,
          style: const TextStyle(color: Colors.black54, height: 1.5),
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
          onPressed: () => Navigator.pop(context, r),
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
          title: Text(
            widget.levelTitle,
            style: const TextStyle(color: _dark, fontWeight: FontWeight.bold),
          ),
        ),
        body: items.isEmpty
            ? const Center(child: Text('لا توجد أسئلة في هذه المرحلة حاليًا'))
            : (finished ? buildFinished() : buildQuestion()),
      ),
    );
  }
}
