import 'package:material_ui/material_ui.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';

import 'dart:async';

import 'medication_reminder_service.dart';

import 'carb_game_screen.dart';
import 'care_screens.dart';
import 'contact_screen.dart';
import 'extra_screens.dart';
import 'fun_games_screen.dart';
import 'pet_screen.dart';
import 'hero_game_screen.dart';
import 'progress_service.dart';
import 'quiz_bank.dart';
import 'quiz_screen.dart';

import 'firebase_options.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await MedicationReminderService.instance.initialize();

  runApp(const GlucoHeroApp());
}

const forestGreen = Color(0xFF3F8068);
const green = Color(0xFF5B9B78);
const background = Color(0xFFF4F8F4);

class GlucoHeroApp extends StatelessWidget {
  const GlucoHeroApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      title: 'سكريتو',
      theme: ThemeData(
        useMaterial3: true,
        scaffoldBackgroundColor: Colors.transparent,
        pageTransitionsTheme: const PageTransitionsTheme(
          builders: {TargetPlatform.android: SkyTransitions()},
        ),
        cardTheme: CardThemeData(
          color: Colors.white,
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(24),
          ),
        ),
        colorScheme: ColorScheme.fromSeed(
          seedColor: forestGreen,
          primary: forestGreen,
          secondary: green,
        ),
        appBarTheme: const AppBarTheme(
          scrolledUnderElevation: 0,
          backgroundColor: background,
          foregroundColor: forestGreen,
          centerTitle: true,
        ),
      ),
      builder: (context, child) =>
          Directionality(textDirection: TextDirection.rtl, child: child!),
      home: const AuthGate(),
    );
  }
}

// يفتح التطبيق على الشاشة المناسبة: لو المستخدم مسجّل دخول قبل كده
// يدخله على لوحته مباشرة، وإلا يعرض شاشة الترحيب.
class AuthGate extends StatefulWidget {
  const AuthGate({super.key});

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  late final Future<Widget> target;

  @override
  void initState() {
    super.initState();
    target = resolve();
  }

  Future<Widget> resolve() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      await MedicationReminderService.instance.cancelAll();
      return const WelcomeScreen();
    }

    try {
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();
      final data = profile.data();

      if (!profile.exists || data == null) {
        await FirebaseAuth.instance.signOut();
        return const WelcomeScreen();
      }

      final role = data['role'] as String? ?? '';
      final status = data['status'] as String? ?? '';

      if (role == 'parent') {
        try {
          await user.reload();
        } catch (_) {}
        final fresh = FirebaseAuth.instance.currentUser;
        if (fresh == null || !fresh.emailVerified) {
          await FirebaseAuth.instance.signOut();
          return const WelcomeScreen();
        }
      }

      if (status != 'active' && role != 'parent') {
        await FirebaseAuth.instance.signOut();
        return const WelcomeScreen();
      }

      if (role != 'child') {
        await MedicationReminderService.instance.cancelAll();
      }

      if (role == 'child') {
        return ChildDashboardScreen(
          childName: data['name'] as String? ?? 'البطل',
          avatar: data['avatar'] as String? ?? '🦸',
        );
      }

      return DashboardScreen(
        role: role,
        userName: data['name'] as String? ?? 'مستخدم',
      );
    } catch (_) {
      // مشكلة اتصال: نعرض شاشة الترحيب ونترك الحساب كما هو
      return const WelcomeScreen();
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<Widget>(
      future: target,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return const Scaffold(
            body: Center(child: CircularProgressIndicator()),
          );
        }
        return snap.data ?? const WelcomeScreen();
      },
    );
  }
}

// Welcome Screen

InputDecoration fancyInput(String label, IconData icon, Widget? suffix) {
  OutlineInputBorder line(Color color, double width) => OutlineInputBorder(
    borderRadius: BorderRadius.circular(22),
    borderSide: BorderSide(color: color, width: width),
  );
  return InputDecoration(
    labelText: label,
    filled: true,
    fillColor: const Color(0xFFF4FAF5),
    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
    prefixIcon: Padding(
      padding: const EdgeInsets.all(8),
      child: CircleAvatar(
        backgroundColor: forestGreen,
        child: Icon(icon, color: Colors.white, size: 20),
      ),
    ),
    suffixIcon: suffix,
    enabledBorder: line(const Color(0xFFCFE5D5), 1.5),
    focusedBorder: line(forestGreen, 2.5),
  );
}

// يعرض الشخصية: صورة للشخصيات الجديدة، وإيموجي للحسابات القديمة.
Widget avatarView(String avatar, double size) {
  if (!avatar.startsWith('lib/')) {
    return Text(avatar, style: TextStyle(fontSize: size * 0.7));
  }
  return ClipOval(
    child: Image.asset(
      avatar,
      width: size,
      height: size,
      fit: BoxFit.cover,
      alignment: Alignment.topCenter,
    ),
  );
}

class WelcomeScreen extends StatefulWidget {
  const WelcomeScreen({super.key});

  @override
  State<WelcomeScreen> createState() => _WelcomeScreenState();
}

class _WelcomeScreenState extends State<WelcomeScreen> {
  int page = 0;

  static const pages = [
    ('lib/hero_boy.jpg', 'نتعلم ونلعب ونعيش بصحة أفضل!'),
    ('lib/hero_girl.jpg', 'كل خطوة نحو صحة أفضل!'),
    ('lib/hero_drop.jpg', 'نتعلم ونلعب معًا'),
  ];

