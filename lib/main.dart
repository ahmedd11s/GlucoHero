import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/widgets.dart';
import 'package:firebase_core/firebase_core.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);

  runApp(const GlucoHeroApp());
}

const purple = Color(0xFF7651B5);
const green = Color(0xFF42A879);
const background = Color(0xFFF8F5FF);

class GlucoHeroApp extends StatelessWidget {
  const GlucoHeroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'GlucoHero',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: background,
        colorScheme: ColorScheme.fromSeed(
          seedColor: purple,
          primary: purple,
          secondary: green,
        ),
        appBarTheme: const AppBarTheme(
          backgroundColor: background,
          foregroundColor: purple,
          centerTitle: true,
        ),
      ),
      home: const Directionality(
        textDirection: TextDirection.rtl,
        child: WelcomeScreen(),
      ),
    );
  }
}

// Welcome Screen

class WelcomeScreen extends StatelessWidget {
  const WelcomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.favorite, size: 100, color: purple),
              const SizedBox(height: 20),
              const Text(
                'GlucoHero',
                style: TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.bold,
                  color: purple,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'رحلتك نحو حياة صحية مليئة بالمرح!',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 18),
              ),
              const SizedBox(height: 35),
              ElevatedButton(
                style: buttonStyle(),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => const AccountTypeScreen(),
                    ),
                  );
                },
                child: const Text('ابدأ رحلتك'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Account Type Screen

class AccountTypeScreen extends StatelessWidget {
  const AccountTypeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final roles = [
      {'name': 'الطفل', 'role': 'child', 'icon': Icons.child_care},
      {'name': 'ولي الأمر', 'role': 'parent', 'icon': Icons.family_restroom},
      {'name': 'المدرس', 'role': 'teacher', 'icon': Icons.school},
      {
        'name': 'الأخصائي',
        'role': 'specialist',
        'icon': Icons.medical_services,
      },
    ];

    return Scaffold(
      appBar: AppBar(title: const Text('اختر نوع الحساب')),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: roles.map((item) {
          return Card(
            margin: const EdgeInsets.only(bottom: 15),
            child: ListTile(
              contentPadding: const EdgeInsets.all(18),
              leading: Icon(item['icon'] as IconData, color: purple, size: 35),
              title: Text(
                item['name'] as String,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              trailing: const Icon(Icons.arrow_forward_ios),
              onTap: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        RegistrationScreen(role: item['role'] as String),
                  ),
                );
              },
            ),
          );
        }).toList(),
      ),
    );
  }
}

// Registration Screen

class RegistrationScreen extends StatefulWidget {
  final String role;

  const RegistrationScreen({super.key, required this.role});

  @override
  State<RegistrationScreen> createState() => _RegistrationScreenState();
}

class _RegistrationScreenState extends State<RegistrationScreen> {
  final name = TextEditingController();
  final email = TextEditingController();
  final password = TextEditingController();
  final parentEmail = TextEditingController();

  String get roleName {
    switch (widget.role) {
      case 'child':
        return 'الطفل';
      case 'parent':
        return 'ولي الأمر';
      case 'teacher':
        return 'المدرس';
      default:
        return 'الأخصائي';
    }
  }

  @override
  void dispose() {
    name.dispose();
    email.dispose();
    password.dispose();
    parentEmail.dispose();
    super.dispose();
  }

