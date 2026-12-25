import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/models.dart';
import 'quran_service.dart';

/// Streams ayah-by-ayah recitation for the Qur'an reader and advances through
/// the surah automatically. UI listens with [ListenableBuilder].
class QuranAudioController extends ChangeNotifier {
  QuranAudioController() {
    _stateSub = _player.playerStateStream.listen(_onPlayerState);
  }

  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<PlayerState> _stateSub;

  List<QuranReciter> _reciters = QuranService.fallbackReciters;
  QuranReciter _reciter = QuranService.fallbackReciters.first;
  List<Ayah> _ayahs = const [];
  int _surahNumber = 0;
  int _index = -1;
  int _requestSerial = 0;
  bool _loading = false;
  bool _playing = false;
  bool _intendPlay = false;
  bool _disposed = false;
  String? _error;

  /// API-provided ayah audio per `surah/reciter`, cached for the session.
  final Map<String, Future<Map<int, String>>> _audioMaps = {};

  List<QuranReciter> get reciters => _reciters;
  QuranReciter get reciter => _reciter;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  bool get loading => _loading;
  bool get playing => _playing;
  String? get error => _error;
  int get currentIndex => _index;
  bool get hasCurrent => _index >= 0 && _index < _ayahs.length;
  bool get hasNext => _index + 1 < _ayahs.length;
  bool get hasPrevious => _index > 0;
  int? get currentAyahNumber => hasCurrent ? _ayahs[_index].ayahNumber : null;
  int get surahNumber => _surahNumber;

  String get statusLabel {
    if (_error != null) return _error!;
    if (_loading) return 'Loading recitation…';
    if (hasCurrent) {
      final number = _ayahs[_index].ayahNumber;
      return _playing ? 'Ayah $number · playing' : 'Ayah $number · paused';
    }
    return 'Tap play to listen to this surah';
  }

  /// Attaches the loaded surah. Safe to call on translation reloads: existing
  /// playback state is preserved for the same surah.
  void configure({
    required int surahNumber,
    required List<Ayah> ayahs,
    required List<QuranReciter> reciters,
    String? preferredReciterId,
  }) {
    if (_disposed) return;
    final sameSurah = _surahNumber == surahNumber && _ayahs.length == ayahs.length;
    _surahNumber = surahNumber;
    _ayahs = ayahs;
    if (reciters.isNotEmpty) {
      _reciters = reciters;
      if (preferredReciterId != null) {
        _reciter = reciters.firstWhere(
          (item) => item.id == preferredReciterId,
          orElse: () => reciters.first,
        );
      } else if (!reciters.any((item) => item.id == _reciter.id)) {
        _reciter = reciters.first;
      }
    }
    if (!sameSurah && _index >= 0) {
      _index = -1;
      _intendPlay = false;
      _playing = false;
      _loading = false;
      _error = null;
      unawaited(_player.stop().catchError((Object _) {}));
    }
    _warmAudio(_reciter);
  }

  String _audioKey(QuranReciter reciter) => '$_surahNumber/${reciter.apiId ?? reciter.id}';

  /// Starts loading the API audio index for the current surah/reciter in the
  /// background so the first tap plays immediately.
  void _warmAudio(QuranReciter reciter) {
    final apiId = reciter.apiId;
    if (_disposed || apiId == null || _surahNumber == 0 || _ayahs.isEmpty) return;
    _audioMaps.putIfAbsent(
      _audioKey(reciter),
      () => QuranService().surahAudio(_surahNumber, apiId),
    );
  }

  /// Resolves the playable URL for one ayah. API reciters use the Quran
  /// Foundation audio index; the curated fallbacks use everyayah.com directly.
  Future<String> _urlFor(QuranReciter reciter, Ayah ayah) async {
    final apiId = reciter.apiId;
    if (apiId == null) return reciter.ayahUrl(_surahNumber, ayah.ayahNumber);
    final key = _audioKey(reciter);
    final future = _audioMaps.putIfAbsent(
      key,
      () => QuranService().surahAudio(_surahNumber, apiId),
    );
    try {
      final urls = await future;
      final url = urls[ayah.ayahNumber];
      if (url == null) {
        throw StateError('No audio for ayah ${ayah.ayahNumber}');
      }
      return url;
    } catch (_) {
      _audioMaps.remove(key);
      rethrow;
    }
  }

  void _onPlayerState(PlayerState state) {
    if (_disposed) return;
    if (state.processingState == ProcessingState.completed) {
      final wasPlaying = _playing;
      _playing = false;
      if (wasPlaying || _intendPlay) notifyListeners();
      if (_intendPlay && hasNext) {
        unawaited(playAyah(_index + 1));
      } else {
        _intendPlay = false;
      }
      return;
    }
    final nowPlaying = state.playing &&
        state.processingState != ProcessingState.loading &&
        state.processingState != ProcessingState.buffering;
    if (nowPlaying != _playing) {
      _playing = nowPlaying;
      notifyListeners();
    }
  }

  Future<void> playAyah(int index) async {
    if (_disposed || index < 0 || index >= _ayahs.length) return;
    final serial = ++_requestSerial;
    final ayah = _ayahs[index];
    _index = index;
    _intendPlay = true;
    _loading = true;
    _error = null;
    notifyListeners();
    try {
      final url = await _urlFor(_reciter, ayah);
      if (_disposed || serial != _requestSerial) return;
      await _player.setAudioSource(AudioSource.uri(Uri.parse(url)));
      if (_disposed || serial != _requestSerial) return;
      _loading = false;
      notifyListeners();
      await _player.play();
    } catch (_) {
      if (_disposed || serial != _requestSerial) return;
      _loading = false;
      _playing = false;
      _intendPlay = false;
      _error = 'Could not play the recitation. Check your connection and try again.';
      notifyListeners();
    }
  }

  Future<void> toggle() async {
    if (_disposed || _loading) return;
    if (!hasCurrent) {
      await playAyah(0);
      return;
    }
    if (_error != null) {
      await playAyah(_index);
      return;
    }
    if (_player.playing) {
      await _player.pause();
      return;
    }
    if (_player.processingState == ProcessingState.completed) {
      await playAyah(_index);
      return;
    }
    _intendPlay = true;
    _error = null;
    notifyListeners();
    try {
      await _player.play();
    } catch (_) {
      if (_disposed) return;
      _playing = false;
      _intendPlay = false;
      _error = 'Could not play the recitation. Check your connection and try again.';
      notifyListeners();
    }
  }

  Future<void> next() async {
    if (_disposed) return;
    if (!hasCurrent) {
      if (_ayahs.isNotEmpty) await playAyah(0);
      return;
    }
    if (hasNext) await playAyah(_index + 1);
  }

  Future<void> previous() async {
    if (_disposed || !hasCurrent) return;
    if (_index > 0) await playAyah(_index - 1);
  }

  Future<void> selectReciter(QuranReciter value) async {
    if (_disposed || value.id == _reciter.id) return;
    _reciter = value;
    _error = null;
    _warmAudio(value);
    if (hasCurrent) {
      await playAyah(_index);
    } else {
      notifyListeners();
    }
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _requestSerial++;
    unawaited(_stateSub.cancel());
    unawaited(_player.dispose());
    super.dispose();
  }
}
