import 'package:dayflow/core/db/day_templates.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('every template is a real day: wakes first, sleeps last, in order', () {
    for (final t in dayTemplates) {
      expect(t.blocks.first.title, 'Wake up', reason: '${t.key} must start the day');
      expect(t.blocks.last.category, 'sleep', reason: '${t.key} must end with sleep');
      var previous = -1;
      for (final b in t.blocks) {
        expect(b.startMin, greaterThan(previous), reason: '${t.key} blocks must be in time order');
        expect(b.durationMin, greaterThan(0));
        previous = b.startMin;
        expect(b.startMin + b.durationMin, lessThanOrEqualTo(1440 + 480));
      }
      // A day that cannot be kept is the problem this is meant to fix.
      expect(t.blocks.length, lessThanOrEqualTo(9), reason: '${t.key} must stay small');
    }
  });

  test('the balanced day carries the blocks he actually keeps', () {
    final categories = balancedDay.blocks.map((b) => b.category).toSet();
    expect(categories, containsAll(['quran', 'study', 'reading', 'gym', 'sleep']));
  });

  test('an unknown key falls back to the balanced day', () {
    expect(templateByKey('nonsense').key, 'balanced');
    expect(templateByKey(null).key, 'balanced');
    expect(templateByKey('light').key, 'light');
  });
}
