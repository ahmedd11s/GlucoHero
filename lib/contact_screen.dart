import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';

import 'extra_screens.dart';
import 'progress_service.dart';

/// تواصل ولي الأمر مع الأخصائي. لا يبدأ إلا بموافقة ولي الأمر.
class ContactScreen extends StatefulWidget {
  const ContactScreen({super.key});
  @override
  State<ContactScreen> createState() => _ContactScreenState();
}

class _ContactScreenState extends State<ContactScreen> {
  final db = FirebaseFirestore.instance;
  final user = FirebaseAuth.instance.currentUser!;
  String? role;
  String name = '';

  @override
  void initState() {
    super.initState();
    load();
  }

  void say(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> load() async {
    try {
      final d = (await db.collection('users').doc(user.uid).get()).data();
      name = '${d?['name'] ?? ''}';
      // الأخصائي المعتمد يظهر في دليل الأخصائيين.
      if (d?['role'] == 'specialist' && d?['status'] == 'active') {
        await db.collection('specialists').doc(user.uid).set({'name': name});
      }
      if (mounted) setState(() => role = '${d?['role']}');
    } catch (_) {
      say('تعذر التحميل');
    }
  }

  Future<T?> choose<T>(String title, Map<T, String> options) => showDialog<T>(
    context: context,
    builder: (dialog) => SimpleDialog(
      title: Text(title),
      children: [
        for (final o in options.entries)
          SimpleDialogOption(
            onPressed: () => Navigator.pop(dialog, o.key),
            child: Text(o.value, style: const TextStyle(fontSize: 18)),
          ),
      ],
    ),
  );

  Future<void> addSpecialist() async {
    try {
      final kids = await db
          .collection('users')
          .where('parentEmail', isEqualTo: user.email?.toLowerCase())
          .where('role', isEqualTo: 'child')
          .get();
      final children = {
        for (final k in kids.docs)
          if (k.data()['status'] == 'active') k.id: '${k.data()['name']}',
      };
      final list = await db.collection('specialists').get();
      final specialists = {
        for (final s in list.docs) s.id: '${s.data()['name']}',
      };
      if (children.isEmpty || specialists.isEmpty) {
        return say('لازم طفل مرتبط وأخصائي معتمد');
      }
      final child = await choose('اختر الطفل', children);
      if (child == null || !mounted) return;
      final specialist = await choose('اختر الأخصائي', specialists);
      if (specialist == null || !mounted) return;
      final agreed = await choose('أوافق أن يرى الأخصائي تقدم طفلي', {
        true: 'أوافق',
        false: 'إلغاء',
      });
      if (agreed != true) return;
      await db.collection('cases').doc('${child}_$specialist').set({
        'parentUid': user.uid,
        'parentName': name,
        'childUid': child,
        'childName': children[child],
        'specialistUid': specialist,
        'specialistName': specialists[specialist],
      });
    } catch (_) {
      say('تعذر الإضافة، وقد يكون الأخصائي مضافًا بالفعل');
    }
  }

  @override
  Widget build(BuildContext context) {
    final isParent = role == 'parent';
    return Scaffold(
      appBar: AppBar(
        title: const Text('التواصل والمتابعة'),
        actions: [
          IconButton(
            tooltip: 'نصائح الأخصائيين',
            icon: const Icon(Icons.lightbulb_outline),
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const GuidanceScreen()),
            ),
          ),
        ],
      ),
      floatingActionButton: isParent
          ? FloatingActionButton.extended(
              onPressed: addSpecialist,
              label: const Text('أضف أخصائي'),
            )
          : null,
      body: role == null
          ? const Center(child: CircularProgressIndicator())
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: db
                  .collection('cases')
                  .where(
                    isParent ? 'parentUid' : 'specialistUid',
                    isEqualTo: user.uid,
                  )
                  .snapshots(),
              builder: (context, snap) {
                if (snap.hasError) {
                  return const Center(child: Text('تعذر التحميل'));
                }
                final docs = snap.data?.docs ?? [];
                if (docs.isEmpty) {
                  return const Center(child: Text('لا توجد متابعات بعد'));
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    for (final d in docs)
                      Card(
                        child: ListTile(
                          title: Text(
                            isParent
                                ? '${d['specialistName']} (${d['childName']})'
                                : '${d['childName']} - ${d['parentName']}',
                          ),
                          subtitle: ChildProgressSummary(
                            childUid: d['childUid'] as String,
                          ),
                          onTap: () => Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatScreen(caseId: d.id),
                            ),
                          ),
                          trailing: isParent
                              ? IconButton(
                                  tooltip: 'إلغاء الموافقة',
                                  icon: const Icon(Icons.link_off),
                                  onPressed: () async {
                                    final sure = await choose(
                                      'إلغاء متابعة الأخصائي؟',
                                      {true: 'نعم', false: 'لا'},
                                    );
                                    if (sure == true) {
                                      await d.reference.delete();
                                    }
                                  },
                                )
                              : const Icon(Icons.chat),
                        ),
                      ),
                  ],
                );
              },
            ),
    );
  }
}

class ChatScreen extends StatefulWidget {
  final String caseId;
  const ChatScreen({super.key, required this.caseId});
  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final input = TextEditingController();
  final uid = FirebaseAuth.instance.currentUser!.uid;
  late final ref = FirebaseFirestore.instance
      .collection('cases')
      .doc(widget.caseId)
      .collection('messages');
  late final stream = ref
      .orderBy('createdAt', descending: true)
      .limit(100)
      .snapshots();

  @override
  void dispose() {
    input.dispose();
    super.dispose();
  }

  void send() {
    final text = input.text.trim();
    if (text.isEmpty) return;
    input.clear();
    ref
        .add({'from': uid, 'text': text, 'createdAt': Timestamp.now()})
        .then<void>((_) {})
        .catchError((Object _) {
          if (!mounted) return;
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('لم تُرسل الرسالة')),
          );
        });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الرسائل')),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                stream: stream,
                builder: (context, snap) => ListView(
                  reverse: true,
                  padding: const EdgeInsets.all(12),
                  children: [
                    for (final m in snap.data?.docs ?? [])
                      Align(
                        alignment: m['from'] == uid
                            ? AlignmentDirectional.centerStart
                            : AlignmentDirectional.centerEnd,
                        child: Card(
                          color: m['from'] == uid
                              ? const Color(0xFFD9F3E4)
                              : Colors.white,
                          child: Padding(
                            padding: const EdgeInsets.all(14),
                            child: Text('${m['text']}'),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(8),
              child: TextField(
                controller: input,
                maxLength: 500,
                decoration: InputDecoration(
                  hintText: 'اكتب رسالتك',
                  filled: true,
                  fillColor: Colors.white,
                  suffixIcon: IconButton(
                    onPressed: send,
                    icon: const Icon(Icons.send),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
