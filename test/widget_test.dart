import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kronos/core/theme/silk_theme.dart';

void main() {
  testWidgets('SilkScope entrega la paleta clara u oscura a los widgets',
      (tester) async {
    late bool isDark;

    Widget app(SilkPalette palette) => SilkScope(
          palette: palette,
          child: Directionality(
            textDirection: TextDirection.ltr,
            child: Builder(builder: (context) {
              isDark = context.silk.isDark;
              return Text('x',
                  style: TextStyle(color: context.silk.onSurface));
            }),
          ),
        );

    await tester.pumpWidget(app(SilkPalette.light));
    expect(isDark, isFalse);

    await tester.pumpWidget(app(SilkPalette.dark));
    expect(isDark, isTrue);
  });
}
