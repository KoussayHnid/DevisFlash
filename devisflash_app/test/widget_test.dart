import 'package:devisflash_app/main.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  testWidgets('DevisFlash app renders its initial route', (tester) async {
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, state) =>
              const Scaffold(body: Center(child: Text('DevisFlash'))),
        ),
      ],
    );

    await tester.pumpWidget(DevisFlashApp(router: router));

    expect(find.text('DevisFlash'), findsOneWidget);
  });
}
