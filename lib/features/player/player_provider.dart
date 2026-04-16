import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:just_audio/just_audio.dart';

import '../../shared/models/track.dart';
import 'audio_service.dart';

/// main.dart에서 초기화 후 이 Provider에 주입
final audioHandlerProvider = Provider<GrooveAudioHandler>((ref) {
  throw UnimplementedError('audioHandlerProvider must be overridden');
});

/// 기존 코드 호환용 alias
final audioServiceProvider = Provider<GrooveAudioHandler>((ref) {
  return ref.watch(audioHandlerProvider);
});

final currentTrackProvider = StreamProvider<PlexTrack?>((ref) {
  final handler = ref.watch(audioHandlerProvider);
  return handler.currentTrackStream;
});

final playerStateProvider = StreamProvider<PlayerState>((ref) {
  return ref.watch(audioHandlerProvider).playerStateStream;
});

final positionProvider = StreamProvider<Duration>((ref) {
  return ref.watch(audioHandlerProvider).positionStream;
});

final durationProvider = StreamProvider<Duration?>((ref) {
  return ref.watch(audioHandlerProvider).durationStream;
});
