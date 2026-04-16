import 'package:supabase_flutter/supabase_flutter.dart';

class HiddenItemsService {
  final SupabaseClient _client;

  HiddenItemsService(this._client);

  /// 항목 숨기기 (전체 사용자 공통)
  Future<void> hide({
    required String ratingKey,
    required String itemType,
    required String title,
  }) async {
    await _client.from('hidden_items').upsert({
      'rating_key': ratingKey,
      'item_type': itemType,
      'title': title,
    });
  }

  /// 숨긴 아티스트 rating key 목록 (전체)
  Future<Set<String>> getHiddenArtistKeys() async {
    final rows = await _client
        .from('hidden_items')
        .select('rating_key')
        .eq('item_type', 'artist');
    return rows.map((r) => r['rating_key'] as String).toSet();
  }

  /// 숨긴 앨범 rating key 목록 (전체)
  Future<Set<String>> getHiddenAlbumKeys() async {
    final rows = await _client
        .from('hidden_items')
        .select('rating_key')
        .eq('item_type', 'album');
    return rows.map((r) => r['rating_key'] as String).toSet();
  }

  /// 숨긴 항목 전체 목록 (설정 화면용)
  Future<List<Map<String, dynamic>>> getAllHiddenItems() async {
    final rows = await _client
        .from('hidden_items')
        .select('id, rating_key, item_type, title')
        .order('hidden_at', ascending: false);
    return List<Map<String, dynamic>>.from(rows);
  }

  /// 숨김 해제
  Future<void> unhide(String id) async {
    await _client.from('hidden_items').delete().eq('id', id);
  }
}
