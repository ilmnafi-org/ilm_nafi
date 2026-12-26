import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:just_audio/just_audio.dart';

import '../models/models.dart';
import 'quran_service.dart';

/// Streams Qur'an recitation for the reader. Full-surah (chapter) reciters from
/// `/quran/audio/chapter-reciters` play one file per surah; ayah reciters play
/// ayah by ayah and advance automatically. UI listens with [ListenableBuilder].
class QuranAudioController extends ChangeNotifier {
  QuranAudioController() {
    _stateSub = _player.playerStateStream.listen(_onPlayerState);
  }

  /// App-wide player so recitation keeps going when the reader is closed.
  static final QuranAudioController shared = QuranAudioController();

  final AudioPlayer _player = AudioPlayer();
  late final StreamSubscription<PlayerState> _stateSub;

  List<QuranReciter> _reciters = QuranService.fallbackReciters;
  QuranReciter _reciter = QuranService.fallbackReciters.first;
  List<Ayah> _ayahs = const [];
  int _surahNumber = 0;
  String _surahName = '';
  String _surahArabicName = '';
  int _index = -1;
  int _requestSerial = 0;
  bool _loading = false;
  bool _playing = false;
  bool _intendPlay = false;
  bool _advancing = false;
  bool _disposed = false;
  String? _error;

  Future<List<Surah>>? _surahsFuture;

  /// API-provided audio per surah/reciter, cached for the session.
  final Map<String, Future<Map<int, String>>> _audioMaps = {};
  final Map<String, Future<String>> _chapterAudio = {};

  List<QuranReciter> get reciters => _reciters;
  QuranReciter get reciter => _reciter;
  bool get isChapter => _reciter.isChapter;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;
  bool get loading => _loading;
  bool get playing => _playing;
  String? get error => _error;
  int get currentIndex => _index;
  bool get hasCurrent => isChapter ? _index >= 0 : (_index >= 0 && _index < _ayahs.length);
  bool get hasNext => !isChapter && _index + 1 < _ayahs.length;
  bool get hasPrevious => !isChapter && _index > 0;
  int? get currentAyahNumber =>
      !isChapter && _index >= 0 && _index < _ayahs.length ? _ayahs[_index].ayahNumber : null;
  int get surahNumber => _surahNumber;
  String get surahName => _surahName.isEmpty ? 'Surah $_surahNumber' : _surahName;
  String get surahArabicName => _surahArabicName;

  /// Short status line for the home now-playing card.
  String get stateLabel {
    if (_error != null) return _error!;
    if (_loading) return 'Loading recitation…';
    if (!hasCurrent) return 'Ready to play';
    if (isChapter) {
      final state = _playing ? 'Playing' : 'Paused';
      return '$state · Surah $_surahNumber of 114';
    }
    final number = _ayahs[_index].ayahNumber;
    return '${_playing ? 'Playing' : 'Paused'} · Ayah $number';
  }

