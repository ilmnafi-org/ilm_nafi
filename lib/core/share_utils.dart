import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart';

/// Shares plain text with the platform sheet, falling back to the clipboard
/// when the platform share channel is unavailable.
Future<void> shareText(
  String text, {
  String? subject,
  Rect? origin,
}) async {
  try {
    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject, sharePositionOrigin: origin),
    );
  } catch (_) {
    await copyText(text);
  }
}

Future<void> copyText(String text) async {
  try {
    await Clipboard.setData(ClipboardData(text: text));
  } catch (_) {
    // Nothing else to do; the call is best-effort.
  }
}
