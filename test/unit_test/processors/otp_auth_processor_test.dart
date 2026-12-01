import 'package:edumfa_authenticator/generated/l10n.dart';
import 'package:edumfa_authenticator/processors/scheme_processors/token_import_scheme_processors/otp_auth_processor.dart';
import 'package:edumfa_authenticator/utils/globals.dart';
import 'package:edumfa_authenticator/widgets/migration_notice_popup.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

Uri enrollmentUri(String version) => Uri(
  scheme: 'edumfa-push',
  host: 'edumfa',
  path: '/Test',
  queryParameters: {
    'v': version,
    'serial': 'EDUP0001',
    'url': 'https://example.org/enroll',
    'enrollment_credential': 'test-credential',
  },
);

void main() {
  const processor = OtpAuthProcessor();

  Future<void> pumpApp(WidgetTester tester) => tester.pumpWidget(
    MaterialApp(
      navigatorKey: globalNavigatorKey,
      localizationsDelegates: const [S.delegate],
      home: const Scaffold(body: Text('Tokens')),
    ),
  );

  testWidgets(
    'unsupported enrollment shows migration instructions until dismissed',
    (tester) async {
      await pumpApp(tester);
      final result = processor.processUri(enrollmentUri('2'));
      await tester.pumpAndSettle();

      expect(find.byType(MigrationNoticeDialog), findsOneWidget);
      expect(find.text('This token requires EduMFA Push'), findsOneWidget);
      expect(find.text('Install EduMFA Push'), findsOneWidget);
      expect(find.textContaining('institution portal'), findsOneWidget);
      expect(find.textContaining('Keep this app installed'), findsOneWidget);
      await tester.pump(const Duration(seconds: 10));
      expect(find.byType(MigrationNoticeDialog), findsOneWidget);

      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(await result, isEmpty);
      expect(find.byType(MigrationNoticeDialog), findsNothing);

      final retry = processor.processUri(enrollmentUri('3'));
      await tester.pumpAndSettle();
      expect(find.byType(MigrationNoticeDialog), findsOneWidget);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(await retry, isEmpty);
    },
  );

  testWidgets('simultaneous unsupported enrollments do not stack dialogs', (
    tester,
  ) async {
    await pumpApp(tester);
    final first = processor.processUri(enrollmentUri('2'));
    final second = processor.processUri(enrollmentUri('2'));
    await tester.pumpAndSettle();

    expect(find.byType(MigrationNoticeDialog), findsOneWidget);
    expect(await second, isEmpty);
    await tester.tap(find.text('Dismiss'));
    await tester.pumpAndSettle();
    expect(await first, isEmpty);
  });

  testWidgets('supported enrollment still creates a token without prompting', (
    tester,
  ) async {
    await pumpApp(tester);
    final tokens = await processor.processUri(enrollmentUri('1'));
    await tester.pumpAndSettle();

    expect(tokens, hasLength(1));
    expect(find.byType(MigrationNoticeDialog), findsNothing);
  });

  testWidgets('malformed versions do not show the migration dialog', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(await processor.processUri(enrollmentUri('invalid')), isEmpty);
    expect(
      await processor.processUri(Uri.parse('edumfa-push://edumfa/Test')),
      isEmpty,
    );
    await tester.pumpAndSettle();

    expect(find.byType(MigrationNoticeDialog), findsNothing);
  });

  testWidgets(
    'startup notice uses the new name and does not suppress mismatch prompts',
    (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          navigatorKey: globalNavigatorKey,
          localizationsDelegates: const [S.delegate],
          home: Builder(
            builder: (context) => Scaffold(
              body: TextButton(
                onPressed: () => showMigrationNoticePopup(context),
                child: const Text('Show notice'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Show notice'));
      await tester.pumpAndSettle();
      expect(find.text('Switch to EduMFA Push'), findsOneWidget);
      expect(find.text('Install EduMFA Push'), findsOneWidget);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();

      final result = processor.processUri(enrollmentUri('2'));
      await tester.pumpAndSettle();
      expect(find.text('This token requires EduMFA Push'), findsOneWidget);
      await tester.tap(find.text('Dismiss'));
      await tester.pumpAndSettle();
      expect(await result, isEmpty);
    },
  );

  for (final mismatch in [false, true]) {
    testWidgets(
      'expanded FAQs keep actions visible on small screens (mismatch: $mismatch)',
      (tester) async {
        tester.view.physicalSize = const Size(360, 640);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: const [S.delegate],
            home: MigrationNoticeDialog(tokenVersionMismatch: mismatch),
          ),
        );
        await tester.pumpAndSettle();

        for (final question in [
          'Can I keep using this app?',
          'How do I move to the new app?',
        ]) {
          await tester.ensureVisible(find.text(question));
          await tester.pumpAndSettle();
          await tester.tap(find.text(question));
          await tester.pumpAndSettle();
        }

        expect(tester.takeException(), isNull);
        expect(find.text('Install EduMFA Push').hitTestable(), findsOneWidget);
        expect(find.text('Dismiss').hitTestable(), findsOneWidget);
        expect(
          find.text(
            'Install EduMFA Push, then roll out a new token from your institution portal and enroll it in the new app.',
          ),
          findsOneWidget,
        );
      },
    );
  }
}
