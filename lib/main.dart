import 'dart:io';

import 'package:audio_service/audio_service.dart';
import 'package:audio_session/audio_session.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

import 'app.dart';
import 'features/player/audio_service.dart';
import 'features/player/player_provider.dart';
import 'shared/services/play_history_service.dart';
import 'shared/services/plex_api_client.dart';
import 'shared/services/real_plex_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await dotenv.load();

  final session = await AudioSession.instance;
  await session.configure(const AudioSessionConfiguration.music());
  await session.setActive(true);

  await Supabase.initialize(
    url: dotenv.env['SUPABASE_URL']!,
    anonKey: dotenv.env['SUPABASE_ANON_KEY']!,
  );

  // Plex 설정을 Supabase에서 가져옴 (fallback: .env)
  final supabase = Supabase.instance.client;
  String plexBaseUrl = dotenv.env['PLEX_BASE_URL'] ?? '';
  String plexToken = dotenv.env['PLEX_TOKEN'] ?? '';
  try {
    final rows = await supabase.from('app_config').select().inFilter('key', ['plex_base_url', 'plex_token']);
    final map = {for (final r in rows) r['key'] as String: r['value'] as String};
    plexBaseUrl = map['plex_base_url'] ?? plexBaseUrl;
    plexToken = map['plex_token'] ?? plexToken;
  } catch (_) {}

  final plexClient = PlexApiClient(baseUrl: plexBaseUrl, token: plexToken);
  final plexService = RealPlexService(plexClient);

  final historyService = PlayHistoryService(supabase);

  final audioHandler = await AudioService.init(
    builder: () => GrooveAudioHandler(plexService, historyService, session),
    config: const AudioServiceConfig(
      androidNotificationChannelId: 'com.groove9.audio',
      androidNotificationChannelName: 'Groove9',
      androidNotificationOngoing: true,
      androidStopForegroundOnPause: true,
    ),
  );

  // macOS 메뉴바 연동
  if (Platform.isMacOS) {
    _setupMacStatusBar(audioHandler);
  }

  runApp(
    ProviderScope(
      overrides: [
        audioHandlerProvider.overrideWithValue(audioHandler),
      ],
      child: const Groove9App(),
    ),
  );
}

void _setupMacStatusBar(GrooveAudioHandler handler) {
  const channel = MethodChannel('com.groove9/statusbar');

  // 메뉴바에서 컨트롤 받기
  channel.setMethodCallHandler((call) async {
    switch (call.method) {
      case 'togglePlayPause':
        if (handler.player.playing) {
          await handler.pause();
        } else {
          await handler.play();
        }
      case 'nextTrack':
        await handler.skipToNext();
      case 'prevTrack':
        await handler.skipToPrevious();
    }
  });

  // 트랙/재생 상태 변경 시 메뉴바 업데이트
  handler.playerStateStream.listen((state) {
    final track = handler.currentTrack;
    channel.invokeMethod('updateTrack', {
      'title': track != null
          ? '${track.trackArtist} - ${track.title}'
          : 'Groove9',
      'isPlaying': state.playing,
    });
  });
}