  void open(Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            children: [
              const Text(
                'مع سكريتو',
                style: TextStyle(
                  fontSize: 36,
                  fontWeight: FontWeight.bold,
                  color: forestGreen,
                ),
              ),
              Text(pages[page].$2, style: const TextStyle(fontSize: 18)),
              const SizedBox(height: 12),
              Expanded(
                child: PageView(
                  onPageChanged: (i) => setState(() => page = i),
                  children: [
                    for (final p in pages)
                      Center(
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(32),
                          child: Image.asset(p.$1, fit: BoxFit.contain),
                        ),
                      ),
                  ],
                ),
              ),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < pages.length; i++)
                    Padding(
                      padding: const EdgeInsets.all(5),
                      child: CircleAvatar(
                        radius: 6,
                        backgroundColor: i == page
                            ? forestGreen
                            : Colors.black12,
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              ElevatedButton(
                style: buttonStyle(),
                onPressed: () => open(const AccountTypeScreen()),
                child: const Text('ابدأ الآن'),
              ),
              const SizedBox(height: 8),
              TextButton(
                style: TextButton.styleFrom(
                  backgroundColor: Colors.white,
                  minimumSize: const Size(double.infinity, 48),
                ),
                onPressed: () => open(const LoginScreen()),
                child: const Text('لدي حساب بالفعل - تسجيل الدخول'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Account Type Screen

class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final email = TextEditingController();
  final password = TextEditingController();
  bool loading = false;

  @override
  void dispose() {
    email.dispose();
    password.dispose();
    super.dispose();
  }

  Future<void> resetPassword() async {
    final address = email.text.trim();
    if (address.isEmpty) {
      showMessage(context, 'اكتب بريدك الإلكتروني أولاً');
      return;
    }
    try {
      await FirebaseAuth.instance.sendPasswordResetEmail(email: address);
      if (mounted)
        showMessage(
          context,
          'أرسلنا رابط استعادة كلمة المرور إلى بريدك الإلكتروني',
        );
    } on FirebaseAuthException catch (e) {
      if (mounted)
        showMessage(
          context,
          e.code == 'invalid-email'
              ? 'البريد الإلكتروني غير صحيح'
              : 'تعذر إرسال رابط الاستعادة: ${e.message ?? e.code}',
        );
    }
  }

  Future<void> login() async {
    if (email.text.trim().isEmpty || password.text.isEmpty) {
      showMessage(context, 'اكتب البريد الإلكتروني وكلمة المرور');
      return;
    }

    setState(() => loading = true);
    try {
      final credential = await FirebaseAuth.instance.signInWithEmailAndPassword(
        email: email.text.trim(),
        password: password.text,
      );

      final user = credential.user!;
      final profile = await FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .get();

      if (!profile.exists) {
        await FirebaseAuth.instance.signOut();
        throw Exception('بيانات الحساب غير موجودة');
      }

      final data = profile.data()!;
      final role = data['role'] as String? ?? '';
      final status = data['status'] as String? ?? '';

      if (role == 'parent' && !user.emailVerified) {
        await user.sendEmailVerification();
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          showMessage(
            context,
            'لازم تتحقق من بريدك أولاً. أرسلنا لك رابط تحقق جديد.',
          );
        }
        return;
      }

      if (role == 'child' && status != 'active') {
        await FirebaseAuth.instance.signOut();
        if (mounted) {
          showMessage(
            context,
            status == 'rejected'
                ? 'طلب انضمامك مرفوض. تواصل مع ولي أمرك.'
                : 'حسابك ينتظر موافقة ولي الأمر.',
          );
        }
        return;
      }

      if (role == 'teacher' || role == 'specialist') {
        if (status != 'active') {
          await FirebaseAuth.instance.signOut();
          if (mounted) {
            showMessage(context, 'حسابك ما زال في انتظار مراجعة الإدارة.');
          }
          return;
        }
      }

      if (role != 'child') {
        await MedicationReminderService.instance.cancelAll();
      }

      if (!mounted) return;

      if (role == 'child') {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => ChildDashboardScreen(
              childName: data['name'] as String? ?? 'البطل',
              avatar: data['avatar'] as String? ?? '🦸',
            ),
          ),
          (_) => false,
        );
      } else {
        Navigator.pushAndRemoveUntil(
          context,
          MaterialPageRoute(
            builder: (_) => DashboardScreen(
              role: role,
              userName: data['name'] as String? ?? 'مستخدم',
            ),
          ),
          (_) => false,
        );
      }
    } on FirebaseAuthException catch (e) {
      if (!mounted) return;
      final message =
          e.code == 'user-not-found' ||
              e.code == 'wrong-password' ||
              e.code == 'invalid-credential'
          ? 'البريد الإلكتروني أو كلمة المرور غير صحيحة'
          : e.code == 'invalid-email'
          ? 'البريد الإلكتروني غير صحيح'
          : 'تعذر تسجيل الدخول: ${e.message ?? e.code}';
      showMessage(context, message);
    } catch (e) {
      if (!mounted) return;
      showMessage(context, 'تعذر تسجيل الدخول: ${e.toString()}');
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  bool hidePassword = true;

  Widget _bubble(String emoji, Alignment at, double size) => Align(
    alignment: at,
    child: Text(emoji, style: TextStyle(fontSize: size)),
  );

  InputDecoration _field(String label, IconData icon, {Widget? suffix}) =>
      fancyInput(label, icon, suffix);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: Colors.white,
      ),
      body: Container(
        height: double.infinity,
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF2F6F73), Color(0xFF8BCB9B)],
          ),
        ),
        child: SafeArea(
          child: Center(
            child: ListView(
              shrinkWrap: true,
            padding: const EdgeInsets.all(20),
            children: [
              SizedBox(
                height: 150,
                child: Stack(
                  children: [
                    _bubble('⭐', const Alignment(-0.85, -0.6), 34),
                    _bubble('🎈', const Alignment(0.85, -0.3), 44),
                    _bubble('⚽', const Alignment(-0.7, 0.65), 34),
                    _bubble('🍎', const Alignment(0.65, 0.8), 32),
                    Center(child: avatarView('lib/hero_boy.jpg', 140)),
                  ],
                ),
              ),
              const Text(
                'أهلاً يا بطل!',
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 30,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              const Text(
                'مغامرتك مع سكريتو مستنياك',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 16, color: Colors.white),
              ),
              const SizedBox(height: 20),
              Card(
                color: Colors.white,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(32),
                ),
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    children: [
                      TextField(
                        controller: email,
                        keyboardType: TextInputType.emailAddress,
                        decoration: _field('البريد الإلكتروني', Icons.email),
                      ),
                      const SizedBox(height: 14),
                      TextField(
                        controller: password,
                        obscureText: hidePassword,
                        decoration: _field(
                          'كلمة المرور',
                          Icons.lock,
                          suffix: IconButton(
                            tooltip: 'إظهار أو إخفاء كلمة المرور',
                            onPressed: () =>
                                setState(() => hidePassword = !hidePassword),
                            icon: Icon(
                              hidePassword
                                  ? Icons.visibility
                                  : Icons.visibility_off,
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(height: 20),
                      ElevatedButton(
                        style: buttonStyle(),
                        onPressed: loading ? null : login,
                        child: Text(
                          loading ? 'جارٍ تسجيل الدخول...' : 'يلا بينا 🚀',
                        ),
                      ),
                      TextButton(
                        onPressed: loading ? null : resetPassword,
                        child: const Text('نسيت كلمة المرور؟'),
                      ),
                    ],
                  ),
                ),
              ),
              TextButton.icon(
                style: TextButton.styleFrom(foregroundColor: const Color(0xFF173D2B)),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const SupportCenterScreen()),
                ),
                icon: const Icon(Icons.support_agent),
                label: const Text('الدعم الفني والمساعدة'),
              ),
            ],
          ),
          ),
        ),
      ),
    );
  }
}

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
              leading: Icon(
                item['icon'] as IconData,
                color: forestGreen,
                size: 35,
              ),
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
  bool loading = false;
  bool hidePassword = true;
  final nameFocus = FocusNode();
  final emailFocus = FocusNode();
  final passwordFocus = FocusNode();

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
    nameFocus.dispose();
    emailFocus.dispose();
    passwordFocus.dispose();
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
    setState(() => loading = true);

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

      if (widget.role == 'parent') {
        await user.sendEmailVerification();
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        showMessage(
          context,
          'تم إنشاء حساب ولي الأمر. افتح بريدك الإلكتروني واضغط رابط التحقق، ثم سجّل الدخول.',
        );
        Navigator.popUntil(context, (route) => route.isFirst);
        return;
      }

      if (widget.role == 'teacher' || widget.role == 'specialist') {
        await FirebaseAuth.instance.signOut();
        if (!mounted) return;
        showMessage(context, 'تم إنشاء الحساب، وهو الآن في انتظار مراجعة الإدارة.');
        Navigator.popUntil(context, (route) => route.isFirst);
        return;
      }

      if (!mounted) return;

      showMessage(context, 'تم إنشاء الحساب وحفظ البيانات بنجاح');

      final childName = name.text.trim();
      final guardianEmail = parentEmail.text.trim();
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (_) => AvatarScreen(
            childName: childName,
            parentEmail: guardianEmail,
          ),
        ),
        (route) => route.isFirst,
      );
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
    } finally {
      if (mounted) setState(() => loading = false);
    }
  }

  InputDecoration _field(String label, IconData icon, {Widget? suffix}) =>
      fancyInput(label, icon, suffix);

  // وجه سكريتو وكلامه حسب الخانة اللي بتكتب فيها.
  (String, String) get _mood {
    final typedName = name.text.trim();
    if (passwordFocus.hasFocus) {
      return hidePassword
          ? ('🙈', 'غمضت عيني، اكتب براحتك!')
          : ('🐵', 'ببص من بعيد بس 👀');
    }
    if (nameFocus.hasFocus) {
      return typedName.isEmpty
          ? ('😊', 'اسمك إيه يا بطل؟')
          : ('😍', 'اسمك جميل يا $typedName!');
    }
    if (emailFocus.hasFocus) return ('🤓', 'اكتب البريد بالظبط');
    return ('🦸', 'أهلاً بيك! يلا نعمل حسابك');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('إنشاء حساب $roleName')),
      body: Column(
        children: [
          // البطل ثابت فوق علشان يفضل ظاهر والكيبورد مفتوح.
          ListenableBuilder(
            listenable: Listenable.merge([
              name,
              nameFocus,
              emailFocus,
              passwordFocus,
            ]),
            builder: (context, _) {
              final (face, words) = _mood;
              return Padding(
                padding: const EdgeInsets.all(12),
                child: Row(
                  children: [
                    CircleAvatar(
                      radius: 42,
                      backgroundColor: const Color(0xFFFFE08A),
                      child: AnimatedSwitcher(
                        duration: const Duration(milliseconds: 250),
                        transitionBuilder: (child, animation) =>
                            ScaleTransition(scale: animation, child: child),
                        child: Text(
                          face,
                          key: ValueKey(face),
                          style: const TextStyle(fontSize: 48),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Card(
                        color: Colors.white,
                        child: Padding(
                          padding: const EdgeInsets.all(14),
                          child: Text(
                            words,
                            style: const TextStyle(
                              fontSize: 17,
                              fontWeight: FontWeight.bold,
                              color: forestGreen,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
          Expanded(
            child: Center(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(32),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x333F8068),
                        blurRadius: 30,
                        offset: Offset(0, 12),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                TextField(
                  controller: name,
                  focusNode: nameFocus,
                  decoration: _field('الاسم الكامل', Icons.person),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: email,
                  focusNode: emailFocus,
                  keyboardType: TextInputType.emailAddress,
                  decoration: _field('البريد الإلكتروني', Icons.email),
                ),
                const SizedBox(height: 15),
                TextField(
                  controller: password,
                  focusNode: passwordFocus,
                  obscureText: hidePassword,
                  decoration: _field(
                    'كلمة المرور - 6 أحرف على الأقل',
                    Icons.lock,
                    suffix: IconButton(
                      tooltip: 'إظهار أو إخفاء كلمة المرور',
                      onPressed: () {
                        setState(() => hidePassword = !hidePassword);
                        passwordFocus.requestFocus();
                      },
                      icon: Icon(
                        hidePassword ? Icons.visibility : Icons.visibility_off,
                      ),
                    ),
                  ),
                ),
                if (widget.role == 'child') ...[
                  const SizedBox(height: 15),
                  TextField(
                    controller: parentEmail,
                    keyboardType: TextInputType.emailAddress,
                    decoration: _field('بريد ولي الأمر', Icons.family_restroom),
                  ),
                ],
                const SizedBox(height: 25),
                ElevatedButton(
                  style: buttonStyle(),
                  onPressed: loading ? null : register,
                  child: Text(
                    loading ? 'جارٍ إنشاء الحساب...' : 'إنشاء الحساب 🚀',
                  ),
                ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// Avatar Screen

class CharacterChoice {
  final String id;
  final String name;
  final String emoji;
  final String gender;

  const CharacterChoice({
    required this.id,
    required this.name,
    required this.emoji,
    required this.gender,
  });
}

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
  String selectedGender = 'boy';
  String selectedCharacterId = 'boy_hero';

  static const List<CharacterChoice> characters = [
    CharacterChoice(id: 'boy_hero', name: 'البطل', emoji: 'lib/hero_boy.jpg', gender: 'boy'),
    CharacterChoice(id: 'boy_drop', name: 'قطّورة', emoji: 'lib/hero_drop.jpg', gender: 'boy'),
    CharacterChoice(id: 'girl_hero', name: 'البطلة', emoji: 'lib/hero_girl.jpg', gender: 'girl'),
    CharacterChoice(id: 'girl_drop', name: 'قطّورة', emoji: 'lib/hero_drop.jpg', gender: 'girl'),
  ];

  List<CharacterChoice> get visibleCharacters =>
      characters.where((c) => c.gender == selectedGender).toList();

  CharacterChoice get selectedCharacter =>
      characters.firstWhere((c) => c.id == selectedCharacterId);

  @override
  Widget build(BuildContext context) {
    final colors = selectedGender == 'boy'
        ? const [Color(0xFF70A9D8), Color(0xFF397A9F)]
        : const [Color(0xFFE9A8B9), Color(0xFFB86D91)];

    return Scaffold(
      appBar: AppBar(
        title: const Text('اصنع بطلك'),
        backgroundColor: Colors.transparent,
        foregroundColor: forestGreen,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                colors: colors,
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(28),
              boxShadow: [
                BoxShadow(
                  color: colors.last.withValues(alpha: 0.25),
                  blurRadius: 18,
                  offset: const Offset(0, 9),
                ),
              ],
            ),
            child: Column(
              children: [
                const Text(
                  'أهلاً بك في عالم الأبطال!',
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 23,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  'اختار شكلك وشخصيتك يا ${widget.childName}',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 15),
                ),
                const SizedBox(height: 12),
                Container(
                  width: 125,
                  height: 125,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.24),
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: Colors.white.withValues(alpha: 0.65),
                      width: 3,
                    ),
                    boxShadow: const [
                      BoxShadow(
                        color: Color(0x33000000),
                        blurRadius: 15,
                        offset: Offset(0, 7),
                      ),
                    ],
                  ),
                  child: Center(
                    child: avatarView(selectedCharacter.emoji, 115),
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  selectedCharacter.name,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 22),
          const Text(
            'أولاً: اختار شخصيتك',
            style: TextStyle(
              fontSize: 21,
              fontWeight: FontWeight.bold,
              color: forestGreen,
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _genderButton(
                  label: 'ولد 👦',
                  value: 'boy',
                  color: const Color(0xFF397A9F),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _genderButton(
                  label: 'بنت 👧',
                  value: 'girl',
                  color: const Color(0xFFB86D91),
                ),
              ),
            ],
          ),
          const SizedBox(height: 22),
          const Text(
            'ثانياً: اختار بطلك المفضل',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: forestGreen,
            ),
          ),
          const SizedBox(height: 12),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            itemCount: visibleCharacters.length,
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 0.95,
            ),
            itemBuilder: (context, index) {
              final character = visibleCharacters[index];
              final selected = selectedCharacterId == character.id;

              return GestureDetector(
                onTap: () {
                  setState(() => selectedCharacterId = character.id);
                },
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 220),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(23),
                    border: Border.all(
                      color: selected ? forestGreen : Colors.transparent,
                      width: 3,
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: selected
                            ? forestGreen.withValues(alpha: 0.18)
                            : Colors.black.withValues(alpha: 0.06),
                        blurRadius: selected ? 14 : 8,
                        offset: const Offset(0, 5),
                      ),
                    ],
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      avatarView(character.emoji, 95),
                      const SizedBox(height: 8),
                      Text(
                        character.name,
                        style: const TextStyle(
                          fontWeight: FontWeight.bold,
                          fontSize: 16,
                          color: forestGreen,
                        ),
                      ),
                      if (selected)
                        const Padding(
                          padding: EdgeInsets.only(top: 5),
                          child: Icon(Icons.check_circle, color: forestGreen),
                        ),
                    ],
                  ),
                ),
              );
            },
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            style: buttonStyle(),
            onPressed: () {
              final character = selectedCharacter;
              Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => ParentApprovalScreen(
                    childName: widget.childName,
                    parentEmail: widget.parentEmail,
                    avatar: character.emoji,
                    gender: selectedGender,
                    characterId: character.id,
                  ),
                ),
              );
            },
            child: const Text('تأكيد شخصيتي والانتقال'),
          ),
          const SizedBox(height: 18),
        ],
      ),
    );
  }

  Widget _genderButton({
    required String label,
    required String value,
    required Color color,
  }) {
    final selected = selectedGender == value;

    return ElevatedButton(
      onPressed: () {
        setState(() {
          selectedGender = value;
          selectedCharacterId = visibleCharacters.first.id;
        });
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? color : Colors.white,
        foregroundColor: selected ? Colors.white : color,
        elevation: selected ? 4 : 0,
        minimumSize: const Size.fromHeight(54),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(17),
          side: BorderSide(color: color, width: 1.5),
        ),
      ),
      child: Text(
        label,
        style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 17),
      ),
    );
  }
}

