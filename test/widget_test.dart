import 'package:flutter_test/flutter_test.dart';
import 'package:gluco_hero/main.dart';

void main() {
  testWidgets('GlucoHero opens welcome screen', (tester) async {
    await tester.pumpWidget(const GlucoHeroApp());

    expect(find.text('GlucoHero'), findsOneWidget);
    expect(find.text('ابدأ رحلتك'), findsOneWidget);

    await tester.tap(find.text('ابدأ رحلتك'));
    await tester.pumpAndSettle();

    expect(find.text('اختر نوع الحساب'), findsOneWidget);
  });
}
