import 'package:edumfa_authenticator/utils/riverpod_providers.dart';
import 'package:edumfa_authenticator/widgets/status_bar.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  testWidgets('removes an active banner when the status bar is disposed', (
    tester,
  ) async {
    final container = ProviderContainer();
    addTearDown(container.dispose);
    final showStatusBar = ValueNotifier(true);
    addTearDown(showStatusBar.dispose);
    const message = 'Network unavailable';

    await tester.pumpWidget(
      UncontrolledProviderScope(
        container: container,
        child: MaterialApp(
          home: Scaffold(
            body: ValueListenableBuilder(
              valueListenable: showStatusBar,
              builder: (context, visible, child) => visible
                  ? const StatusBar(child: SizedBox.shrink())
                  : const SizedBox.shrink(),
            ),
          ),
        ),
      ),
    );

    container.read(statusMessageProvider.notifier).state = (message, null);
    await tester.pump();
    await tester.pump();
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 250));
    expect(find.text(message), findsOneWidget);

    showStatusBar.value = false;
    await tester.pump();
    await tester.pump();
    expect(find.text(message), findsNothing);

    await tester.pump(const Duration(seconds: 5));
    expect(tester.takeException(), isNull);
  });
}
