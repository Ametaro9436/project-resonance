import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:my_music_player/operation_message.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test(
    'duration survives reload and invalid or missing values use 4 seconds',
    () async {
      for (final data in <Map<String, Object>>[
        {},
        {'operation_message_duration': 'unknown'},
        {'operation_message_duration': 3},
      ]) {
        SharedPreferences.setMockInitialValues(data);
        expect(
          await OperationMessageDuration.load(),
          OperationMessageDuration.standard,
        );
      }
      for (final duration in OperationMessageDuration.values) {
        await duration.save();
        SharedPreferences.resetStatic();
        expect(await OperationMessageDuration.load(), duration);
      }
    },
  );

  for (final accessible in [false, true]) {
    testWidgets('only the latest message remains (accessible: $accessible)', (
      tester,
    ) async {
      late BuildContext messageContext;
      await tester.pumpWidget(
        MaterialApp(
          builder: (context, child) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(accessibleNavigation: accessible),
            child: child!,
          ),
          home: Scaffold(
            body: Builder(
              builder: (context) {
                messageContext = context;
                return const SizedBox();
              },
            ),
          ),
        ),
      );

      void show(String text, OperationMessageDuration duration) =>
          showOperationMessage(messageContext, text, duration);

      show('シャッフルON', OperationMessageDuration.short);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      show('シャッフルOFF', OperationMessageDuration.short);
      await tester.pump();
      expect(find.text('シャッフルON'), findsNothing);
      expect(find.text('シャッフルOFF'), findsOneWidget);

      show('シャッフルON', OperationMessageDuration.short);
      await tester.pump();
      expect(find.text('シャッフルOFF'), findsNothing);
      expect(find.text('シャッフルON'), findsOneWidget);

      show('リピートON', OperationMessageDuration.long);
      await tester.pump();
      expect(find.text('シャッフルON'), findsNothing);
      final expectedDuration = Duration(seconds: accessible ? 8 : 6);
      expect(
        tester.widget<SnackBar>(find.byType(SnackBar)).duration,
        expectedDuration,
      );
      await tester.pump(expectedDuration - const Duration(milliseconds: 1));
      expect(find.text('リピートON'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 1));
      await tester.pumpAndSettle();
      expect(find.byType(SnackBar), findsNothing);
    });
  }
}
