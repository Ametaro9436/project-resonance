import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

enum OperationMessageDuration {
  short(2, '短い'),
  standard(4, '標準'),
  long(6, '長い'),
  relaxed(8, 'ゆっくり');

  const OperationMessageDuration(this.seconds, this.label);

  static const _key = 'operation_message_duration';

  final int seconds;
  final String label;

  static Future<OperationMessageDuration> load() async {
    final prefs = await SharedPreferences.getInstance();
    return values.asNameMap()[prefs.get(_key)] ?? standard;
  }

  Future<void> save() async {
    final prefs = await SharedPreferences.getInstance();
    if (!await prefs.setString(_key, name)) {
      throw StateError('Could not save operation message duration');
    }
  }
}

void showOperationMessage(
  BuildContext context,
  String message,
  OperationMessageDuration preference,
) {
  final duration = MediaQuery.accessibleNavigationOf(context)
      ? OperationMessageDuration.relaxed
      : preference;
  final messenger = ScaffoldMessenger.of(context);
  messenger
    ..clearSnackBars()
    ..removeCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        content: Text(message),
        duration: Duration(seconds: duration.seconds),
      ),
      snackBarAnimationStyle: AnimationStyle.noAnimation,
    );
}
