import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:just_audio/just_audio.dart';

import '../../shared/models/track.dart';
import '../../shared/services/play_history_service.dart';
import '../../shared/services/plex_service.dart';

enum QueueRepeat { off, all, one }

class GrooveAudioHandler extends BaseAudioHandler with SeekHandler {
  final AudioPlayer _player = AudioPlayer();
  final PlexService _plexService;
  final PlayHistoryService _historyService;
  final AudioSession _session;

  final List<PlexTrack> _queue = [];
  int _currentIndex = -1;
  bool _scrobbled = false;
  bool _playInterruptedByLoss = false;

  GrooveAudioHandler(this._plexService, this._historyService, this._session) {
    _listenForCurrentIndex();
    _listenForQueueEnd();
    _listenForScrobble();
    _listenForInterruptions();
    _listenForDurationUpdates();
    _broadcastPlayerState();
  }

  AudioPlayer get player => _player;

  PlexTrack? get currentTrack =>
      _currentIndex >= 0 && _currentIndex < _queue.length
          ? _queue[_currentIndex]
          : null;

  Stream<PlexTrack?> get currentTrackStream =>
      _player.currentIndexStream.map((index) =>
          index != null && index >= 0 && index < _queue.length
              ? _queue[index]
              : null);

  QueueRepeat get repeatMode {
    switch (_player.loopMode) {
      case LoopMode.off:
        return QueueRepeat.off;
      case LoopMode.all:
        return QueueRepeat.all;
      case LoopMode.one:
        return QueueRepeat.one;
    }
  }

  bool get shuffle => _player.shuffleModeEnabled;

  Stream<PlayerState> get playerStateStream => _player.playerStateStream;
  Stream<Duration> get positionStream => _player.positionStream;
  Stream<Duration?> get durationStream => _player.durationStream;

  void toggleRepeat() {
    switch (_player.loopMode) {
      case LoopMode.off:
        _player.setLoopMode(LoopMode.all);
      case LoopMode.all:
        _player.setLoopMode(LoopMode.one);
      case LoopMode.one:
        _player.setLoopMode(LoopMode.off);
    }
  }

  void toggleShuffle() {
    _player.setShuffleModeEnabled(!_player.shuffleModeEnabled);
  }

  Future<void> playTrack(PlexTrack track, {List<PlexTrack>? queue}) async {
    final tracks = queue ?? [track];
    _queue
      ..clear()
      ..addAll(tracks);

    final initialIndex = queue != null
        ? tracks.indexWhere((t) => t.ratingKey == track.ratingKey)
        : 0;

    final sources = tracks.map((t) {
      final url = _plexService.getStreamUrl(t.streamKey);
      return AudioSource.uri(Uri.parse(url));
    }).toList();

    await _session.setActive(true);
    await _player.setAudioSources(sources, initialIndex: initialIndex);
    await _player.play();
  }

  // --- BaseAudioHandler overrides ---

  @override
  Future<void> play() async {
    await _session.setActive(true);
    await _player.play();
  }

  @override
  Future<void> pause() => _player.pause();

  Future<void> resume() => _player.play();

  @override
  Future<void> stop() async {
    await _player.stop();
    _currentIndex = -1;
    _queue.clear();
    mediaItem.add(null);
    await super.stop();
  }

  @override
  Future<void> seek(Duration position) => _player.seek(position);

  Future<void> seekTo(Duration position) => _player.seek(position);

  @override
  Future<void> skipToNext() async {
    await _player.seekToNext();
  }

  @override
  Future<void> skipToPrevious() async {
    if (_player.position.inSeconds > 3) {
      await _player.seek(Duration.zero);
    } else {
      await _player.seekToPrevious();
    }
  }

  Future<void> skipNext() => skipToNext();

  bool get hasNext => _player.hasNext;

  bool get hasPrevious =>
      _currentIndex > 0 || _player.loopMode == LoopMode.all;

  // --- Internal listeners ---

  void _listenForCurrentIndex() {
    _player.currentIndexStream.listen((index) {
      if (index == null || index < 0 || index >= _queue.length) return;
      _currentIndex = index;
      _scrobbled = false;
      _updateMediaItem(_queue[index]);
    });
  }

  void _updateMediaItem(PlexTrack track) {
    final artworkUrl =
        track.thumb != null ? _plexService.getArtworkUrl(track.thumb!) : null;

    mediaItem.add(MediaItem(
      id: track.ratingKey,
      title: track.title,
      artist: track.trackArtist,
      album: track.albumTitle,
      duration:
          track.duration > 0 ? Duration(milliseconds: track.duration) : null,
      artUri: artworkUrl != null ? Uri.parse(artworkUrl) : null,
    ));
  }

  void _listenForQueueEnd() {
    _player.processingStateStream.listen((state) {
      if (state == ProcessingState.completed) {
        _recordPlay();
      }
    });
  }

  void _listenForInterruptions() {
    _session.interruptionEventStream.listen((event) async {
      if (event.begin) {
        _playInterruptedByLoss = _player.playing;
      } else {
        if (_playInterruptedByLoss &&
            event.type != AudioInterruptionType.unknown) {
          await _session.setActive(true);
          await _player.play();
        }
        _playInterruptedByLoss = false;
      }
    });

    _session.becomingNoisyEventStream.listen((_) => _player.pause());
  }

  void _listenForDurationUpdates() {
    _player.durationStream.listen((duration) {
      final current = mediaItem.value;
      if (current == null || duration == null) return;
      if (current.duration == duration) return;
      mediaItem.add(current.copyWith(duration: duration));
    });
  }

  void _listenForScrobble() {
    _player.positionStream.listen((position) {
      if (_scrobbled) return;
      final total = _player.duration;
      if (total == null || total.inMilliseconds == 0) return;
      if (position.inMilliseconds > total.inMilliseconds * 0.5) {
        _recordPlay();
      }
    });
  }

  void _recordPlay() {
    if (_scrobbled) return;
    if (_currentIndex < 0 || _currentIndex >= _queue.length) return;
    _scrobbled = true;
    final track = _queue[_currentIndex];
    _plexService.scrobble(track.ratingKey);
    _historyService.recordPlay(track);
  }

  void _broadcastPlayerState() {
    _player.playbackEventStream.listen((event) {
      final playing = _player.playing;
      playbackState.add(playbackState.value.copyWith(
        controls: [
          MediaControl.skipToPrevious,
          if (playing) MediaControl.pause else MediaControl.play,
          MediaControl.skipToNext,
        ],
        systemActions: const {
          MediaAction.seek,
          MediaAction.seekForward,
          MediaAction.seekBackward,
        },
        androidCompactActionIndices: const [0, 1, 2],
        processingState: _mapProcessingState(_player.processingState),
        playing: playing,
        updatePosition: _player.position,
        bufferedPosition: _player.bufferedPosition,
        speed: _player.speed,
      ));
    });
  }

  AudioProcessingState _mapProcessingState(ProcessingState state) {
    switch (state) {
      case ProcessingState.idle:
        return AudioProcessingState.idle;
      case ProcessingState.loading:
        return AudioProcessingState.loading;
      case ProcessingState.buffering:
        return AudioProcessingState.buffering;
      case ProcessingState.ready:
        return AudioProcessingState.ready;
      case ProcessingState.completed:
        return AudioProcessingState.completed;
    }
  }

  void dispose() {
    _player.dispose();
  }
}
