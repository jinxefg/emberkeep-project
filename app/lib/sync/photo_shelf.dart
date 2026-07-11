import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image/image.dart' as img;
import 'package:supabase_flutter/supabase_flutter.dart';

/// Squeeze a picked photo down before it travels (the compress-before-upload
/// call, 2026-07-11): native decode capped at [maxEdge] on the long side —
/// the platform scales while decoding, so a 12MP original never fully
/// inflates in memory — then re-encoded as JPEG. Phone-screen scrapbook
/// photos land around 100–300 KB instead of megabytes.
Future<Uint8List> compressPhoto(
  Uint8List bytes, {
  int maxEdge = 1400,
  int quality = 82,
}) async {
  final buffer = await ui.ImmutableBuffer.fromUint8List(bytes);
  final descriptor = await ui.ImageDescriptor.encoded(buffer);
  int? targetWidth, targetHeight;
  if (descriptor.width >= descriptor.height) {
    if (descriptor.width > maxEdge) targetWidth = maxEdge;
  } else {
    if (descriptor.height > maxEdge) targetHeight = maxEdge;
  }
  final codec = await descriptor.instantiateCodec(
    targetWidth: targetWidth,
    targetHeight: targetHeight,
  );
  final frame = await codec.getNextFrame();
  final image = frame.image;
  try {
    final raw =
        await image.toByteData(format: ui.ImageByteFormat.rawStraightRgba);
    return Uint8List.fromList(img.encodeJpg(
      img.Image.fromBytes(
        width: image.width,
        height: image.height,
        bytes: raw!.buffer,
        numChannels: 4,
      ),
      quality: quality,
    ));
  } finally {
    image.dispose();
    codec.dispose();
    descriptor.dispose();
    buffer.dispose();
  }
}

/// The shared project's photo bucket hasn't been created yet — the one-paste
/// SQL (which now includes it) hasn't run. Scraps stay wordy until it has.
class PhotoBucketMissingException implements Exception {
  const PhotoBucketMissingException();

  @override
  String toString() => 'PhotoBucketMissingException(ek-scrapbook)';
}

/// The scrapbook's cloud shelf: photos in the shared project's private
/// `ek-scrapbook` bucket, one folder per user (RLS on the folder name).
/// Metadata rides in ek_sync with the scrap; the bytes live here.
class PhotoShelf {
  PhotoShelf(this._client);

  final SupabaseClient _client;

  static const bucket = 'ek-scrapbook';

  // Session-scoped bytes cache so a scroll through the rooms doesn't
  // re-download; trimmed roughly (insertion order) past ~48 photos.
  final _cache = <String, Uint8List>{};
  final _inflight = <String, Future<Uint8List>>{};

  String pathFor(String scrapId) =>
      '${_client.auth.currentUser!.id}/$scrapId.jpg';

  /// Upload a compressed JPEG for [scrapId]; returns the stored path the
  /// scrap should carry. Upsert, so re-picking a photo just replaces it.
  Future<String> upload(String scrapId, Uint8List jpeg) async {
    final path = pathFor(scrapId);
    try {
      await _client.storage.from(bucket).uploadBinary(
            path,
            jpeg,
            fileOptions:
                const FileOptions(contentType: 'image/jpeg', upsert: true),
          );
    } on StorageException catch (e) {
      if (_bucketMissing(e)) throw const PhotoBucketMissingException();
      rethrow;
    }
    _trim();
    _cache[path] = jpeg;
    return path;
  }

  Future<Uint8List> fetch(String path) {
    final hit = _cache[path];
    if (hit != null) return Future.value(hit);
    return _inflight.putIfAbsent(path, () async {
      try {
        final bytes = await _client.storage.from(bucket).download(path);
        _trim();
        _cache[path] = bytes;
        return bytes;
      } finally {
        _inflight.remove(path);
      }
    });
  }

  /// Best effort — a scrap deletion shouldn't fail because its photo was
  /// already gone (or the network was). Orphaned bytes are just bytes.
  Future<void> delete(String path) async {
    _cache.remove(path);
    try {
      await _client.storage.from(bucket).remove([path]);
    } on Exception {
      // leave it; the scrap's tombstone is what matters
    }
  }

  void _trim() {
    while (_cache.length >= 48) {
      _cache.remove(_cache.keys.first);
    }
  }

  /// Storage 404s both for a missing object and a missing bucket; only the
  /// latter means "the SQL hasn't run".
  static bool _bucketMissing(StorageException e) =>
      e.statusCode == '404' && e.message.toLowerCase().contains('bucket');
}
