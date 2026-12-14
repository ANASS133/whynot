import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:whynot/main.dart';

void main() {
  setUp(() {
    SharedPreferences.setMockInitialValues({});
  });

  testWidgets('validates empty fields in add reason sheet', (tester) async {
    await tester.pumpWidget(const WhyNotApp());
    await tester.pumpAndSettle();

    await tester.tap(find.text('أضف سببك الخاص'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('حفظ التذكير'));
    await tester.pumpAndSettle();

    expect(find.text('يرجى إدخال عنوان التذكير'), findsOneWidget);
    expect(find.text('يرجى إدخال نص التذكير أو السبب'), findsOneWidget);
    expect(find.text('حفظ التذكير'), findsOneWidget);
  });

  testWidgets('adds personal cause and persists across app restarts', (
    tester,
  ) async {
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('أضف سببك الخاص'));
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'عنوان التذكير'),
      'عهدي مع نفسي',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'نص التذكير أو السبب'),
      'أريد أن أعيش بعزة وصفاء قلب.',
    );

    await tester.tap(find.text('حفظ التذكير'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('أسبابي'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('عهدي مع نفسي').hitTestable(), findsOneWidget);
    expect(
      find.text('أريد أن أعيش بعزة وصفاء قلب.').hitTestable(),
      findsOneWidget,
    );
    // FAB remains accessible in "أسبابي" tab after adding a cause.
    expect(find.text('أضف سببك الخاص'), findsOneWidget);

    // Simulate app restart with a fresh widget tree/state.
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('أسبابي'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('عهدي مع نفسي').hitTestable(), findsOneWidget);
    expect(
      find.text('أريد أن أعيش بعزة وصفاء قلب.').hitTestable(),
      findsOneWidget,
    );
  });

  testWidgets('persists done state for built-in and custom causes', (
    tester,
  ) async {
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    // Add a custom cause first.
    await tester.tap(find.text('أضف سببك الخاص'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'عنوان التذكير'),
      'سبب شخصي للإنجاز',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'نص التذكير أو السبب'),
      'خطوة ثابتة كل يوم.',
    );
    await tester.tap(find.text('حفظ التذكير'));
    await tester.pumpAndSettle();

    // Toggle done on the custom cause and on the first built-in cause.
    await tester.tap(find.text('سبب شخصي للإنجاز').hitTestable());
    await tester.pumpAndSettle();

    final builtInFinder = find.text('كذبة الدقائق الثلاث والذل الذي بعدها');
    await tester.scrollUntilVisible(
      builtInFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    await tester.tap(builtInFinder.hitTestable());
    await tester.pumpAndSettle();

    final prefs = await SharedPreferences.getInstance();
    expect(
      prefs.getStringList('done_builtin_reasons_v1'),
      contains('صفعات إفاقة::كذبة الدقائق الثلاث والذل الذي بعدها'),
    );

    // Simulate restart and verify done state is restored on both.
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    final customTitle = tester.widget<Text>(
      find.text('سبب شخصي للإنجاز').hitTestable(),
    );
    expect(customTitle.style?.decoration, TextDecoration.lineThrough);

    await tester.scrollUntilVisible(
      builtInFinder,
      200,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();
    final builtInTitle = tester.widget<Text>(builtInFinder.hitTestable());
    expect(builtInTitle.style?.decoration, TextDecoration.lineThrough);
  });

  testWidgets('edits and deletes personal causes with persistence', (
    tester,
  ) async {
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('أضف سببك الخاص'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'عنوان التذكير'),
      'عنوان قديم',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'نص التذكير أو السبب'),
      'نص قديم',
    );
    await tester.tap(find.text('حفظ التذكير'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('أسبابي'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('تعديل').hitTestable());
    await tester.pumpAndSettle();

    await tester.enterText(
      find.widgetWithText(TextFormField, 'عنوان التذكير'),
      'عنوان محدث',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'نص التذكير أو السبب'),
      'نص محدث',
    );
    await tester.tap(find.text('حفظ التعديلات'));
    await tester.pumpAndSettle();

    expect(find.text('عنوان محدث').hitTestable(), findsOneWidget);
    expect(find.text('عنوان قديم'), findsNothing);

    // Verify edit persists across restart.
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('أسبابي'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('عنوان محدث').hitTestable(), findsOneWidget);

    // Delete the personal cause and verify confirmation + persistence.
    await tester.tap(find.byTooltip('حذف').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    expect(find.text('عنوان محدث'), findsNothing);
    expect(find.text('لم تقم بإضافة أسباب بعد'), findsOneWidget);

    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('أسبابي'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('عنوان محدث'), findsNothing);
    expect(find.text('لم تقم بإضافة أسباب بعد'), findsOneWidget);
  });

  testWidgets('displays all 15 selected Quranic verses without duplicates', (
    tester,
  ) async {
    await tester.pumpWidget(const WhyNotApp());
    await tester.pumpAndSettle();

    await tester.tap(find.widgetWithText(ChoiceChip, 'قرآن'));
    await tester.pumpAndSettle();

    expect(find.text('18 سبب'), findsOneWidget);

    const selectedSources = [
      'القرآن الكريم · سورة غافر: 19',
      'القرآن الكريم · سورة النازعات: 40-41',
      'القرآن الكريم · سورة العلق: 14',
      'القرآن الكريم · سورة الرحمن: 46',
      'القرآن الكريم · سورة الحشر: 19',
      'القرآن الكريم · سورة آل عمران: 175',
      'القرآن الكريم · سورة الشعراء: 88-89',
      'القرآن الكريم · سورة الملك: 12',
      'القرآن الكريم · سورة الكهف: 28',
      'القرآن الكريم · سورة ق: 19',
      'القرآن الكريم · سورة الإسراء: 14',
      'القرآن الكريم · سورة الأنعام: 120',
      'القرآن الكريم · سورة ص: 26',
      'القرآن الكريم · سورة الشمس: 9-10',
      'القرآن الكريم · سورة المدثر: 27-29',
    ];

    final mainScrollable = find.byType(Scrollable).first;
    for (final source in selectedSources) {
      final finder = find.text(source);
      await tester.scrollUntilVisible(
        finder,
        200,
        scrollable: mainScrollable,
      );
      await tester.pumpAndSettle();
      expect(finder, findsOneWidget);
    }
  });

  testWidgets('shuffles hero reminder card on tap', (tester) async {
    await tester.pumpWidget(const WhyNotApp());
    await tester.pumpAndSettle();

    final shuffleBtn = find.byTooltip('تبديل التذكير');
    expect(shuffleBtn, findsOneWidget);

    await tester.tap(shuffleBtn);
    await tester.pumpAndSettle();

    expect(find.text('آية اليوم'), findsOneWidget);
  });

  testWidgets('opens emergency rescue page and records victory', (tester) async {
    await tester.pumpWidget(const WhyNotApp());
    await tester.pumpAndSettle();

    expect(find.text('0 انتصار'), findsOneWidget);

    await tester.tap(find.text('قف الآن'));
    await tester.pumpAndSettle();

    expect(find.text('قف الآن — لحظة حسم'), findsOneWidget);
    expect(find.text('03:00'), findsOneWidget);

    final victoryBtn = find.text('تغلبت على الرغبة — الحمد لله');
    await tester.scrollUntilVisible(
      victoryBtn,
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();

    await tester.tap(victoryBtn);
    await tester.pumpAndSettle();

    expect(find.text('1 انتصار'), findsOneWidget);
    expect(find.text('تم عهد اليوم'), findsOneWidget);
  });

  testWidgets('toggles daily pledge and persists across app restarts', (
    tester,
  ) async {
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    expect(find.text('عهد اليوم'), findsOneWidget);
    await tester.tap(find.text('عهد اليوم'));
    await tester.pumpAndSettle();

    expect(find.text('تم عهد اليوم'), findsOneWidget);

    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    expect(find.text('تم عهد اليوم'), findsOneWidget);
  });

  testWidgets('pins custom reason to Home, persists, and clears on delete', (
    tester,
  ) async {
    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();

    await tester.tap(find.text('أضف سببك الخاص'));
    await tester.pumpAndSettle();
    await tester.enterText(
      find.widgetWithText(TextFormField, 'عنوان التذكير'),
      'سببي القوي',
    );
    await tester.enterText(
      find.widgetWithText(TextFormField, 'نص التذكير أو السبب'),
      'لن أبيع عزتي بلحظة ضعف.',
    );
    await tester.tap(find.text('حفظ التذكير'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('أسبابي'),
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('تثبيت السبب').hitTestable());
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('استكشف'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('سببي المثبّت'), findsOneWidget);

    await tester.pumpWidget(WhyNotApp(key: UniqueKey()));
    await tester.pumpAndSettle();
    expect(find.text('سببي المثبّت'), findsOneWidget);

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('أسبابي'),
      ),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.byTooltip('حذف').hitTestable());
    await tester.pumpAndSettle();
    await tester.tap(find.text('حذف'));
    await tester.pumpAndSettle();

    await tester.tap(
      find.descendant(
        of: find.byType(NavigationBar),
        matching: find.text('استكشف'),
      ),
    );
    await tester.pumpAndSettle();
    expect(find.text('سببي المثبّت'), findsNothing);
  });
}