  Future<void> register() async {
    if (name.text.trim().isEmpty ||
        email.text.trim().isEmpty ||
        password.text.length < 6) {
      showMessage(context, 'من فضلك أكمل البيانات بشكل صحيح');
      return;
    }

    if (widget.role == 'child' && parentEmail.text.trim().isEmpty) {
      showMessage(context, 'أدخل بريد ولي الأمر');
      return;
    }

    UserCredential? createdAccount;

    try {
      createdAccount = await FirebaseAuth.instance
          .createUserWithEmailAndPassword(
            email: email.text.trim(),
            password: password.text,
          );

      final user = createdAccount.user!;

      await FirebaseFirestore.instance.collection('users').doc(user.uid).set({
        'uid': user.uid,
        'name': name.text.trim(),
        'email': user.email,
        'role': widget.role,
        'status': widget.role == 'child'
            ? 'pending_parent_approval'
            : (widget.role == 'teacher' || widget.role == 'specialist'
                  ? 'pending_verification'
                  : 'active'),
        'createdAt': FieldValue.serverTimestamp(),
        if (widget.role == 'child')
          'parentEmail': parentEmail.text.trim().toLowerCase(),
      });

      if (!mounted) return;

      showMessage(context, 'تم إنشاء الحساب وحفظ البيانات بنجاح');

      if (widget.role == 'child') {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) => AvatarScreen(
              childName: name.text.trim(),
              parentEmail: parentEmail.text.trim(),
            ),
          ),
        );
      } else {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (_) =>
                DashboardScreen(role: widget.role, userName: name.text.trim()),
          ),
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;

      if (e.code == 'email-already-in-use') {
        showMessage(context, 'هذا البريد الإلكتروني مسجل بالفعل');
      } else if (e.code == 'invalid-email') {
        showMessage(context, 'البريد الإلكتروني غير صحيح');
      } else if (e.code == 'weak-password') {
        showMessage(context, 'كلمة المرور ضعيفة؛ استخدم 6 أحرف على الأقل');
      } else if (e.code == 'network-request-failed') {
        showMessage(context, 'تحقق من اتصال الإنترنت وحاول مرة أخرى');
      } else {
        showMessage(context, 'تعذر إنشاء الحساب: ${e.message ?? e.code}');
      }
    } on FirebaseException catch (e) {
      if (createdAccount?.user != null) {
        try {
          await createdAccount!.user!.delete();
        } catch (_) {}
      }

      if (!mounted) return;
      showMessage(context, 'تعذر حفظ بيانات الحساب: ${e.message ?? e.code}');
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'حدث خطأ غير متوقع أثناء التسجيل');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('إنشاء حساب $roleName')),
      body: ListView(
        padding: const EdgeInsets.all(22),
        children: [
          const Text(
            'أهلاً بك في GlucoHero',
            style: TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: purple,
            ),
          ),
          const SizedBox(height: 22),
          TextField(
            controller: name,
            decoration: const InputDecoration(
              labelText: 'الاسم الكامل',
              prefixIcon: Icon(Icons.person),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: email,
            keyboardType: TextInputType.emailAddress,
            decoration: const InputDecoration(
              labelText: 'البريد الإلكتروني',
              prefixIcon: Icon(Icons.email),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 15),
          TextField(
            controller: password,
            obscureText: true,
            decoration: const InputDecoration(
              labelText: 'كلمة المرور - 6 أحرف على الأقل',
              prefixIcon: Icon(Icons.lock),
              border: OutlineInputBorder(),
            ),
          ),
          if (widget.role == 'child') ...[
            const SizedBox(height: 15),
            TextField(
              controller: parentEmail,
              keyboardType: TextInputType.emailAddress,
              decoration: const InputDecoration(
                labelText: 'بريد ولي الأمر',
                prefixIcon: Icon(Icons.family_restroom),
                border: OutlineInputBorder(),
              ),
            ),
          ],
          const SizedBox(height: 25),
          ElevatedButton(
            style: buttonStyle(),
            onPressed: register,
            child: const Text('إنشاء الحساب'),
          ),
        ],
      ),
    );
  }
}

// Avatar Screen

class AvatarScreen extends StatefulWidget {
  final String childName;
  final String parentEmail;

  const AvatarScreen({
    super.key,
    required this.childName,
    required this.parentEmail,
  });

  @override
  State<AvatarScreen> createState() => _AvatarScreenState();
}

class _AvatarScreenState extends State<AvatarScreen> {
  String selectedAvatar = '🦸';

  final avatars = ['🦸', '🦸‍♀️', '🐼', '🦊', '🐻', '🐯'];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('اختر شخصيتك')),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Text(
              'اختار البطل اللي هيمثلك!',
              style: TextStyle(
                fontSize: 23,
                fontWeight: FontWeight.bold,
                color: purple,
              ),
            ),
            const SizedBox(height: 25),
            Expanded(
              child: GridView.count(
                crossAxisCount: 2,
                children: avatars.map((avatar) {
                  final selected = selectedAvatar == avatar;

                  return GestureDetector(
                    onTap: () {
                      setState(() {
                        selectedAvatar = avatar;
                      });
                    },
                    child: Card(
                      color: selected
                          ? purple.withValues(alpha: 0.15)
                          : Colors.white,
                      child: Center(
                        child: Text(
                          avatar,
                          style: const TextStyle(fontSize: 65),
                        ),
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
            ElevatedButton(
              style: buttonStyle(),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => ParentApprovalScreen(
                      childName: widget.childName,
                      parentEmail: widget.parentEmail,
                      avatar: selectedAvatar,
                    ),
                  ),
                );
              },
              child: const Text('تأكيد الشخصية'),
            ),
          ],
        ),
      ),
    );
  }
}

// Parent Approval Screen

class ParentApprovalScreen extends StatelessWidget {
  final String childName;
  final String parentEmail;
  final String avatar;

