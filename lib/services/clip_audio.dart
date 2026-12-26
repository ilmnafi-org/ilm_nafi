import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

/// Small player for adhkar and du'a clips. One clip plays at a time.
class ClipAudioController extends ChangeNotifier {
  ClipAudioController._() {
    _sub = _player.playerStateStream.listen((state) {
      final playing = state.playing &&
          state.processingState != ProcessingState.completed &&
          state.processingState != ProcessingState.loading &&
          state.processingState != ProcessingState.buffering;
      if (playing != _playing) {
        _playing = playing;
        notifyListeners();
      }
    });
  }

  static final ClipAudioController instance = ClipAudioController._();

  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<PlayerState> _sub;

  String? _url;
  bool _loading = false;
  bool _playing = false;
  String? _error;

  String? get url => _url;
  bool get loading => _loading;
  bool get playing => _playing;
  String? get error => _error;

  Future<void> toggle(String value) async {
    if (_url == value && _player.playing) {
      await _player.pause();
      return;
    }
    if (_url == value && !_player.playing) {
      try {
        await _player.play();
      } catch (_) {}
      return;
    }
    await stop();
    _url = value;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      await _player.setUrl(value);
      _loading = false;
      notifyListeners();
      await _player.play();
    } catch (_) {
      _loading = false;
      _playing = false;
      _error = 'This audio could not be played.';
      notifyListeners();
    }
  }

  Future<void> stop() async {
    _url = null;
    _loading = false;
    _playing = false;
    _error = null;
    try {
      await _player.stop();
    } catch (_) {}
    notifyListeners();
  }

  @override
  void dispose() {
    unawaited(_sub.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
