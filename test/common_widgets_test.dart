import 'package:campus_assistant/theme/app_theme.dart';
import 'package:campus_assistant/widgets/common/common.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _host(Widget child, {ThemeData? theme}) => MaterialApp(
  theme: theme ?? AppTheme.lightTheme,
  home: Scaffold(body: child),
);

void main() {
  testWidgets('StatusBadge shows its label in light and dark themes', (
    tester,
  ) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      await tester.pumpWidget(
        _host(
          const StatusBadge(label: 'Free', tone: StatusTone.success),
          theme: theme,
        ),
      );
      expect(find.text('Free'), findsOneWidget);
    }
  });

  testWidgets('every StatusTone has colours in both themes', (tester) async {
    for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
      final campus = theme.extension<CampusColors>()!;
      for (final tone in StatusTone.values) {
        expect(campus.tone(tone).container, isNotNull);
      }
    }
  });

  testWidgets('FilterChipBar reports the tapped option', (tester) async {
    var selected = 'all';
    await tester.pumpWidget(
      _host(
        StatefulBuilder(
          builder: (context, setState) => FilterChipBar<String>(
            options: const [
              FilterOption(value: 'all', label: 'All'),
              FilterOption(value: 'desi', label: 'Desi'),
            ],
            selected: selected,
            onSelected: (v) => setState(() => selected = v),
          ),
        ),
      ),
    );
    await tester.tap(find.text('Desi'));
    await tester.pump();
    expect(selected, 'desi');
  });

  testWidgets('AppSearchField clears and reports empty text', (tester) async {
    final changes = <String>[];
    await tester.pumpWidget(
      _host(AppSearchField(hintText: 'Search', onChanged: changes.add)),
    );
    await tester.enterText(find.byType(TextField), ' chai ');
    await tester.pump();
    expect(changes.last, 'chai');
    await tester.tap(find.byTooltip('Clear search'));
    await tester.pump();
    expect(changes.last, '');
  });

  testWidgets('EmptyState and ErrorState show actions', (tester) async {
    var tapped = 0;
    await tester.pumpWidget(
      _host(
        EmptyState(
          icon: Icons.map,
          title: 'No pins yet',
          actionLabel: 'Add pin',
          onAction: () => tapped++,
        ),
      ),
    );
    await tester.tap(find.text('Add pin'));
    expect(tapped, 1);

    await tester.pumpWidget(_host(ErrorState(onRetry: () => tapped++)));
    await tester.tap(find.text('Try again'));
    expect(tapped, 2);
  });

  testWidgets('LoadingSkeleton builds and animates', (tester) async {
    await tester.pumpWidget(_host(const LoadingSkeleton(itemCount: 2)));
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.byType(LoadingSkeleton), findsOneWidget);
  });
}
