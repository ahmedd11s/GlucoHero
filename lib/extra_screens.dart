import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

/// خلفية سكريتو: سماء نعناعية ونجوم وتلال.
class _Sky extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(
      Offset.zero & s,
      Paint()
        ..shader = const LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFD9F3E4), Color(0xFFFFFBEF)],
        ).createShader(Offset.zero & s),
    );
    void dot(double x, double y, double r, int c) => canvas.drawCircle(
      Offset(s.width * x, s.height * y),
      r,
      Paint()..color = Color(c),
    );
    dot(0.95, 0.05, 90, 0x55FFD75E);
    dot(0.05, 0.3, 45, 0x336BC48A);
    dot(0.2, 0.08, 5, 0xAAFFC93C);
    dot(0.75, 0.2, 4, 0xAAFFC93C);
    dot(0.9, 0.55, 30, 0x2259B7D9);
    void hill(double top, int color) {
      final path = Path()
        ..moveTo(0, s.height * top)
        ..quadraticBezierTo(s.width * 0.3, s.height * (top - 0.08),
            s.width * 0.6, s.height * top)
        ..quadraticBezierTo(s.width * 0.85, s.height * (top + 0.05),
            s.width, s.height * (top - 0.03))
        ..lineTo(s.width, s.height)
        ..lineTo(0, s.height)
        ..close();
      canvas.drawPath(path, Paint()..color = Color(color));
    }

    hill(0.88, 0x556BC48A);
    hill(0.93, 0x883F9D6B);
  }

  @override
  bool shouldRepaint(_Sky oldDelegate) => false;
}

/// يرسم الخلفية خلف كل صفحة.
class SkyTransitions extends PageTransitionsBuilder {
  const SkyTransitions();

  @override
  Widget buildTransitions<T>(PageRoute<T> route, BuildContext context,
      Animation<double> animation, Animation<double> secondary, Widget child) {
    return FadeTransition(
      opacity: animation,
      child: CustomPaint(painter: _Sky(), child: child),
    );
  }
}

Future<void> _addText(BuildContext context, String title,
    Future<void> Function(String) save) async {
  var text = '';
  final ok = await showDialog<bool>(
    context: context,
    builder: (dialog) => AlertDialog(
      title: Text(title),
      content: TextField(maxLength: 500, onChanged: (v) => text = v),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(dialog, true),
          child: const Text('حفظ'),
        ),
      ],
    ),
  );
  if (ok != true || text.trim().isEmpty) return;
  try {
    await save(text.trim());
  } catch (_) {
    if (!context.mounted) return;
    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('تعذر الحفظ')));
  }
}

Widget _list(Query<Map<String, dynamic>> query, String empty) =>
    StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: query.snapshots(),
      builder: (context, snap) {
        if (snap.hasError) return const Center(child: Text('تعذر التحميل'));
        if (!snap.hasData) {
          return const Center(child: CircularProgressIndicator());
        }
        if (snap.data!.docs.isEmpty) return Center(child: Text(empty));
        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            for (final d in snap.data!.docs)
              Card(
                child: ListTile(
                  title: Text('${d.data()['text']}'),
                  subtitle: Text(
                    (d.data()['createdAt'] as Timestamp?)
                            ?.toDate()
                            .toString()
                            .substring(0, 16) ??
                        '',
                  ),
                ),
              ),
          ],
        );
      },
    );

/// ولي الأمر يسجل قراءات السكر كما هي، بدون أي تفسير طبي.
class ReadingsScreen extends StatelessWidget {
  final String childUid;
  const ReadingsScreen({super.key, required this.childUid});

  @override
  Widget build(BuildContext context) {
    final ref = FirebaseFirestore.instance
        .collection('users')
        .doc(childUid)
        .collection('readings');
    return Scaffold(
      appBar: AppBar(title: const Text('سجل القراءات')),
      body: _list(
        ref.orderBy('createdAt', descending: true).limit(100),
        'لا توجد قراءات بعد',
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _addText(
          context,
          'القراءة ووقتها (مثال: 120 قبل الفطار)',
          (t) => ref.add({'text': t, 'createdAt': Timestamp.now()}),
        ),
        label: const Text('إضافة قراءة'),
      ),
    );
  }
}

/// نصائح يكتبها الأخصائيون المعتمدون ويقرأها الجميع.
class GuidanceScreen extends StatelessWidget {
  const GuidanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final db = FirebaseFirestore.instance;
    final uid = FirebaseAuth.instance.currentUser?.uid;
    final ref = db.collection('guidance');
    return Scaffold(
      appBar: AppBar(title: const Text('نصائح الأخصائيين')),
      body: _list(
        ref.orderBy('createdAt', descending: true).limit(50),
        'لا توجد نصائح بعد',
      ),
      floatingActionButton: FutureBuilder(
        future: db.collection('users').doc(uid).get(),
        builder: (context, snap) {
          final data = snap.data?.data();
          final allowed = data?['status'] == 'active' &&
              (data?['role'] == 'specialist' || data?['role'] == 'teacher');
          if (!allowed) return const SizedBox.shrink();
          return FloatingActionButton.extended(
            onPressed: () => _addText(
              context,
              'اكتب نصيحة',
              (t) => ref.add(
                {'text': t, 'authorUid': uid, 'createdAt': Timestamp.now()},
              ),
            ),
            label: const Text('إضافة نصيحة'),
          );
        },
      ),
    );
  }
}
