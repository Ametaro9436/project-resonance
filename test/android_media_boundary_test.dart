import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _nativeSources =
    'third_party/audio_service/android/src/main/java/com/ryanheise/audioservice';

void main() {
  final service = File('$_nativeSources/AudioService.java').readAsStringSync();
  final plugin = File('$_nativeSources/AudioServicePlugin.java')
      .readAsStringSync();

  test('public custom actions dispatch only built-in transport controls', () {
    final callback = RegExp(
      r'public void onCustomAction\(String action, Bundle extras\) \{'
      r'([\s\S]*?)\n {8}\}',
    ).firstMatch(service);
    expect(callback, isNotNull);
    final body = callback!.group(1)!;
    expect(
      RegExp(r'listener\.(\w+)\(')
          .allMatches(body)
          .map((match) => match.group(1)),
      ['onStop', 'onFastForward', 'onRewind'],
    );
    expect(plugin, isNot(contains('invokeMethod("customAction"')));
  });

  test('browser catalog and external queue changes stay unavailable', () {
    expect(
      service,
      contains('setSessionToken(mediaSession.getSessionToken())'),
    );
    expect(service, contains('result.sendResult(Collections.emptyList())'));
    expect(service, isNot(contains('FLAG_HANDLES_QUEUE_COMMANDS')));
    expect(
      service,
      isNot(
        matches(
          RegExp(
            r'listener\.on(?:AddQueueItem|RemoveQueueItem|LoadChildren|LoadItem|'
            r'Search|PlayFrom|PrepareFrom)',
          ),
        ),
      ),
    );
    expect(service, contains('listener.onSkipToQueueItem(id)'));
  });

  test('notification deletion uses a private explicit pending intent', () {
    final manifest = File('android/app/src/main/AndroidManifest.xml')
        .readAsStringSync();
    final receiver = File('$_nativeSources/MediaButtonReceiver.java')
        .readAsStringSync();
    final deleteIntent = service.substring(
      service.indexOf('PendingIntent buildDeletePendingIntent()'),
      service.indexOf('void setState('),
    );

    expect(
      manifest,
      matches(
        RegExp(
          r'<receiver\s+'
          r'android:name="com\.ryanheise\.audioservice\.NotificationDeleteReceiver"\s+'
          r'android:exported="false"\s*/>',
        ),
      ),
    );
    expect(
      deleteIntent,
      contains('new Intent(this, NotificationDeleteReceiver.class)'),
    );
    expect(deleteIntent, contains('PendingIntent.FLAG_IMMUTABLE'));
    expect(deleteIntent, contains('PendingIntent.getBroadcast'));
    expect(receiver, isNot(contains('handleDeleteNotification')));
    expect(
      File('$_nativeSources/NotificationDeleteReceiver.java')
          .readAsStringSync(),
      contains('service.handleDeleteNotification()'),
    );
  });
}
