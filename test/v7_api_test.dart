// ignore_for_file: deprecated_member_use_from_same_package
import 'package:calendar_day_view/calendar_day_view.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final start = DateTime(2026, 1, 1, 9);
  final end = DateTime(2026, 1, 1, 10);

  test('equal DayEvents share a hashCode', () {
    final a = DayEvent<String>(value: 'a', start: start, end: end, name: 'n');
    final b = DayEvent<String>(value: 'a', start: start, end: end, name: 'n');
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect({a, b}, hasLength(1));
  });

  test('DayEvent and CategorizedDayEvent stay unequal both ways', () {
    final plain = DayEvent<String>(value: 'a', start: start, end: end);
    final categorized = CategorizedDayEvent<String>(value: 'a', start: start, end: end, categoryId: 'c');
    expect(plain == categorized, isFalse);
    expect(categorized == plain, isFalse);
  });

  test('CategorizedDayEvent hash includes categoryId', () {
    final a = CategorizedDayEvent<String>(value: 'a', start: start, end: end, categoryId: 'c1');
    final b = CategorizedDayEvent<String>(value: 'a', start: start, end: end, categoryId: 'c1');
    expect(a.hashCode, b.hashCode);
    expect({a, b}, hasLength(1));
  });

  test('deprecated Dav config names still resolve to the renamed classes', () {
    final CategoryDavViewConfig config = CategoryDavViewConfig(currentDate: start);
    expect(config, isA<CategoryDayViewConfig>());
    expect(config, isA<DavViewConfig>());
  });
}