  const ParentApprovalScreen({
    super.key,
    required this.childName,
    required this.parentEmail,
    required this.avatar,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('موافقة ولي الأمر')),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(25),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(avatar, style: const TextStyle(fontSize: 75)),
              const SizedBox(height: 15),
              Text(
                'أهلاً يا $childName',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: purple,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'سيحتاج حساب الطفل إلى موافقة ولي الأمر قبل تفعيل الحساب.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17),
              ),
              const SizedBox(height: 15),
              Text(parentEmail, style: const TextStyle(color: purple)),
              const SizedBox(height: 25),
              ElevatedButton(
                style: buttonStyle(),
                onPressed: () {
                  showMessage(context, 'تم تسجيل طلب الموافقة تجريبيًا');
                },
                child: const Text('إرسال طلب الموافقة'),
              ),
              const SizedBox(height: 12),
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  minimumSize: const Size(double.infinity, 52),
                  foregroundColor: purple,
                ),
                icon: const Icon(Icons.preview),
                label: const Text('معاينة لوحة الطفل - تجريبية فقط'),
                onPressed: () {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                      builder: (_) => ChildDashboardScreen(
                        childName: childName,
                        avatar: avatar,
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// User Dashboards

class DashboardScreen extends StatelessWidget {
  final String role;
  final String userName;

  const DashboardScreen({
    super.key,
    required this.role,
    required this.userName,
  });

  String get title {
    switch (role) {
      case 'parent':
        return 'لوحة ولي الأمر';
      case 'teacher':
        return 'لوحة المدرس';
      default:
        return 'لوحة الأخصائي';
    }
  }

  List<Map<String, dynamic>> get features {
    if (role == 'parent') {
      return [
        {'name': 'ملف الطفل', 'icon': Icons.child_care},
        {'name': 'متابعة تقدم الطفل', 'icon': Icons.trending_up},
        {'name': 'التواصل مع المدرس', 'icon': Icons.chat},
        {'name': 'التواصل مع الأخصائي', 'icon': Icons.medical_services},
      ];
    }

    if (role == 'teacher') {
      return [
        {'name': 'الطلاب المرتبطون بي', 'icon': Icons.groups},
        {'name': 'الأنشطة التعليمية', 'icon': Icons.menu_book},
        {'name': 'التواصل مع أولياء الأمور', 'icon': Icons.chat},
      ];
    }

    return [
      {'name': 'المحتوى الطبي والنفسي', 'icon': Icons.library_books},
      {'name': 'مراجعة المحتوى', 'icon': Icons.fact_check},
      {'name': 'التواصل المصرح به', 'icon': Icons.chat},
    ];
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(title)),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'مرحباً $userName ❤️',
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: purple,
            ),
          ),
          const SizedBox(height: 20),
          ...features.map((feature) {
            return Card(
              child: ListTile(
                leading: Icon(feature['icon'] as IconData, color: purple),
                title: Text(feature['name'] as String),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () {
                  showMessage(
                    context,
                    'هذه الخاصية ستُستكمل في مراحل التطوير القادمة',
                  );
                },
              ),
            );
          }),
        ],
      ),
    );
  }
}

// Child Game Dashboard - Local Prototype

class ChildDashboardScreen extends StatefulWidget {
  final String childName;
  final String avatar;

  const ChildDashboardScreen({
    super.key,
    required this.childName,
    required this.avatar,
  });

  @override
  State<ChildDashboardScreen> createState() => _ChildDashboardScreenState();
}

class _ChildDashboardScreenState extends State<ChildDashboardScreen> {
  int points = 0;
  int completedLevels = 0;

  final List<Map<String, dynamic>> levels = [
    {
      'title': 'أنا بطل GlucoHero',
      'description': 'تعرف على رحلتك التعليمية',
      'icon': Icons.emoji_events,
      'question': 'من يساعدك في متابعة صحتك؟',
      'answers': ['فريق الرعاية وولي أمري', 'أتخذ القرارات وحدي'],
      'correct': 0,
    },
    {
      'title': 'عالمي الغذائي',
      'description': 'تعلم معلومات عامة عن الغذاء المتوازن',
      'icon': Icons.restaurant,
      'question': 'ما التصرف الأفضل عند اختيار طعامك؟',
      'answers': [
        'أتعلم وأناقش اختياراتي مع ولي أمري',
        'أتبع أي نصيحة من الإنترنت',
      ],
      'correct': 0,
    },
    {
      'title': 'عاداتي اليومية',
      'description': 'تعرف على العادات الصحية المفيدة',
      'icon': Icons.directions_walk,
      'question': 'إذا أردت تغيير عادة صحية، ماذا تفعل؟',
      'answers': [
        'أتحدث مع ولي أمري وفريق الرعاية',
        'أغير خطتي العلاجية بنفسي',
      ],
      'correct': 0,
    },
    {
      'title': 'أنا بطل المعرفة',
      'description': 'اختبر ما تعلمته',
      'icon': Icons.workspace_premium,
      'question': 'أين أجد النصيحة الطبية المناسبة لي؟',
      'answers': ['من الطبيب أو فريق الرعاية', 'من أي شخص على الإنترنت'],
      'correct': 0,
    },
  ];

