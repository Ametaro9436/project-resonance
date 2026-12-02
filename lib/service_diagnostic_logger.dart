import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'music_audio_handler.dart';

class ServiceDiagnosticLogger {
  const ServiceDiagnosticLogger(this.handler);

  final MusicAudioHandler handler;

  void log(String event, {Map<String, Object?> fields = const {}}) {
    unawaited(
      handler.customAction('diagnosticLog', {
        'event': event,
        'fields': Map<String, dynamic>.from(fields),
      }).then<void>(
        (_) {},
        onError: (Object error, StackTrace stackTrace) {
          debugPrint('Diagnostic log forwarding failed');
        },
      ),
    );
  }

  Future<List<File>> getLogFiles() async {
    final result = await handler.customAction('getDiagnosticLogPaths');
    if (result is! List || result.any((path) => path is! String)) {
      throw const FormatException('Unexpected diagnostic log path response');
    }
    return result.cast<String>().map(File.new).toList();
  }

  Future<void> clear() async {
    await handler.customAction('clearDiagnosticLogs');
  }

  Future<void> flush() async {
    await handler.customAction('flushDiagnosticLogs');
  }
}