  String get statusLabel {
    if (_error != null) return _error!;
    if (_loading) return 'Loading recitation…';
    if (isChapter) {
      final name = _surahName.isEmpty ? 'Surah $_surahNumber' : _surahName;
      if (hasCurrent) return _playing ? '$name · playing' : '$name · paused';
      return 'Tap play to hear $name';
    }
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
    String? surahName,
    String? surahArabicName,
    String? preferredReciterId,
  }) {
    if (_disposed) return;
    final sameSurah = _surahNumber == surahNumber &&
        (isChapter || _ayahs.length == ayahs.length);
    _surahNumber = surahNumber;
    if (surahName != null && surahName.isNotEmpty) _surahName = surahName;
    if (surahArabicName != null) _surahArabicName = surahArabicName;
    _ayahs = ayahs;
    _prefetchSurahs();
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

  /// Starts loading the audio URL/index for the current surah/reciter in the
  /// background so the first tap plays immediately.
  void _warmAudio(QuranReciter reciter) {
    final apiId = reciter.apiId;
    if (_disposed || apiId == null || _surahNumber == 0) return;
    if (reciter.isChapter) {
      _chapterAudio.putIfAbsent(
        _audioKey(reciter),
        () => QuranService().chapterAudio(_surahNumber, apiId),
      );
      return;
    }
    if (_ayahs.isEmpty) return;
    _audioMaps.putIfAbsent(
      _audioKey(reciter),
      () => QuranService().surahAudio(_surahNumber, apiId),
    );
  }

  /// Resolves the playable URL for one ayah. Chapter reciters use a single
  /// full-surah file; ayah reciters use the per-ayah audio index; the curated
  /// fallbacks use everyayah.com directly.
  Future<String> _urlFor(QuranReciter reciter, Ayah? ayah) async {
    final apiId = reciter.apiId;
    if (reciter.isChapter) {
      if (apiId == null) throw StateError('Chapter recorder has no API id');
      final key = _audioKey(reciter);
      final future = _chapterAudio.putIfAbsent(
        key,
        () => QuranService().chapterAudio(_surahNumber, apiId),
      );
      try {
        return await future;
      } catch (_) {
        _chapterAudio.remove(key);
        rethrow;
      }
    }
    final target = ayah ?? (_ayahs.isNotEmpty ? _ayahs.first : null);
    if (target == null) throw StateError('No ayah loaded');
    if (apiId == null) return reciter.ayahUrl(_surahNumber, target.ayahNumber);
    final key = _audioKey(reciter);
    final future = _audioMaps.putIfAbsent(
      key,
      () => QuranService().surahAudio(_surahNumber, apiId),
    );
    try {
      final urls = await future;
      final url = urls[target.ayahNumber];
      if (url == null) {
        throw StateError('No audio for ayah ${target.ayahNumber}');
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
      if (isChapter) {
        if (_advancing) return;
        final shouldAdvance = _intendPlay || _playing;
        _playing = false;
        _intendPlay = false;
        notifyListeners();
        if (shouldAdvance) {
          _advancing = true;
          unawaited(_playNextSurah().whenComplete(() => _advancing = false));
        }
        return;
      }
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

  void _prefetchSurahs() {
    _surahsFuture ??= QuranService().surahs().catchError((Object _) => <Surah>[]);
  }

  /// After a full-surah file finishes, move on to the next surah (wrapping
  /// from 114 back to 1) using the same reciter and keep playing.
  Future<void> _playNextSurah() async {
    final from = _surahNumber;
    if (from == 0 || _disposed) return;
    final nextNumber = from >= 114 ? 1 : from + 1;
    _prefetchSurahs();
    List<Surah> catalogue = const [];
    try {
      catalogue = await _surahsFuture!;
    } catch (_) {}
    if (_disposed || _surahNumber != from) return;

    Surah? nextSurah;
    for (final surah in catalogue) {
      if (surah.number == nextNumber) {
        nextSurah = surah;
        break;
      }
    }
    var nextAyahs = const <Ayah>[];
    if (!isChapter) {
      try {
        nextAyahs = await QuranService().ayahs(nextSurah?.id ?? nextNumber);
      } catch (_) {
        if (_disposed || _surahNumber != from) return;
        _playing = false;
        _intendPlay = false;
        _error = 'Could not load the next surah. Tap play to try again.';
        notifyListeners();
        return;
      }
      if (_disposed || _surahNumber != from) return;
    }

    _surahNumber = nextNumber;
    _surahName = (nextSurah != null && nextSurah.name.isNotEmpty)
        ? nextSurah.name
        : 'Surah $nextNumber';
    _surahArabicName = nextSurah?.arabicName ?? '';
    _ayahs = nextAyahs;
    _index = -1;
    _error = null;
    _warmAudio(_reciter);
    await playAyah(0);
  }

  Future<void> playAyah(int index) async {
    if (_disposed) return;
    if (!isChapter && (index < 0 || index >= _ayahs.length)) return;
    final serial = ++_requestSerial;
    final ayah = isChapter ? null : _ayahs[index];
    _index = isChapter ? 0 : index;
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
      _intendPlay = false;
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
    if (_disposed || isChapter) return;
    if (!hasCurrent) {
      if (_ayahs.isNotEmpty) await playAyah(0);
      return;
    }
    if (hasNext) await playAyah(_index + 1);
  }

  Future<void> previous() async {
    if (_disposed || isChapter || !hasCurrent) return;
    if (_index > 0) await playAyah(_index - 1);
  }

  /// Previous ayah for ayah-by-ayah reciters, or rewind 10 seconds for a
  /// single-file full-surah recitation.
  Future<void> skipPrevious() async {
    if (_disposed) return;
    if (isChapter) {
      await seekRelative(const Duration(seconds: -10));
      return;
    }
    await previous();
  }

  /// Next ayah for ayah-by-ayah reciters, or forward 10 seconds for a
  /// single-file full-surah recitation.
  Future<void> skipNext() async {
    if (_disposed) return;
    if (isChapter) {
      await seekRelative(const Duration(seconds: 10));
      return;
    }
    await next();
  }

  Future<void> seekRelative(Duration offset) async {
    if (_disposed || !hasCurrent) return;
    final duration = _player.duration;
    final current = _player.position;
    var target = current + offset;
    if (target < Duration.zero) target = Duration.zero;
    if (duration != null && target > duration) target = duration;
    try {
      await _player.seek(target);
    } catch (_) {
      // Seeking is best-effort; playback continues from the current position.
    }
  }

  Future<void> seek(Duration position) async {
    if (_disposed || !hasCurrent) return;
    try {
      await _player.seek(position);
    } catch (_) {
      // Seeking is best-effort; playback continues from the current position.
    }
  }

  Future<void> selectReciter(QuranReciter value) async {
    if (_disposed || value.id == _reciter.id) return;
    final wasStarted = hasCurrent;
    _reciter = value;
    _error = null;
    if (wasStarted) _index = -1;
    _warmAudio(value);
    if (wasStarted) {
      await playAyah(0);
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