// Parent Approval Screen

class ParentApprovalScreen extends StatefulWidget {
  final String childName;
  final String parentEmail;
  final String avatar;
  final String gender;
  final String characterId;

  const ParentApprovalScreen({
    super.key,
    required this.childName,
    required this.parentEmail,
    required this.avatar,
    required this.gender,
    required this.characterId,
  });

  @override
  State<ParentApprovalScreen> createState() => _ParentApprovalScreenState();
}

class _ParentApprovalScreenState extends State<ParentApprovalScreen> {
  bool sending = false;
  bool sent = false;

  Future<void> sendRequest() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showMessage(context, 'انتهت جلسة الطفل. سجّل الدخول مرة أخرى.');
      return;
    }

    setState(() => sending = true);
    try {
      await FirebaseFirestore.instance.collection('users').doc(user.uid).update(
        {
          'avatar': widget.avatar,
          'gender': widget.gender,
          'characterId': widget.characterId,
        },
      );
      if (!mounted) return;
      setState(() => sent = true);
      showMessage(
        context,
        'تم حفظ طلب الموافقة. على ولي الأمر تسجيل الدخول والتحقق من بريده لمراجعته.',
      );
    } on FirebaseException catch (e) {
      if (!mounted) return;
      showMessage(context, 'تعذر حفظ الطلب: ${e.message ?? e.code}');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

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
              avatarView(widget.avatar, 150),
              const SizedBox(height: 15),
              Text(
                'أهلاً يا ${widget.childName}',
                style: const TextStyle(
                  fontSize: 25,
                  fontWeight: FontWeight.bold,
                  color: forestGreen,
                ),
              ),
              const SizedBox(height: 15),
              const Text(
                'سيحتاج حساب الطفل إلى موافقة ولي الأمر قبل تفعيل الحساب.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17),
              ),
              const SizedBox(height: 15),
              Text(
                widget.parentEmail,
                style: const TextStyle(color: forestGreen),
              ),
              const SizedBox(height: 25),
              ElevatedButton(
                style: buttonStyle(),
                onPressed: sending || sent ? null : sendRequest,
                child: Text(
                  sending
                      ? 'جارٍ إرسال الطلب...'
                      : sent
                      ? 'تم إرسال الطلب'
                      : 'إرسال طلب الموافقة',
                ),
              ),
              const SizedBox(height: 12),
              TextButton(
                onPressed: () async {
                  await FirebaseAuth.instance.signOut();
                  if (!context.mounted) return;
                  Navigator.popUntil(context, (route) => route.isFirst);
                },
                child: const Text('العودة للبداية'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// Help, support, contact and about screens

class SupportCenterScreen extends StatelessWidget {
  const SupportCenterScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final faqs = <Map<String, String>>[
      {
        'q': 'كيف أربط حساب الطفل بولي الأمر؟',
        'a': 'ينشئ الطفل حسابه باستخدام بريد ولي الأمر، ثم يسجل ولي الأمر الدخول ويوافق على طلب الربط.',
      },
      {
        'q': 'ماذا أفعل إذا نسيت كلمة المرور؟',
        'a': 'من شاشة تسجيل الدخول اختر «نسيت كلمة المرور؟» واكتب بريد الحساب لاستلام رابط الاستعادة.',
      },
      {
        'q': 'هل يحدد التطبيق جرعات الأنسولين؟',
        'a': 'لا. التطبيق مخصص للتذكير والمتابعة وفق الخطة التي يحددها الطبيب، ولا يصف جرعات أو يغيّر العلاج.',
      },
      {
        'q': 'كيف أرسل اقتراحًا أو أبلغ عن مشكلة؟',
        'a': 'استخدم «اتصل بنا» أو «اقتراحات التطوير» من هذه الصفحة.',
      },
    ];
    return Scaffold(
      appBar: AppBar(title: const Text('المساعدة والدعم')),
      body: ListView(
        padding: const EdgeInsets.all(18),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: const Color(0xFFE5F1E8),
              borderRadius: BorderRadius.circular(22),
            ),
            child: const Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(Icons.support_agent, size: 42, color: forestGreen),
                SizedBox(height: 8),
                Text(
                  'إحنا هنا لمساعدتك 💚',
                  style: TextStyle(
                    fontSize: 21,
                    fontWeight: FontWeight.bold,
                    color: forestGreen,
                  ),
                ),
                SizedBox(height: 6),
                Text('ابحث عن إجابة أو ابعتلنا رسالة من داخل التطبيق.'),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Card(
            child: ListTile(
              leading: const Icon(Icons.mail_outline, color: forestGreen),
              title: const Text('اتصل بنا'),
              subtitle: const Text('أرسل استفسارًا أو بلّغ عن مشكلة'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ContactSupportScreen(kind: 'استفسار'),
                ),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.lightbulb_outline, color: forestGreen),
              title: const Text('اقتراحات لتطوير التطبيق'),
              subtitle: const Text('شاركنا أفكارك لتحسين سكريتو'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const ContactSupportScreen(kind: 'اقتراح تطوير'),
                ),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Icon(Icons.info_outline, color: forestGreen),
              title: const Text('من نحن'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'أسئلة شائعة',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: forestGreen,
            ),
          ),
          const SizedBox(height: 8),
          ...faqs.map(
            (item) => Card(
              child: ExpansionTile(
                title: Text(item['q']!),
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    child: Align(
                      alignment: Alignment.centerRight,
                      child: Text(item['a']!),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class ContactSupportScreen extends StatefulWidget {
  final String kind;
  const ContactSupportScreen({super.key, required this.kind});
  @override
  State<ContactSupportScreen> createState() => _ContactSupportScreenState();
}

class _ContactSupportScreenState extends State<ContactSupportScreen> {
  final subject = TextEditingController();
  final message = TextEditingController();
  bool sending = false;

  @override
  void dispose() {
    subject.dispose();
    message.dispose();
    super.dispose();
  }

  Future<void> submit() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) {
      showMessage(context, 'سجّل الدخول أولاً لإرسال رسالتك');
      return;
    }
    if (message.text.trim().length < 8) {
      showMessage(context, 'اكتب تفاصيل أكثر من فضلك');
      return;
    }
    setState(() => sending = true);
    try {
      await FirebaseFirestore.instance.collection('support_requests').add({
        'uid': user.uid,
        'email': user.email,
        'kind': widget.kind,
        'subject': subject.text.trim().isEmpty
            ? widget.kind
            : subject.text.trim(),
        'message': message.text.trim(),
        'status': 'new',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      showMessage(context, 'تم إرسال رسالتك بنجاح، شكرًا لتواصلك معنا');
      Navigator.pop(context);
    } on FirebaseException catch (e) {
      if (mounted)
        showMessage(context, 'تعذر إرسال الرسالة: ${e.message ?? e.code}');
    } finally {
      if (mounted) setState(() => sending = false);
    }
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(
      title: Text(
        widget.kind == 'اقتراح تطوير' ? 'اقتراحات التطوير' : 'اتصل بنا',
      ),
    ),
    body: ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Text(
          widget.kind == 'اقتراح تطوير'
              ? 'إيه الفكرة اللي تحب تشوفها في سكريتو؟'
              : 'اكتب لنا استفسارك أو المشكلة اللي قابلتك.',
          style: const TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: forestGreen,
          ),
        ),
        const SizedBox(height: 18),
        TextField(
          controller: subject,
          maxLength: 120,
          decoration: const InputDecoration(
            labelText: 'عنوان الرسالة (اختياري)',
            border: OutlineInputBorder(),
            prefixIcon: Icon(Icons.subject),
          ),
        ),
        const SizedBox(height: 14),
        TextField(
          controller: message,
          maxLength: 2000,
          minLines: 5,
          maxLines: 8,
          decoration: const InputDecoration(
            labelText: 'اكتب رسالتك هنا',
            alignLabelWithHint: true,
            border: OutlineInputBorder(),
          ),
        ),
        const SizedBox(height: 18),
        ElevatedButton.icon(
          style: buttonStyle(),
          onPressed: sending ? null : submit,
          icon: const Icon(Icons.send),
          label: Text(sending ? 'جارٍ الإرسال...' : 'إرسال'),
        ),
        const SizedBox(height: 10),
        const Text(
          'سيتم حفظ الرسالة لفريق التطبيق لمراجعتها. لا ترسل بيانات طبية حساسة أو كلمات مرور.',
          textAlign: TextAlign.center,
          style: TextStyle(color: Colors.black54, fontSize: 12),
        ),
      ],
    ),
  );
}

class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});
  @override
  Widget build(BuildContext context) => Scaffold(
    appBar: AppBar(title: const Text('من نحن')),
    body: ListView(
      padding: const EdgeInsets.all(22),
      children: const [
        Icon(Icons.favorite_rounded, color: forestGreen, size: 64),
        SizedBox(height: 14),
        Text(
          'سكريتو',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.bold,
            color: forestGreen,
          ),
        ),
        SizedBox(height: 16),
        Text(
          'سكريتو تطبيق تعليمي ومساند يهدف إلى مساعدة الأطفال وأسرهم على التعلم والمتابعة اليومية بطريقة مبسطة ومشجعة، من خلال شخصية سكريتو ومحتوى مناسب للأطفال.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.7),
        ),
        SizedBox(height: 14),
        Text(
          'التطبيق لا يستبدل الطبيب أو الفريق الطبي، ولا يقدم تشخيصًا أو يحدد جرعات العلاج.',
          textAlign: TextAlign.center,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            color: forestGreen,
            height: 1.6,
          ),
        ),
      ],
    ),
  );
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

  Future<void> logout(BuildContext context) async {
    await MedicationReminderService.instance.cancelAll();
    await FirebaseAuth.instance.signOut();
    if (!context.mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(builder: (_) => const WelcomeScreen()),
      (_) => false,
    );
  }

  Future<void> updateChildStatus(
    BuildContext context,
    DocumentSnapshot<Map<String, dynamic>> child,
    bool approve,
  ) async {
    final parent = FirebaseAuth.instance.currentUser;
    if (parent == null) return;

    try {
      final updates = <String, dynamic>{
        'status': approve ? 'active' : 'rejected',
        'parentUid': parent.uid,
        if (approve) 'approvedAt': FieldValue.serverTimestamp(),
        if (!approve) 'rejectedAt': FieldValue.serverTimestamp(),
      };
      await child.reference.update(updates);
      if (context.mounted) {
        showMessage(
          context,
          approve ? 'تمت الموافقة وربط حساب الطفل' : 'تم رفض طلب الطفل',
        );
      }
    } on FirebaseException catch (e) {
      if (context.mounted) {
        showMessage(context, 'تعذر تنفيذ العملية: ${e.message ?? e.code}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (role == 'parent') {
      final email =
          FirebaseAuth.instance.currentUser?.email?.toLowerCase() ?? '';
      return Scaffold(
        appBar: AppBar(
          title: const Text('لوحة ولي الأمر'),
          actions: [
            IconButton(
              tooltip: 'التواصل والمتابعة',
              onPressed: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ContactScreen()),
              ),
              icon: const Icon(Icons.forum_outlined),
            ),
            IconButton(
              tooltip: 'تسجيل الخروج',
              onPressed: () => logout(context),
              icon: const Icon(Icons.logout),
            ),
          ],
        ),
        drawer: Drawer(
          child: ListView(
            children: [
              DrawerHeader(
                decoration: const BoxDecoration(color: forestGreen),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    const Icon(
                      Icons.family_restroom,
                      color: Colors.white,
                      size: 40,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      userName,
                      style: const TextStyle(color: Colors.white, fontSize: 20),
                    ),
                    Text(email, style: const TextStyle(color: Colors.white70)),
                  ],
                ),
              ),
              const ListTile(
                leading: Icon(Icons.child_care),
                title: Text('طلبات ربط الأطفال'),
              ),
              ListTile(
                leading: const Icon(Icons.psychology_alt_outlined),
                title: const Text('الأخصائي النفسي'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ContactScreen()),
                  );
                },
              ),
              ListTile(
                leading: const Icon(Icons.groups_2_outlined),
                title: const Text('الأخصائي الاجتماعي'),
                onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const ContactScreen()),
                  );
                },
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.help_outline),
                title: const Text('المساعدة والدعم الفني'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const SupportCenterScreen(),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.call_outlined),
                title: const Text('اتصل بنا / أرسل رسالة'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) => const ContactSupportScreen(kind: 'استفسار'),
                  ),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.info_outline),
                title: const Text('من نحن'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(builder: (_) => const AboutScreen()),
                ),
              ),
              ListTile(
                leading: const Icon(Icons.lightbulb_outline),
                title: const Text('اقتراحات لتطوير التطبيق'),
                onTap: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        const ContactSupportScreen(kind: 'اقتراح تطوير'),
                  ),
                ),
              ),
              const Divider(),
              ListTile(
                leading: const Icon(Icons.logout),
                title: const Text('تسجيل الخروج'),
                onTap: () => logout(context),
              ),
            ],
          ),
        ),
        body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: FirebaseFirestore.instance
              .collection('users')
              .where('parentEmail', isEqualTo: email)
              .where('role', isEqualTo: 'child')
              .snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return const Center(
                child: Padding(
                  padding: EdgeInsets.all(24),
                  child: Text(
                    'تعذر تحميل طلبات الأطفال. تحقق من قواعد أمان Firebase.',
                  ),
                ),
              );
            }
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }

            final children = snapshot.data!.docs
                .where((doc) => doc.data()['role'] == 'child')
                .toList();

            final pending = children
                .where(
                  (doc) => doc.data()['status'] == 'pending_parent_approval',
                )
                .toList();

            final linked = children
                .where((doc) => doc.data()['status'] == 'active')
                .toList();

            return ListView(
              padding: const EdgeInsets.all(18),
              children: [
                Text(
                  'مرحباً $userName ❤️',
                  style: const TextStyle(
                    fontSize: 24,
                    fontWeight: FontWeight.bold,
                    color: forestGreen,
                  ),
                ),
                const SizedBox(height: 8),
                const Text('طلبات موافقة ولي الأمر'),
                const SizedBox(height: 18),
                if (pending.isEmpty)
                  const Card(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: Text(
                        'لا توجد طلبات معلّقة حاليًا. تأكد أن الطفل أدخل نفس بريد ولي الأمر.',
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                ...pending.map((child) {
                  final data = child.data();
                  return Card(
                    margin: const EdgeInsets.only(bottom: 14),
                    child: Padding(
                      padding: const EdgeInsets.all(15),
                      child: Column(
                        children: [
                          avatarView(data['avatar'] as String? ?? '🦸', 60),
                          const SizedBox(height: 8),
                          Text(
                            data['name'] as String? ?? 'طفل',
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                              color: forestGreen,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              Expanded(
                                child: ElevatedButton.icon(
                                  style: buttonStyle(),
                                  onPressed: () =>
                                      updateChildStatus(context, child, true),
                                  icon: const Icon(Icons.check),
                                  label: const Text('موافقة'),
                                ),
                              ),
                              const SizedBox(width: 10),
                              Expanded(
                                child: OutlinedButton.icon(
                                  onPressed: () =>
                                      updateChildStatus(context, child, false),
                                  icon: const Icon(Icons.close),
                                  label: const Text('رفض'),
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  );
                }),
                const SizedBox(height: 20),
                Text(
                  'الأطفال المرتبطون (${linked.length})',
                  style: const TextStyle(
                    fontSize: 19,
                    fontWeight: FontWeight.bold,
                    color: forestGreen,
                  ),
                ),
                ...linked.map((child) {
                  final data = child.data();
                  return Card(
                    child: ListTile(
                      leading: avatarView(data['avatar'] as String? ?? '🦸', 42),
                      title: Text(data['name'] as String? ?? 'طفل'),
                      subtitle: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          ChildProgressSummary(childUid: child.id),
                          MoodLine(childUid: child.id),
                          TextButton(
                            onPressed: () => Navigator.push(
                              context,
                              MaterialPageRoute(
                                builder: (_) =>
                                    ReadingsScreen(childUid: child.id),
                              ),
                            ),
                            child: const Text('سجل القراءات'),
                          ),
                        ],
                      ),
                      trailing: const Icon(
                        Icons.medication_outlined,
                        color: forestGreen,
                      ),
                      onTap: () => Navigator.push(
                        context,
                        MaterialPageRoute(
                          builder: (_) => MedicationScheduleScreen(
                            childUid: child.id,
                            childName: data['name'] as String? ?? 'الطفل',
                          ),
                        ),
                      ),
                    ),
                  );
                }),
              ],
            );
          },
        ),
      );
    }

    final title = role == 'teacher' ? 'لوحة المدرس' : 'لوحة الأخصائي';
    final features = role == 'teacher'
        ? [
            'الطلاب المرتبطون بي',
            'الأنشطة التعليمية',
            'التواصل مع أولياء الأمور',
          ]
        : ['المحتوى الطبي والنفسي', 'مراجعة المحتوى', 'التواصل المصرح به'];

    return Scaffold(
      appBar: AppBar(title: Text(title)),
      drawer: Drawer(
        child: ListView(
          children: [
            DrawerHeader(
              decoration: const BoxDecoration(color: forestGreen),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  const Icon(
                    Icons.health_and_safety,
                    color: Colors.white,
                    size: 40,
                  ),
                  const SizedBox(height: 8),
                  Text(
                    userName,
                    style: const TextStyle(color: Colors.white, fontSize: 20),
                  ),
                  Text(title, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            ),
            ListTile(
              leading: const Icon(Icons.family_restroom),
              title: const Text('ولي أمر الطفل'),
              onTap: () {
                  Navigator.pop(context);
                  showMessage(context, 'هذه الخاصية ستُضاف قريبًا');
                },
            ),
            ListTile(
              leading: const Icon(Icons.psychology_alt),
              title: const Text('الأخصائي النفسي'),
              onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GuidanceScreen()),
                  );
                },
            ),
            ListTile(
              leading: const Icon(Icons.groups_2),
              title: const Text('الأخصائي الاجتماعي'),
              onTap: () {
                  Navigator.pop(context);
                  Navigator.push(
                    context,
                    MaterialPageRoute(builder: (_) => const GuidanceScreen()),
                  );
                },
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.help_outline),
              title: const Text('المساعدة والدعم الفني'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SupportCenterScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.call_outlined),
              title: const Text('اتصل بنا'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) => const ContactSupportScreen(kind: 'استفسار'),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.info_outline),
              title: const Text('من نحن'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.lightbulb_outline),
              title: const Text('اقتراحات التطوير'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(
                  builder: (_) =>
                      const ContactSupportScreen(kind: 'اقتراح تطوير'),
                ),
              ),
            ),
            ListTile(
              leading: const Icon(Icons.forum_outlined),
              title: const Text('التواصل والمتابعة'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ContactScreen()),
              ),
            ),
            const Divider(),
            ListTile(
              leading: const Icon(Icons.logout),
              title: const Text('تسجيل الخروج'),
              onTap: () => logout(context),
            ),
          ],
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(20),
        children: [
          Text(
            'مرحباً $userName ❤️',
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.bold,
              color: forestGreen,
            ),
          ),
          const SizedBox(height: 20),
          ...features.map(
            (feature) => Card(
              child: ListTile(
                title: Text(feature),
                trailing: const Icon(Icons.arrow_forward_ios),
                onTap: () => showMessage(
                  context,
                  'هذه الخاصية ستُستكمل في مراحل التطوير القادمة',
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// جدول الأدوية الخاص بكل طفل - يديره ولي الأمر المرتبط به.
class MedicationScheduleScreen extends StatefulWidget {
  final String childUid;
  final String childName;

  const MedicationScheduleScreen({
    super.key,
    required this.childUid,
    required this.childName,
  });

  @override
  State<MedicationScheduleScreen> createState() =>
      _MedicationScheduleScreenState();
}

class _MedicationScheduleScreenState extends State<MedicationScheduleScreen> {
  CollectionReference<Map<String, dynamic>> get medications => FirebaseFirestore
      .instance
      .collection('users')
      .doc(widget.childUid)
      .collection('medications');

  Future<void> addMedication() async {
    final nameController = TextEditingController();
    final instructionsController = TextEditingController();
    TimeOfDay selectedTime = TimeOfDay.now();

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('إضافة موعد دواء'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم الدواء',
                    prefixIcon: Icon(Icons.medication),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: instructionsController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'تعليمات الطبيب (اختياري)',
                    hintText: 'اكتب التعليمات كما وصفها الطبيب',
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: dialogContext,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setDialogState(() => selectedTime = picked);
                    }
                  },
                  icon: const Icon(Icons.access_time),
                  label: Text('الموعد: ${selectedTime.format(context)}'),
                ),
                const SizedBox(height: 8),
                const Text(
                  'أدخل بيانات الدواء ومواعيده طبقًا لوصفة الطبيب فقط. '
                  'التطبيق لا يحدد الجرعات أو يعدّل العلاج.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: buttonStyle(),
              onPressed: () async {
                final name = nameController.text.trim();
                if (name.isEmpty) {
                  showMessage(dialogContext, 'اكتب اسم الدواء أولاً');
                  return;
                }

                Navigator.pop(dialogContext);

                try {
                  await medications.add({
                    'name': name,
                    'instructions': instructionsController.text.trim(),
                    'time': selectedTime.format(context),
                    'timeMinutes': selectedTime.hour * 60 + selectedTime.minute,
                    'createdAt': FieldValue.serverTimestamp(),
                  });

                  if (mounted) {
                    showMessage(context, 'تم حفظ موعد الدواء');
                  }
                } on FirebaseException catch (e) {
                  if (mounted) {
                    showMessage(
                      context,
                      'تعذر حفظ الموعد: ${e.message ?? e.code}',
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    showMessage(context, 'حدث خطأ أثناء حفظ الموعد');
                  }
                }
              },
              child: const Text('حفظ الموعد'),
            ),
          ],
        ),
      ),
    );

    // ننتظر انتهاء حركة إغلاق النافذة قبل التخلص من الـ controllers.
    Future<void>.delayed(const Duration(seconds: 1), () {
      nameController.dispose();
      instructionsController.dispose();
    });
  }

  Future<void> editMedication(
    String medicationId,
    Map<String, dynamic> data,
  ) async {
    final nameController = TextEditingController(
      text: data['name'] as String? ?? '',
    );
    final instructionsController = TextEditingController(
      text: data['instructions'] as String? ?? '',
    );

    final existingTime = data['time'] as String? ?? 'غير محدد';
    final existingTimeMinutes = data['timeMinutes'] as int?;

    int? parseStoredTime(String value) {
      var normalized = value.trim().toLowerCase();

      const arabicDigits = '٠١٢٣٤٥٦٧٨٩';
      const persianDigits = '۰۱۲۳۴۵۶۷۸۹';

      normalized = normalized.replaceAllMapped(
        RegExp(r'[٠-٩]'),
        (match) => arabicDigits.indexOf(match[0]!).toString(),
      );
      normalized = normalized.replaceAllMapped(
        RegExp(r'[۰-۹]'),
        (match) => persianDigits.indexOf(match[0]!).toString(),
      );

      normalized = normalized.replaceAll(RegExp(r'\s+'), '');

      final match = RegExp(r'^(\d{1,2}):(\d{2})(ص|م|am|pm)?$')
          .firstMatch(normalized);

      if (match == null) return null;

      var hour = int.tryParse(match.group(1)!);
      final minute = int.tryParse(match.group(2)!);
      final suffix = match.group(3);

      if (hour == null || minute == null || minute > 59) {
        return null;
      }

      if (suffix != null) {
        if (hour < 1 || hour > 12) return null;
        if (suffix == 'م' || suffix == 'pm') {
          if (hour != 12) hour += 12;
        } else if (hour == 12) {
          hour = 0;
        }
      } else if (hour > 23) {
        return null;
      }

      return hour * 60 + minute;
    }

    final preservedMinutes =
        existingTimeMinutes ?? parseStoredTime(existingTime);

    TimeOfDay selectedTime = preservedMinutes == null
        ? TimeOfDay.now()
        : TimeOfDay(
            hour: preservedMinutes ~/ 60,
            minute: preservedMinutes % 60,
          );
    bool timeChanged = false;

    await showDialog<void>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('تعديل موعد الدواء'),
          content: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: nameController,
                  decoration: const InputDecoration(
                    labelText: 'اسم الدواء',
                    prefixIcon: Icon(Icons.medication),
                  ),
                ),
                const SizedBox(height: 12),
                TextField(
                  controller: instructionsController,
                  maxLines: 2,
                  decoration: const InputDecoration(
                    labelText: 'تعليمات الطبيب (اختياري)',
                    hintText: 'اكتب التعليمات كما وصفها الطبيب',
                    prefixIcon: Icon(Icons.notes),
                  ),
                ),
                const SizedBox(height: 16),
                OutlinedButton.icon(
                  onPressed: () async {
                    final picked = await showTimePicker(
                      context: dialogContext,
                      initialTime: selectedTime,
                    );
                    if (picked != null) {
                      setDialogState(() {
                        selectedTime = picked;
                        timeChanged = true;
                      });
                    }
                  },
                  icon: const Icon(Icons.access_time),
                  label: Text(
                    timeChanged
                        ? 'الموعد: ${selectedTime.format(dialogContext)}'
                        : 'الموعد الحالي: $existingTime',
                  ),
                ),
                const SizedBox(height: 8),
                const Text(
                  'تأكد من مطابقة البيانات لتعليمات الطبيب. '
                  'التطبيق لا يحدد الجرعات أو يعدّل العلاج.',
                  style: TextStyle(fontSize: 12, color: Colors.black54),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: const Text('إلغاء'),
            ),
            ElevatedButton(
              style: buttonStyle(),
              onPressed: () async {
                final name = nameController.text.trim();

                if (name.isEmpty) {
                  showMessage(dialogContext, 'اكتب اسم الدواء أولاً');
                  return;
                }

                final updatedTime = timeChanged
                    ? selectedTime.format(dialogContext)
                    : existingTime;

                Navigator.pop(dialogContext);

                try {
                  final updateData = <String, dynamic>{
                    'name': name,
                    'instructions': instructionsController.text.trim(),
                    'time': updatedTime,
                  };

                  if (timeChanged) {
                    updateData['timeMinutes'] =
                        selectedTime.hour * 60 + selectedTime.minute;
                  } else if (preservedMinutes != null) {
                    updateData['timeMinutes'] = preservedMinutes;
                  }

                  await medications.doc(medicationId).update(updateData);

                  if (mounted) {
                    showMessage(context, 'تم تعديل موعد الدواء');
                  }
                } on FirebaseException catch (e) {
                  if (mounted) {
                    showMessage(
                      context,
                      'تعذر تعديل الموعد: ${e.message ?? e.code}',
                    );
                  }
                } catch (e) {
                  if (mounted) {
                    showMessage(context, 'حدث خطأ أثناء تعديل الموعد');
                  }
                }
              },
              child: const Text('حفظ التعديلات'),
            ),
          ],
        ),
      ),
    );

    // ننتظر انتهاء حركة إغلاق النافذة قبل التخلص من الـ controllers.
    Future<void>.delayed(const Duration(seconds: 1), () {
      nameController.dispose();
      instructionsController.dispose();
    });
  }

  Future<void> deleteMedication(String medicationId) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الموعد'),
        content: const Text('هل تريد حذف موعد الدواء؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    try {
      await medications.doc(medicationId).delete();
      if (mounted) showMessage(context, 'تم حذف الموعد');
    } on FirebaseException catch (e) {
      if (mounted) {
        showMessage(context, 'تعذر الحذف: ${e.message ?? e.code}');
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text('أدوية ${widget.childName}')),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: addMedication,
        backgroundColor: forestGreen,
        foregroundColor: Colors.white,
        icon: const Icon(Icons.add),
        label: const Text('إضافة موعد'),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: medications.snapshots(),
        builder: (context, snapshot) {
          if (snapshot.hasError) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Text(
                  'تعذر تحميل جدول الأدوية. تحقق من قواعد أمان Firebase.',
                  textAlign: TextAlign.center,
                ),
              ),
            );
          }

          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snapshot.data?.docs ?? [];

          if (docs.isEmpty) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(
                      Icons.medication_outlined,
                      size: 64,
                      color: forestGreen,
                    ),
                    SizedBox(height: 12),
                    Text(
                      'لا توجد مواعيد أدوية مسجلة',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: forestGreen,
                      ),
                    ),
                    SizedBox(height: 8),
                    Text(
                      'اضغط على إضافة موعد لتسجيل بيانات الدواء '
                      'طبقًا لتعليمات الطبيب.',
                      textAlign: TextAlign.center,
                    ),
                  ],
                ),
              ),
            );
          }

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 90),
            children: [
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(14),
                  child: Text(
                    'جدول الأدوية الخاص بـ ${widget.childName}',
                    style: const TextStyle(
                      color: forestGreen,
                      fontWeight: FontWeight.bold,
                      fontSize: 17,
                    ),
                  ),
                ),
              ),
              ...docs.map((doc) {
                final data = doc.data();
                final name = data['name'] as String? ?? 'دواء';
                final time = data['time'] as String? ?? 'غير محدد';
                final instructions = data['instructions'] as String? ?? '';

                return Card(
                  margin: const EdgeInsets.only(bottom: 12),
                  child: ListTile(
                    leading: const CircleAvatar(
                      backgroundColor: Color(0xFFE5F1E9),
                      child: Icon(Icons.medication, color: forestGreen),
                    ),
                    title: Text(
                      name,
                      style: const TextStyle(fontWeight: FontWeight.bold),
                    ),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 6),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text('الموعد: $time'),
                          if (instructions.isNotEmpty)
                            Text('التعليمات: $instructions'),
                        ],
                      ),
                    ),
                    isThreeLine: instructions.isNotEmpty,
                    trailing: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        IconButton(
                          tooltip: 'تعديل الموعد',
                          onPressed: () => editMedication(doc.id, data),
                          icon: const Icon(
                            Icons.edit_outlined,
                            color: forestGreen,
                          ),
                        ),
                        IconButton(
                          tooltip: 'حذف الموعد',
                          onPressed: () => deleteMedication(doc.id),
                          icon: const Icon(
                            Icons.delete_outline,
                            color: Colors.redAccent,
                          ),
                        ),
                      ],
                    ),
                  ),
                );
              }),
            ],
          );
        },
      ),
    );
  }
}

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
  bool isLoading = true;
  List<int> completedDailyTasks = [];
  ChildProgress progress = ChildProgress();
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _medicationSubscription;

  // المراحل وأسئلتها في lib/quiz_bank.dart
  final List<Map<String, dynamic>> levels = levelsMeta;

  final List<Map<String, dynamic>> dailyTasks = [
    {
      'title': 'تعلم معلومة جديدة عن صحتك',
      'icon': Icons.lightbulb_outline_rounded,
    },
    {
      'title': 'تحدث مع ولي أمرك عن يومك',
      'icon': Icons.family_restroom_rounded,
    },
    {
      'title': 'تعرف على عادة صحية مفيدة',
      'icon': Icons.favorite_outline_rounded,
    },
  ];

  @override
  void initState() {
    super.initState();
    loadProgress();
    startMedicationReminderSync();
  }

  Future<void> startMedicationReminderSync() async {
    final user = FirebaseAuth.instance.currentUser;
    if (user == null) return;

    try {
      await MedicationReminderService.instance.requestPermissions();

      if (!mounted) return;

      await _medicationSubscription?.cancel();

      // ربما سجّل المستخدم الخروج أثناء طلب الإذن.
      if (!mounted || FirebaseAuth.instance.currentUser?.uid != user.uid) return;

      _medicationSubscription = FirebaseFirestore.instance
          .collection('users')
          .doc(user.uid)
          .collection('medications')
          .snapshots()
          .listen(
            (snapshot) async {
              try {
                await MedicationReminderService.instance.syncMedications(
                  snapshot.docs,
                );
              } catch (error) {
                debugPrint('Medication reminder sync failed: $error');
              }
            },
            onError: (error) {
              debugPrint('Medication stream failed: $error');
            },
          );
    } catch (error) {
      debugPrint('Medication reminder setup failed: $error');
    }
  }

  @override
  void dispose() {
    _medicationSubscription?.cancel();
    super.dispose();
  }

  Future<void> loadProgress() async {
    final loaded = await ProgressService.load(widget.childName);

    if (!mounted) return;

    setState(() {
      progress = loaded;
      points = loaded.points;
      completedLevels = loaded.completedLevels.clamp(0, levels.length);
      completedDailyTasks = List<int>.from(loaded.tasks);
      isLoading = false;
    });

    if (!loaded.canSave) {
      showMessage(
        context,
        'تعذر تحميل تقدمك المحفوظ. تأكد من الإنترنت ثم أعد فتح اللعبة.',
      );
    }
  }

  Future<void> saveProgress() async {
    progress.points = points;
    progress.completedLevels = completedLevels;
    progress.tasks = List<int>.from(completedDailyTasks);
    progress.tasksDate = ProgressService.today;
    ProgressService.save(progress);
  }

  Future<void> logout() async {
    // تأكيد حتى لا يخرج الطفل بالخطأ.
    final sure = await showDialog<bool>(
      context: context,
      builder: (dialog) => AlertDialog(
        title: const Text('تسجيل الخروج؟'),
        content: const Text(
          'هتحتاج البريد وكلمة المرور علشان تدخل تاني. اسأل ولي أمرك الأول.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialog, false),
            child: const Text('لا، ارجع'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(dialog, true),
            child: const Text('خروج'),
          ),
        ],
      ),
    );
    if (sure != true) return;
    await _medicationSubscription?.cancel();
    _medicationSubscription = null;
    await MedicationReminderService.instance.cancelAll();
    await FirebaseAuth.instance.signOut();
    if (!mounted) return;
    Navigator.pushAndRemoveUntil(
      context,
      MaterialPageRoute(
        builder: (_) => const Directionality(
          textDirection: TextDirection.rtl,
          child: WelcomeScreen(),
        ),
      ),
      (_) => false,
    );
  }

  Future<void> completeDailyTask(int index) async {
    if (completedDailyTasks.contains(index)) return;

    setState(() {
      completedDailyTasks.add(index);
      points += 5;
    });

    await saveProgress();

    if (!mounted) return;

    ScaffoldMessenger.of(context)
        .showSnackBar(const SnackBar(content: Text('رائع! حصلت على 5 نقاط ⭐')));
  }

  Future<void> openLevel(int index) async {
    if (index > completedLevels) return;

    final level = levels[index];

    final result = await Navigator.push<QuizResult>(
      context,
      MaterialPageRoute(
        builder: (_) => QuizScreen(
          levelIndex: index,
          levelTitle: level['title'] as String,
          missedIds: List<String>.from(progress.missedQuestionIds),
        ),
      ),
    );

    if (!mounted || result == null) return;

    // مراجعة الأخطاء: نحذف ما أتقنه الطفل ونضيف ما أخطأ فيه
    final missed = Set<String>.from(progress.missedQuestionIds)
      ..removeAll(result.masteredIds)
      ..addAll(result.missedIds);
    progress.missedQuestionIds = missed.take(150).toList();

    if (result.passed) {
      final isNewCompletion = index == completedLevels;

      setState(() {
        if (isNewCompletion) {
          points += 20;
          completedLevels++;
        } else {
          points += 5;
        }
      });

      await saveProgress();

      if (!mounted) return;

      showMessage(
        context,
        isNewCompletion
            ? 'أحسنت يا بطل! حصلت على 20 نقطة ⭐'
            : 'مراجعة رائعة! +5 نقاط 💚',
      );
    } else {
      await saveProgress();

      if (!mounted) return;

      showMessage(context, 'اقتربت! راجع الشرح وحاول مرة أخرى، سكريتو معك 💚');
    }
  }

  Future<void> openHeroGame() async {
    final result = await Navigator.push<HeroGameResult>(
      context,
      MaterialPageRoute(builder: (_) => const HeroGameScreen()),
    );

    if (!mounted || result == null) return;

    final canReward = progress.gameRewardDate != ProgressService.today;
    final earned = canReward ? result.correct * 5 : 0;

    setState(() {
      points += earned;
      if (result.correct > progress.bestGameScore) {
        progress.bestGameScore = result.correct;
      }
      if (earned > 0) {
        progress.gameRewardDate = ProgressService.today;
      }
    });

    await saveProgress();

    if (!mounted) return;

    showMessage(
      context,
      earned > 0
          ? 'حصلت على $earned نقطة من اللعبة ⭐'
          : 'تدريب رائع! نقاط اللعبة تُحسب مرة واحدة كل يوم 💚',
    );
  }

  Future<void> openCarbGame() async {
    final result = await Navigator.push<CarbGameResult>(
      context,
      MaterialPageRoute(builder: (_) => const CarbGameScreen()),
    );

    if (!mounted || result == null) return;

    final canReward = progress.carbRewardDate != ProgressService.today;
    final earned = canReward ? result.correct * 3 : 0;

    setState(() {
      points += earned;
      if (result.correct > progress.bestCarbScore) {
        progress.bestCarbScore = result.correct;
      }
      if (earned > 0) {
        progress.carbRewardDate = ProgressService.today;
      }
    });

    await saveProgress();

    if (!mounted) return;

    showMessage(
      context,
      earned > 0
          ? 'حصلت على $earned نقطة من اللعبة ⭐'
          : 'تدريب رائع! نقاط اللعبة تُحسب مرة واحدة كل يوم 💚',
    );
  }

  Widget buildCarbGameCard() {
    return Container(
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFB9D9C3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🍽️ لعبة: طبق سكريتو',
            style: TextStyle(
              fontSize: 19,
              fontWeight: FontWeight.bold,
              color: Color(0xFF315F49),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'اكتشف الكربوهيدرات واصنع طبقًا متوازنًا!'
            '${progress.bestCarbScore > 0 ? '\nأفضل نتيجة: ${progress.bestCarbScore} من 11' : ''}',
            style: const TextStyle(color: Colors.black54, height: 1.5),
          ),
          const SizedBox(height: 12),
          ElevatedButton.icon(
            style: buttonStyle(),
            onPressed: openCarbGame,
            icon: const Icon(Icons.restaurant_rounded),
            label: const Text('العب الآن'),
          ),
        ],
      ),
    );
  }

  Widget buildStreakAndGame() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF4DD),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Text(
            '🔥 سلسلة أيامك: ${progress.streak} ${progress.streak == 1 ? 'يوم' : 'أيام'}',
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 14),
        Container(
          padding: const EdgeInsets.all(17),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: const Color(0xFFB9D9C3)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text(
                '🎮 لعبة: بطل الهبوط والارتفاع',
                style: TextStyle(
                  fontSize: 19,
                  fontWeight: FontWeight.bold,
                  color: Color(0xFF315F49),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'تصرف كالأبطال في مواقف حقيقية!'
                '${progress.bestGameScore > 0 ? '\nأفضل نتيجة: ${progress.bestGameScore} من 6' : ''}',
                style: const TextStyle(color: Colors.black54, height: 1.5),
              ),
              const SizedBox(height: 12),
              ElevatedButton.icon(
                style: buttonStyle(),
                onPressed: openHeroGame,
                icon: const Icon(Icons.sports_esports_rounded),
                label: const Text('العب الآن'),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget buildBadge({
    required String title,
    required String description,
    required IconData icon,
    required bool unlocked,
  }) {
    return Container(
      width: 145,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: unlocked ? const Color(0xFFE4F1E7) : const Color(0xFFF0F2F0),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: unlocked ? const Color(0xFFB9D9C3) : const Color(0xFFE0E5E1),
        ),
      ),
      child: Column(
        children: [
          Icon(
            unlocked ? icon : Icons.lock_outline_rounded,
            size: 32,
            color: unlocked ? forestGreen : Colors.grey,
          ),
          const SizedBox(height: 8),
          Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
          const SizedBox(height: 4),
          Text(
            unlocked ? description : 'لم تُفتح بعد',
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 11, color: Colors.black54),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }

    return Scaffold(
        drawer: Drawer(
          child: ListView(children: [
            ListTile(
              title: const Text('نصائح الأخصائيين'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const GuidanceScreen()),
              ),
            ),
            ListTile(
              title: const Text('المساعدة واتصل بنا'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const SupportCenterScreen()),
              ),
            ),
            ListTile(
              title: const Text('من نحن'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const AboutScreen()),
              ),
            ),
          ]),
        ),
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        title: const Text(
          'مغامرة سكريتو',
          style: TextStyle(
            color: Color(0xFF315F49),
            fontWeight: FontWeight.bold,
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'المساعدة والدعم',
            onPressed: () => Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const SupportCenterScreen()),
            ),
            icon: const Icon(Icons.info_outline, color: Color(0xFF315F49)),
          ),
          IconButton(
            tooltip: 'تسجيل الخروج',
            onPressed: logout,
            icon: const Icon(Icons.logout_rounded, color: Color(0xFF315F49)),
          ),
          Padding(
            padding: const EdgeInsetsDirectional.only(end: 14),
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 13,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: const Color(0xFFE4F1E7),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Text(
                  '$points ⭐',
                  style: const TextStyle(
                    color: Color(0xFF315F49),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(18, 10, 18, 25),
        children: [
          Container(
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [Color(0xFF75A98A), Color(0xFF477E62)],
                begin: Alignment.topRight,
                end: Alignment.bottomLeft,
              ),
              borderRadius: BorderRadius.circular(26),
            ),
            child: Row(
              children: [
                Container(
                  width: 88,
                  height: 100,
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.2),
                    borderRadius: BorderRadius.circular(22),
                  ),
                  child: Center(
                    child: avatarView(widget.avatar.isNotEmpty ? widget.avatar : '🦸', 68),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'أنا سكريتو! 💚',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 22,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Text(
                        'أهلاً يا ${widget.childName}',
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 17,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 5),
                      const Text(
                        'كل يوم مغامرة وإنجاز جديد!',
                        style: TextStyle(color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 20),

          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(22),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'تقدمك في المغامرة',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: Color(0xFF315F49),
                      ),
                    ),
                    Text(
                      '$completedLevels / ${levels.length}',
                      style: const TextStyle(
                        color: Color(0xFF477E62),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 13),
                ClipRRect(
                  borderRadius: BorderRadius.circular(20),
                  child: LinearProgressIndicator(
                    value: completedLevels / levels.length,
                    minHeight: 12,
                    backgroundColor: const Color(0xFFE8EFE9),
                    valueColor: const AlwaysStoppedAnimation<Color>(
                      Color(0xFF5B9B78),
                    ),
                  ),
                ),
                const SizedBox(height: 9),
                Text(
                  'جمعت $points نقطة حتى الآن ⭐',
                  style: const TextStyle(color: Colors.black54),
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          Card(
            child: ListTile(
              leading: const Icon(Icons.medication, color: forestGreen),
              title: const Text('أدويتي ومواعيدها'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const ChildMedicationsScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Text('🏎️', style: TextStyle(fontSize: 30)),
              title: const Text('العب', style: TextStyle(fontSize: 26)),
              subtitle: const Text('عربيات وكورة'),
              trailing: const Icon(Icons.chevron_left),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const FunGamesScreen()),
              ).then((_) => loadProgress()),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: avatarView('lib/hero_drop.jpg', 48),
              title: const Text('بيت سكريتو'),
              subtitle: const Text('أكّله ونضّفه واشتري له حاجات'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const PetScreen()),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Card(
            child: ListTile(
              leading: const Text('💬', style: TextStyle(fontSize: 30)),
              title: const Text('إنت حاسس بإيه؟'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => const MoodScreen()),
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: const Text('🆘', style: TextStyle(fontSize: 30)),
              title: const Text('كارت الطوارئ'),
              onTap: () => Navigator.push(
                context,
                MaterialPageRoute(builder: (_) => EmergencyCardScreen(childName: widget.childName)),
              ),
            ),
          ),
          const SizedBox(height: 12),
          buildStreakAndGame(),
          const SizedBox(height: 14),
          buildCarbGameCard(),
          const SizedBox(height: 25),

          const Text(
            '🎯 مهامك اليومية',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF315F49),
            ),
          ),
          const SizedBox(height: 7),
          Text(
            'أنجزت ${completedDailyTasks.length} من ${dailyTasks.length} مهام اليوم',
            style: const TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 13),

          ...dailyTasks.asMap().entries.map((entry) {
            final index = entry.key;
            final task = entry.value;
            final isDone = completedDailyTasks.contains(index);

            return Container(
              margin: const EdgeInsets.only(bottom: 10),
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(17),
                border: Border.all(
                  color: isDone
                      ? const Color(0xFFB9D9C3)
                      : const Color(0xFFE5EAE6),
                ),
              ),
              child: Row(
                children: [
                  Icon(task['icon'] as IconData, color: forestGreen, size: 27),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      task['title'] as String,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                  if (isDone)
                    const Icon(Icons.check_circle_rounded, color: forestGreen)
                  else
                    TextButton(
                      onPressed: () => completeDailyTask(index),
                      child: const Text('+5 ⭐'),
                    ),
                ],
              ),
            );
          }),

          const SizedBox(height: 18),

          const Text(
            '🏅 شارات الأبطال',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF315F49),
            ),
          ),
          const SizedBox(height: 12),

          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                buildBadge(
                  title: 'بداية البطل',
                  description: 'أنهيت أول مرحلة',
                  icon: Icons.star_rounded,
                  unlocked: completedLevels >= 1,
                ),
                const SizedBox(width: 10),
                buildBadge(
                  title: 'مستكشف',
                  description: 'أنهيت مرحلتين',
                  icon: Icons.explore_rounded,
                  unlocked: completedLevels >= 2,
                ),
                const SizedBox(width: 10),
                buildBadge(
                  title: 'بطل المعرفة',
                  description: 'أنهيت كل المراحل',
                  icon: Icons.workspace_premium_rounded,
                  unlocked: completedLevels >= levels.length,
                ),
              ],
            ),
          ),

          const SizedBox(height: 25),

          const Text(
            '🗺️ خريطة عالم سكريتو',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Color(0xFF315F49),
            ),
          ),
          const SizedBox(height: 7),
          const Text(
            'افتح المراحل واحدة تلو الأخرى واجمع النجوم!',
            style: TextStyle(color: Colors.black54),
          ),
          const SizedBox(height: 18),

          ...levels.asMap().entries.map((entry) {
            final index = entry.key;
            final level = entry.value;
            final isCompleted = index < completedLevels;
            final isUnlocked = index <= completedLevels;

            return Padding(
              padding: const EdgeInsets.only(bottom: 14),
              child: Row(
                children: [
                  Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: isCompleted
                          ? const Color(0xFFDDF0E2)
                          : isUnlocked
                          ? const Color(0xFF5B9B78)
                          : const Color(0xFFE7ECE8),
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: isUnlocked
                            ? const Color(0xFF5B9B78)
                            : const Color(0xFFD6DED8),
                        width: 2,
                      ),
                    ),
                    child: Icon(
                      isCompleted
                          ? Icons.check_rounded
                          : isUnlocked
                          ? level['icon'] as IconData
                          : Icons.lock_rounded,
                      color: isCompleted || isUnlocked
                          ? const Color(0xFF315F49)
                          : Colors.grey,
                      size: 27,
                    ),
                  ),
                  const SizedBox(width: 13),
                  Expanded(
                    child: Container(
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(19),
                        border: Border.all(
                          color: isUnlocked
                              ? const Color(0xFFB9D9C3)
                              : const Color(0xFFE5EAE6),
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            level['title'] as String,
                            style: const TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Color(0xFF315F49),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            level['description'] as String,
                            style: const TextStyle(
                              color: Colors.black54,
                              fontSize: 13,
                            ),
                          ),
                          const SizedBox(height: 11),
                          SizedBox(
                            width: double.infinity,
                            child: ElevatedButton.icon(
                              style: ElevatedButton.styleFrom(
                                backgroundColor: isUnlocked
                                    ? const Color(0xFF5B9B78)
                                    : const Color(0xFFE7ECE8),
                                foregroundColor: isUnlocked
                                    ? Colors.white
                                    : Colors.grey,
                                elevation: 0,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(13),
                                ),
                              ),
                              onPressed: isUnlocked
                                  ? () => openLevel(index)
                                  : null,
                              icon: Icon(
                                isCompleted
                                    ? Icons.check_circle
                                    : isUnlocked
                                    ? Icons.play_arrow_rounded
                                    : Icons.lock_outline,
                              ),
                              label: Text(
                                isCompleted
                                    ? 'إعادة المرحلة'
                                    : isUnlocked
                                    ? 'ابدأ المرحلة'
                                    : 'مغلقة',
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            );
          }),

          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(17),
            decoration: BoxDecoration(
              color: const Color(0xFFE4F1E7),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('💚', style: TextStyle(fontSize: 27)),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        'رسالة سكريتو',
                        style: TextStyle(
                          color: Color(0xFF315F49),
                          fontWeight: FontWeight.bold,
                          fontSize: 17,
                        ),
                      ),
                      SizedBox(height: 6),
                      Text(
                        'أنت بطل! تعلم كل يوم واطلب المساعدة من ولي أمرك وفريق الرعاية عندما تحتاج إليها.',
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 18),
          const Text(
            'سكريتو لعبة تعليمية للتوعية فقط، ولا يقدم تشخيصًا أو تعليمات علاجية أو جرعات دواء.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 12, color: Colors.grey),
          ),
        ],
      ),
    );
  }
}

