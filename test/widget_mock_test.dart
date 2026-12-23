import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Renders faithful mock-ups of the Android home-screen widget (RemoteViews XML
/// cannot be inflated in a Flutter test), so the layout, palette and Arabic RTL
/// direction can be inspected before shipping. Sizes match the real widget
/// sizes in dp: 2x2 = 110x110, 4x2 = 250x110.
Future<void> _loadFonts() async {
  final plex = FontLoader('PlexArabic');
  for (final f in [
    'assets/fonts/IBMPlexSansArabic-Regular.ttf',
    'assets/fonts/IBMPlexSansArabic-Medium.ttf',
    'assets/fonts/IBMPlexSansArabic-SemiBold.ttf',
    'assets/fonts/IBMPlexSansArabic-Bold.ttf',
  ]) {
    plex.addFont(Future.value(await rootBundle.load(f)));
  }
  await plex.load();
}

const _bg = Color(0xFF0A0D16);
const _stroke = Color(0xFF242B3E);
const _text = Color(0xFFF2F3F8);
const _muted = Color(0xFF98A0B4);
const _accent = Color(0xFF8B7CF6);
const _barBg = Color(0xFF1B2133);

TextStyle _s(double size, {Color color = _text, FontWeight w = FontWeight.w400, double? spacing}) =>
    TextStyle(fontFamily: 'PlexArabic', fontSize: size, color: color, fontWeight: w, letterSpacing: spacing, height: 1.05);

Widget _bar(double percent, double width) => Container(
      width: width,
      height: 4,
      decoration: BoxDecoration(color: _barBg, borderRadius: BorderRadius.circular(4)),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: FractionallySizedBox(
          widthFactor: percent,
          child: Container(decoration: BoxDecoration(color: _accent, borderRadius: BorderRadius.circular(4))),
        ),
      ),
    );

Widget _shell({required bool rtl, required Widget child}) => Directionality(
      textDirection: rtl ? TextDirection.rtl : TextDirection.ltr,
      child: Container(
        decoration: BoxDecoration(
          color: _bg,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: _stroke),
        ),
        padding: const EdgeInsets.all(12),
        child: child,
      ),
    );

Widget small({required bool rtl}) {
  final t = rtl
      ? const ['DAYFLOW', '29%', '\u200E3 / 8', 'التالي؟', 'الإفطار', '7:30 ص']
      : const ['DAYFLOW', '29%', '3 / 8', "WHAT'S NEXT", 'Breakfast', '7:30 AM'];
  return _shell(
    rtl: rtl,
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(t[0], style: _s(11, color: _muted)),
        const SizedBox(height: 6),
        Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
          Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(t[1], style: _s(26, w: FontWeight.w700)))),
          const SizedBox(width: 8),
          Text(t[2], style: _s(10, color: _muted)),
        ]),
        const SizedBox(height: 8),
        _bar(0.375, double.infinity),
        const SizedBox(height: 2),
        Text(t[4], style: _s(10, w: FontWeight.w600), maxLines: 1, overflow: TextOverflow.ellipsis),
        Text(t[5], style: _s(9, color: _muted), maxLines: 1),
      ],
    ),
  );
}

Widget wide({required bool rtl}) {
  // The counts carry a left-to-right mark in the real widget (WidgetUpdater), so
  // "3 / 8" does not flip to "8 / 3" inside the RTL layout.
  final t = rtl
      ? const ['DAYFLOW', '29%', '\u200E3 / 8', 'التالي؟', 'الإفطار', '7:30 ص', '30 دقيقة']
      : const ['DAYFLOW', '29%', '3 / 8', "WHAT'S NEXT", 'Breakfast', '7:30 AM', '30 min'];
  return _shell(
    rtl: rtl,
    child: Row(
      children: [
        Expanded(
          flex: 10,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(t[0], style: _s(12, color: _muted)),
              const SizedBox(height: 4),
              Row(crossAxisAlignment: CrossAxisAlignment.baseline, textBaseline: TextBaseline.alphabetic, children: [
                Flexible(child: FittedBox(fit: BoxFit.scaleDown, alignment: AlignmentDirectional.centerStart, child: Text(t[1], style: _s(34, w: FontWeight.w700)))),
                const SizedBox(width: 8),
                Text(t[2], style: _s(12, color: _muted)),
              ]),
              const SizedBox(height: 8),
              _bar(0.375, double.infinity),
            ],
          ),
        ),
        const SizedBox(width: 16),
        Expanded(
          flex: 11,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(t[3], style: _s(10, color: _accent, spacing: 1.2)),
              const SizedBox(height: 3),
              Text(t[4], style: _s(16, w: FontWeight.w600), maxLines: 2),
              const SizedBox(height: 2),
              Text(t[5], style: _s(12, color: _muted)),
            ],
          ),
        ),
      ],
    ),
  );
}

Future<void> _shot(WidgetTester tester, Widget child, Size dp, String name) async {
  const dpr = 3.0;
  tester.view.physicalSize = Size((dp.width + 16) * dpr, (dp.height + 16) * dpr);
  tester.view.devicePixelRatio = dpr;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RepaintBoundary(
    child: Container(
      color: const Color(0xFF2A2F3A), // launcher wallpaper tone, so the widget edge is visible
      padding: const EdgeInsets.all(8),
      child: SizedBox(width: dp.width, height: dp.height, child: child),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
  expect(tester.takeException(), isNull);
  await expectLater(find.byType(RepaintBoundary).first, matchesGoldenFile('goldens/widget_$name.png'));
}

void main() {
  setUpAll(() async {
    await _loadFonts();
  });

  testWidgets('widget 2x2 en', (t) => _shot(t, small(rtl: false), const Size(110, 110), 'small_en'));
  testWidgets('widget 2x2 ar', (t) => _shot(t, small(rtl: true), const Size(110, 110), 'small_ar'));
  testWidgets('widget 4x2 en', (t) => _shot(t, wide(rtl: false), const Size(250, 110), 'wide_en'));
  testWidgets('widget 4x2 ar', (t) => _shot(t, wide(rtl: true), const Size(250, 110), 'wide_ar'));
}
