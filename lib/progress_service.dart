import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'quiz_bank.dart';

/// تقدم الطفل. يتخزن في: users/{uid}/progress/main
class ChildProgress {
  int points;
  int completedLevels;
  int streak;
  String lastActiveDate;
  String tasksDate;
  List<int> tasks;
  int bestGameScore;
  String gameRewardDate;
  int bestCarbScore;
  String carbRewardDate;
  List<String> missedQuestionIds;

  /// false لو فشل تحميل التقدم، فلا نكتب فوق بيانات قد تكون موجودة.
  bool canSave;

  ChildProgress({
    this.points = 0,
    this.completedLevels = 0,
    this.streak = 0,
    this.lastActiveDate = '',
    this.tasksDate = '',
    List<int>? tasks,
    this.bestGameScore = 0,
    this.gameRewardDate = '',
    this.bestCarbScore = 0,
    this.carbRewardDate = '',
    List<String>? missedQuestionIds,
    this.canSave = true,
  }) : tasks = tasks ?? <int>[],
       missedQuestionIds = missedQuestionIds ?? <String>[];

  factory ChildProgress.fromMap(Map<String, dynamic> m) {
    int asInt(Object? v) => v is num ? v.toInt() : 0;
    return ChildProgress(
      points: asInt(m['points']),
      completedLevels: asInt(m['completedLevels']),
      streak: asInt(m['streak']),
      lastActiveDate: (m['lastActiveDate'] as String?) ?? '',
      tasksDate: (m['tasksDate'] as String?) ?? '',
      tasks: ((m['tasks'] as List?) ?? const []).map(asInt).toList(),
      bestGameScore: asInt(m['bestGameScore']),
      gameRewardDate: (m['gameRewardDate'] as String?) ?? '',
      bestCarbScore: asInt(m['bestCarbScore']),
      carbRewardDate: (m['carbRewardDate'] as String?) ?? '',
      missedQuestionIds: ((m['missedQuestionIds'] as List?) ?? const [])
          .map((e) => e.toString())
          .toList(),
    );
  }

  Map<String, dynamic> toMap() => {
    'points': points,
    'completedLevels': completedLevels,
    'streak': streak,
    'lastActiveDate': lastActiveDate,
    'tasksDate': tasksDate,
    'tasks': tasks,
    'bestGameScore': bestGameScore,
    'gameRewardDate': gameRewardDate,
    'bestCarbScore': bestCarbScore,
    'carbRewardDate': carbRewardDate,
    'missedQuestionIds': missedQuestionIds,
    'updatedAt': FieldValue.serverTimestamp(),
  };
}

class ProgressService {
  static String _dateString(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  static String get today => _dateString(DateTime.now());

  static String get yesterday =>
      _dateString(DateTime.now().subtract(const Duration(days: 1)));

  static DocumentReference<Map<String, dynamic>>? _ref([String? uid]) {
    final id = uid ?? FirebaseAuth.instance.currentUser?.uid;
    if (id == null) return null;
    return FirebaseFirestore.instance
        .collection('users')
        .doc(id)
        .collection('progress')
        .doc('main');
  }

  /// يحمّل التقدم، وينقل التقدم القديم من الجهاز لو أول مرة،
  /// ثم يحدّث المهام اليومية وسلسلة الأيام.
  static Future<ChildProgress> load(String childName) async {
    final ref = _ref();
    if (ref == null) return ChildProgress(canSave: false);

    ChildProgress p;
    try {
      final snap = await ref.get();
      final data = snap.data();
      if (snap.exists && data != null) {
        p = ChildProgress.fromMap(data);
      } else {
        p = await _fromLegacyDevice(childName);
      }
    } catch (_) {
      return ChildProgress(canSave: false);
    }

    p.completedLevels = p.completedLevels.clamp(0, levelsMeta.length);

    final t = today;
    if (p.tasksDate != t) {
      p.tasksDate = t;
      p.tasks = <int>[];
    }
    if (p.lastActiveDate != t) {
      p.streak = p.lastActiveDate == yesterday ? p.streak + 1 : 1;
      p.lastActiveDate = t;
    }

    save(p);
    return p;
  }

  /// لا ننتظر رد السيرفر (حتى لا يتجمد التطبيق بدون إنترنت).
  /// Firestore يحتفظ بالكتابة ويرسلها عند عودة الاتصال.
  static void save(ChildProgress p) {
    if (!p.canSave) return;
    final ref = _ref();
    if (ref == null) return;
    ref.set(p.toMap(), SetOptions(merge: true)).catchError((_) {});
  }

  static Future<ChildProgress> _fromLegacyDevice(String name) async {
    final p = ChildProgress();
    try {
      final prefs = await SharedPreferences.getInstance();
      final clean = name.trim().toLowerCase().replaceAll(
        RegExp(r'[^a-z0-9\u0600-\u06FF]'),
        '_',
      );
      final key = 'sekrito_$clean';
      p.points = (prefs.getInt('${key}_points') ?? 0).clamp(0, 5000);
      p.completedLevels = (prefs.getInt('${key}_levels') ?? 0).clamp(
        0,
        levelsMeta.length,
      );
    } catch (_) {}
    return p;
  }

  /// لولي الأمر: قراءة تقدم طفل مرتبط به.
  static Future<ChildProgress?> fetchFor(String childUid) async {
    final ref = _ref(childUid);
    if (ref == null) return null;
    try {
      final snap = await ref.get();
      final data = snap.data();
      if (!snap.exists || data == null) return null;
      return ChildProgress.fromMap(data);
    } catch (_) {
      return null;
    }
  }
}

/// ملخص تقدم الطفل يظهر في لوحة ولي الأمر.
class ChildProgressSummary extends StatelessWidget {
  final String childUid;

  const ChildProgressSummary({super.key, required this.childUid});

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<ChildProgress?>(
      future: ProgressService.fetchFor(childUid),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Text('جارٍ تحميل التقدم...');
        }
        final p = snap.data;
        if (p == null) return const Text('لم يبدأ الرحلة بعد');
        return Text(
          '⭐ ${p.points} نقطة  •  🗺️ ${p.completedLevels}/${levelsMeta.length} مراحل  •  🔥 ${p.streak} يوم',
        );
      },
    );
  }
}
