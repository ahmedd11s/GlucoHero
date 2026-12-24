import 'package:firebase_auth/firebase_auth.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'progress_service.dart';

/// العناية بسكريتو. العملات = نقاط الطفل ناقص ما صرفه (محفوظ على الجهاز).
class PetScreen extends StatefulWidget {
  const PetScreen({super.key});
  @override
  State<PetScreen> createState() => _PetScreenState();
}

class _PetScreenState extends State<PetScreen> {
  static const shop = {'👑': 40, '🕶️': 25, '🎩': 30, '🎈': 15};
  final uid = FirebaseAuth.instance.currentUser?.uid ?? '';
  SharedPreferences? prefs;
  int points = 0, spent = 0, food = 60, clean = 60;
  List<String> owned = [];
  String wearing = '', words = 'أهلاً يا صاحبي!';

  int get coins => (points - spent).clamp(0, 100000);

  @override
  void initState() {
    super.initState();
    load();
  }

  Future<void> load() async {
    final p = await SharedPreferences.getInstance();
    final progress = await ProgressService.fetchFor(uid);
    if (!mounted) return;
    final now = DateTime.now().millisecondsSinceEpoch;
    // كل ساعتين يقل الشبع والنظافة درجة 5.
    final drop = (now - (p.getInt('pet_${uid}_time') ?? now)) ~/ 7200000 * 5;
    setState(() {
      prefs = p;
      points = progress?.points ?? 0;
      spent = p.getInt('pet_${uid}_spent') ?? 0;
      food = ((p.getInt('pet_${uid}_food') ?? 60) - drop).clamp(0, 100);
      clean = ((p.getInt('pet_${uid}_clean') ?? 60) - drop).clamp(0, 100);
      owned = p.getStringList('pet_${uid}_owned') ?? [];
      wearing = p.getString('pet_${uid}_wearing') ?? '';
    });
  }

  void change(String message, VoidCallback action) {
    setState(() {
      action();
      words = message;
    });
    final p = prefs!;
    p.setInt('pet_${uid}_time', DateTime.now().millisecondsSinceEpoch);
    p.setInt('pet_${uid}_spent', spent);
    p.setInt('pet_${uid}_food', food);
    p.setInt('pet_${uid}_clean', clean);
    p.setStringList('pet_${uid}_owned', owned);
    p.setString('pet_${uid}_wearing', wearing);
  }

  void feed(String meal) {
    if (food >= 100) return change('أنا شبعان، شكرًا!', () {});
    if (coins < 5) return change('محتاجين عملات، يلا نلعب!', () {});
    change('$meal طعمها حلو!', () {
      spent += 5;
      food = (food + 20).clamp(0, 100);
    });
  }

  void buy(String item, int price) {
    if (owned.contains(item)) {
      return change('شكلي إيه؟', () => wearing = wearing == item ? '' : item);
    }
    if (coins < price) return change('لسه العملات مش كفاية', () {});
    change('الله! شكرًا', () {
      spent += price;
      owned = [...owned, item];
      wearing = item;
    });
  }

  Widget bar(String label, int value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        SizedBox(width: 80, child: Text(label)),
        Expanded(
          child: LinearProgressIndicator(value: value / 100, minHeight: 12),
        ),
      ],
    ),
  );

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('بيت سكريتو')),
      body: prefs == null
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Text('🪙 $coins عملة', style: const TextStyle(fontSize: 22)),
                Center(
                  child: Stack(
                    alignment: Alignment.topCenter,
                    children: [
                      ClipRRect(
                        borderRadius: BorderRadius.circular(30),
                        child: Image.asset('lib/hero_drop.jpg', height: 260),
                      ),
                      Text(wearing, style: const TextStyle(fontSize: 56)),
                    ],
                  ),
                ),
                Text(
                  words,
                  textAlign: TextAlign.center,
                  style: const TextStyle(fontSize: 19),
                ),
                bar('الشبع', food),
                bar('النظافة', clean),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: 8,
                  children: [
                    FilledButton(
                      onPressed: () => feed('🥒 الخيارة'),
                      child: const Text('🥒 أكّلني (5)'),
                    ),
                    FilledButton(
                      onPressed: () => change('بقيت نضيف!', () => clean = 100),
                      child: const Text('🧽 نضّف البيت'),
                    ),
                  ],
                ),
                const SizedBox(height: 16),
                const Text('المتجر', style: TextStyle(fontSize: 20)),
                Wrap(
                  spacing: 8,
                  children: [
                    for (final item in shop.entries)
                      OutlinedButton(
                        onPressed: () => buy(item.key, item.value),
                        child: Text(
                          owned.contains(item.key)
                              ? '${item.key} البس'
                              : '${item.key} ${item.value}',
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