// شاشة الطفل: عرض مواعيد أدويته فقط (بدون تعديل).
class ChildMedicationsScreen extends StatelessWidget {
  const ChildMedicationsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    return Scaffold(
      appBar: AppBar(title: const Text('أدويتي')),
      body: uid == null
          ? const Center(child: Text('سجّل الدخول مرة أخرى'))
          : StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
              stream: FirebaseFirestore.instance
                  .collection('users')
                  .doc(uid)
                  .collection('medications')
                  .snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return const Center(child: Text('تعذر تحميل مواعيد الأدوية'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }
                final docs = snapshot.data!.docs.toList()
                  ..sort(
                    (a, b) => (a.data()['timeMinutes'] as int? ?? 1440)
                        .compareTo(b.data()['timeMinutes'] as int? ?? 1440),
                  );
                if (docs.isEmpty) {
                  return const Center(child: Text('لا توجد أدوية مسجلة'));
                }
                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: docs.map((doc) {
                    final data = doc.data();
                    final instructions = data['instructions'] as String? ?? '';
                    return Card(
                      child: ListTile(
                        leading: const Icon(Icons.medication, color: forestGreen),
                        title: Text(data['name'] as String? ?? 'دواء'),
                        subtitle: Text(
                          'الموعد: ${data['time'] ?? 'غير محدد'}'
                          '${instructions.isEmpty ? '' : '\n$instructions'}',
                        ),
                      ),
                    );
                  }).toList(),
                );
              },
            ),
    );
  }
}

// Shared Helpers

ButtonStyle buttonStyle() {
  return ElevatedButton.styleFrom(
    backgroundColor: forestGreen,
    foregroundColor: Colors.white,
    minimumSize: const Size(double.infinity, 55),
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
  );
}

void showMessage(BuildContext context, String message) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(message)));
}
