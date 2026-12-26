import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

DocumentReference<Map<String, dynamic>> _mood(String uid) => FirebaseFirestore
    .instance
    .collection('users')
    .doc(uid)
    .collection('mood')
    .doc('today');

/// الطفل يختار إحساسه، وولي الأمر يشوفه في لوحته.
class MoodScreen extends StatefulWidget {
  const MoodScreen({super.key});
  @override
  State<MoodScreen> createState() => _MoodScreenState();
}

class _MoodScreenState extends State<MoodScreen> {
  String words = '';

  void pick(String mood, bool needsAdult) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return;
    _mood(uid)
        .set({'mood': mood, 'at': Timestamp.now()})
        .catchError((Object _) {});
    setState(() {
      words = needsAdult
          ? 'قول لحد كبير دلوقتي حالاً، ومتقعدش لوحدك.'
          : 'جميل! شكرًا إنك قلت لنا.';
    });
  }

  @override
  Widget build(BuildContext context) {
    Widget option(String mood, bool needsAdult) => Card(
      child: ListTile(
        title: Text(mood, style: const TextStyle(fontSize: 26)),
        onTap: () => pick(mood, needsAdult),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('إنت حاسس بإيه؟')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          option('😄 مبسوط', false),
          option('🙂 عادي', false),
          option('😴 تعبان', true),
          option('😵 دايخ أو بترعش', true),
          option('😢 زعلان', true),
          const SizedBox(height: 16),
          Text(
            words,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
          ),
        ],
      ),
    );
  }
}

/// سطر في لوحة ولي الأمر بآخر إحساس سجله الطفل.
class MoodLine extends StatelessWidget {
  final String childUid;
  const MoodLine({super.key, required this.childUid});

  @override
  Widget build(BuildContext context) {
    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
      stream: _mood(childUid).snapshots(),
      builder: (context, snap) {
        final data = snap.data?.data();
        if (data == null) return const SizedBox.shrink();
        final at = (data['at'] as Timestamp?)?.toDate();
        return Text(
          'آخر إحساس: ${data['mood']}'
          '${at == null ? '' : '\n${at.toString().substring(0, 16)}'}',
        );
      },
    );
  }
}

/// كارت يوريه الطفل لأي شخص كبير. رقم ولي الأمر محفوظ على الجهاز.
class EmergencyCardScreen extends StatefulWidget {
  final String childName;
  const EmergencyCardScreen({super.key, required this.childName});
  @override
  State<EmergencyCardScreen> createState() => _EmergencyState();
}

class _EmergencyState extends State<EmergencyCardScreen> {
  final phone = TextEditingController();
  final key = 'phone_${FirebaseAuth.instance.currentUser?.uid}';

  @override
  void initState() {
    super.initState();
    SharedPreferences.getInstance().then((p) {
      if (mounted) phone.text = p.getString(key) ?? '';
    });
  }

  @override
  void dispose() {
    phone.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('كارت الطوارئ')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Card(
            color: const Color(0xFFFFF1F1),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                '🆘 أنا ${widget.childName}\nعندي مرض السكري.\n\n'
                'لو دايخ أو بتصرف بشكل غريب: متسيبونيش لوحدي، '
                'واتصلوا بولي أمري.\nولو حالتي صعبة اتصلوا بالإسعاف: 123',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 22, height: 1.8),
              ),
            ),
          ),
          const SizedBox(height: 14),
          TextField(
            controller: phone,
            keyboardType: TextInputType.phone,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 26),
            decoration: const InputDecoration(
              labelText: 'رقم ولي الأمر',
              filled: true,
              fillColor: Colors.white,
            ),
            onChanged: (v) async =>
                (await SharedPreferences.getInstance()).setString(key, v),
          ),
        ],
      ),
    );
  }
}