  Future<void> openLevel(int index) async {
    if (index > completedLevels) return;

    final level = levels[index];

    final result = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(level['title'] as String),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(level['description'] as String),
              const SizedBox(height: 18),
              Text(
                level['question'] as String,
                style: const TextStyle(fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              ...(level['answers'] as List<String>).asMap().entries.map(
                (entry) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      onPressed: () {
                        Navigator.pop(
                          dialogContext,
                          entry.key == level['correct'],
                        );
                      },
                      child: Text(entry.value),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );

    if (!mounted || result == null) return;

    if (result) {
      setState(() {
        points += 20;
        if (completedLevels == index) {
          completedLevels++;
        }
      });

      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('أحسنت يا بطل! حصلت على 20 نقطة ⭐')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('حاول مرة أخرى، أنت تستطيع! 💚')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('عالم GlucoHero'),
        actions: [
          IconButton(
            tooltip: 'النقاط',
            onPressed: () {},
            icon: const Icon(Icons.stars, color: green),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [purple, Color(0xFF9878D0)],
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 38,
                  backgroundColor: Colors.white,
                  child: Text(
                    widget.avatar,
                    style: const TextStyle(fontSize: 42),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'أهلاً يا بطل! ⭐',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 21,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      Text(
                        widget.childName,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                        ),
                      ),
                      const Text(
                        'رحلتك التعليمية بدأت!',
                        style: TextStyle(color: Colors.white70),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              Expanded(
                child: _statCard('النقاط', '$points ⭐', Icons.stars, green),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _statCard(
                  'المراحل',
                  '$completedLevels / ${levels.length}',
                  Icons.flag,
                  purple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 25),
          const Text(
            '🗺️ خريطة المغامرة',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: purple,
            ),
          ),
          const SizedBox(height: 12),
          ...levels.asMap().entries.map((entry) {
            final index = entry.key;
            final level = entry.value;
            final isCompleted = index < completedLevels;
            final isUnlocked = index <= completedLevels;

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              child: ListTile(
                contentPadding: const EdgeInsets.all(14),
                leading: CircleAvatar(
                  backgroundColor: isCompleted
                      ? green.withValues(alpha: 0.15)
                      : purple.withValues(alpha: 0.12),
                  child: Icon(
                    isCompleted
                        ? Icons.check
                        : isUnlocked
                        ? level['icon'] as IconData
                        : Icons.lock,
                    color: isCompleted ? green : purple,
                  ),
                ),
                title: Text(
                  level['title'] as String,
                  style: const TextStyle(fontWeight: FontWeight.bold),
                ),
                subtitle: Text(level['description'] as String),
                trailing: Icon(
                  isCompleted
                      ? Icons.check_circle
                      : isUnlocked
                      ? Icons.play_circle_fill
                      : Icons.lock_outline,
                  color: isCompleted ? green : purple,
                ),
                onTap: isUnlocked ? () => openLevel(index) : null,
              ),
            );
          }),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: green.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  '🎯 مهمتك اليوم',
                  style: TextStyle(
                    color: green,
                    fontWeight: FontWeight.bold,
                    fontSize: 18,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'تعلم معلومة جديدة عن صحتك، واسأل ولي أمرك أو فريق الرعاية عندما تحتاج إلى المساعدة.',
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'محتوى تعليمي للتوعية فقط، ولا يقدم تشخيصًا أو تعليمات علاجية أو جرعات دواء.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }

  Widget _statCard(String title, String value, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 28),
          const SizedBox(height: 8),
          Text(
            value,
            style: TextStyle(
              color: color,
              fontSize: 22,
              fontWeight: FontWeight.bold,
            ),
          ),
          Text(title),
        ],
      ),
    );
  }
}

// Shared Helpers

ButtonStyle buttonStyle() {
  return ElevatedButton.styleFrom(
    backgroundColor: purple,
    foregroundColor: Colors.white,
    minimumSize: const Size(double.infinity, 55),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
