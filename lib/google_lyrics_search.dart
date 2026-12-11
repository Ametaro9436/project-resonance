import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

Future<bool> _openBrowser(Uri uri) =>
    launchUrl(uri, mode: LaunchMode.externalApplication);

Future<void> searchLyricsOnGoogle(
  BuildContext context, {
  required String title,
  required String? artist,
  required VoidCallback onLaunchFailed,
  Future<bool> Function(Uri) openBrowser = _openBrowser,
}) async {
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: const Text('Google で歌詞を検索'),
      content: const Text('曲名とアーティスト名を Google に送信し、ブラウザで検索します。'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('キャンセル'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('検索'),
        ),
      ],
    ),
  );
  if (confirmed != true || !context.mounted) return;
  final uri = Uri.https('www.google.com', '/search', {
    'q': '$title ${artist ?? ''} 歌詞',
  });
  try {
    if (!await openBrowser(uri) && context.mounted) {
      onLaunchFailed();
    }
  } catch (_) {
    if (context.mounted) onLaunchFailed();
  }
}
