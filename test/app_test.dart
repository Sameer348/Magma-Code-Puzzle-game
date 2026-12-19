import 'package:flame/game.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:magma_core/app/app.dart';
import 'package:magma_core/services/local_storage.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<void> boot(WidgetTester t, {Size size = const Size(1170, 2532), double dpr = 3}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = dpr;
  addTearDown(t.view.reset);
  await t.pumpWidget(const MagmaCoreApp(initAudio: false, splashTime: Duration.zero));
  // Splash loads data then waits ~1.6 s before the menu.
  for (var i = 0; i < 100 && find.text('WORLDS').evaluate().isEmpty; i++) {
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await t.pump(const Duration(milliseconds: 100));
  }
  await t.pump(const Duration(milliseconds: 500));
  expect(find.text('WORLDS'), findsOneWidget);
}

Future<void> frames(WidgetTester t, [int n = 20]) async {
  for (var i = 0; i < n; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> swipe(WidgetTester t, Offset by) async {
  await t.dragFrom(const Offset(195, 500), by);
  await frames(t);
}

Future<void> openLevelOne(WidgetTester t) async {
  await t.tap(find.text('PLAY'));
  await frames(t, 30);
  expect(find.byWidgetPredicate((w) => w is GameWidget), findsOneWidget);
  expect(find.text('First Flow'), findsOneWidget);
}

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));

  testWidgets('play level 1 by swiping, win, save, go to next level', (t) async {
    await boot(t);
    await openLevelOne(t);
    await swipe(t, const Offset(150, 0));
    await swipe(t, const Offset(0, 150));
    await swipe(t, const Offset(-150, 0));
    await t.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 50)));
    await frames(t, 50);
    expect(find.text('CORE ACTIVATED!'), findsOneWidget);
    expect(LocalStorage.instance.isCompleted(1), isTrue);
    expect(LocalStorage.instance.isUnlocked(2), isTrue);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('progress_v1'), contains('"1"'));

    await t.tap(find.text('NEXT LEVEL'));
    await frames(t, 20);
    expect(find.text('LEVEL 2', findRichText: true), findsNothing);
    expect(find.textContaining('LEVEL 2'), findsOneWidget);
  });

  testWidgets('pause, resume and restart', (t) async {
    await boot(t);
    await openLevelOne(t);
    await swipe(t, const Offset(150, 0));
    expect(find.text('1'), findsWidgets); // move counter
    await t.tap(find.byTooltip('Pause'));
    await frames(t);
    expect(find.text('PAUSED'), findsOneWidget);
    // Swipes are ignored while paused.
    await t.tap(find.text('RESUME'));
    await frames(t);
    expect(find.text('PAUSED'), findsNothing);
    await t.tap(find.byTooltip('Restart level'));
    await frames(t);
    expect(find.textContaining('HEAT  8'), findsOneWidget);
  });

  testWidgets('running out of heat fails the level; try again resets', (t) async {
    await boot(t);
    await openLevelOne(t);
    for (var i = 0; i < 4; i++) {
      await swipe(t, const Offset(150, 0));
      await swipe(t, const Offset(-150, 0));
    }
    await frames(t, 50);
    expect(find.text('SOLIDIFIED'), findsOneWidget);
    expect(LocalStorage.instance.isCompleted(1), isFalse);
    await t.tap(find.text('TRY AGAIN'));
    await frames(t);
    expect(find.text('SOLIDIFIED'), findsNothing);
    expect(find.textContaining('HEAT  8'), findsOneWidget);
  });

  testWidgets('worlds and levels screens show locks; menu buttons work', (t) async {
    await boot(t);
    await t.tap(find.text('WORLDS'));
    await frames(t);
    expect(find.text('Underground Beginning'), findsOneWidget);
    await t.tap(find.text('Crystal Caverns'));
    await frames(t);
    expect(find.text('Finish the previous world to unlock this one.'), findsOneWidget);
    await t.tap(find.text('Underground Beginning'));
    await frames(t);
    expect(find.text('1'), findsOneWidget);
    expect(find.byIcon(Icons.lock_rounded), findsNWidgets(19));
    await t.tap(find.byTooltip('Back'));
    await frames(t);
    await t.tap(find.byTooltip('Back'));
    await frames(t);
    await t.tap(find.text('CREDITS'));
    await frames(t);
    await t.scrollUntilVisible(find.text('LICENSES'), 200);
    expect(find.text('LICENSES'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await frames(t);
    expect(find.text('WORLDS'), findsOneWidget);
  });

  testWidgets('settings persist and legal pages open', (t) async {
    await boot(t);
    await t.tap(find.text('SETTINGS'));
    await frames(t);
    await t.tap(find.text('Mute all audio'));
    await t.tap(find.text('Vibration'));
    await frames(t);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getBool('muted'), isTrue);
    expect(prefs.getBool('haptics'), isFalse);
    await t.tap(find.text('Privacy Policy'));
    await frames(t);
    expect(find.text('1. Information we collect'), findsOneWidget);
    await t.tap(find.byTooltip('Back'));
    await frames(t);
    await t.scrollUntilVisible(find.text('Terms of Service'), 200);
    await t.tap(find.text('Terms of Service'));
    await frames(t);
    expect(find.text('1. Licence to use'), findsOneWidget);
  });

  testWidgets('corrupt save does not crash and is kept as backup', (t) async {
    SharedPreferences.setMockInitialValues({'progress_v1': '{not json'});
    await boot(t);
    expect(LocalStorage.instance.completedCount, 0);
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('progress_v1_corrupt'), '{not json');
  });

  testWidgets('tablet: UI is scaled up 1.3x and screens lay out cleanly', (t) async {
    await boot(t, size: const Size(2064, 2752), dpr: 2); // iPad Pro 13"
    final ctx = t.element(find.text('WORLDS'));
    expect(MediaQuery.sizeOf(ctx).width, closeTo(1032 / 1.3, 0.01));
    await t.tap(find.text('WORLDS'));
    await frames(t, 30);
    await t.tap(find.text('Underground Beginning'));
    await frames(t, 30);
    await openLevelOneFromGrid(t);
    expect(t.takeException(), isNull);
  });
}

Future<void> openLevelOneFromGrid(WidgetTester t) async {
  await t.tap(find.bySemanticsLabel(RegExp(r'^Level 1\b')).first);
  await frames(t, 30);
  expect(find.text('First Flow'), findsOneWidget);
}
