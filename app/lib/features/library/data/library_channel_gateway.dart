import 'dart:async';

import 'package:flutter/services.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/library_platform_gateway.dart';

class ScanEventCodec {
  static ScanEvent decode(Map<Object?, Object?> map) {
    final type = map['type'] as String? ?? '';
    final processed = map['processedCount'] as int? ?? 0;
    final total = map['totalCount'] as int?;
    final requestId = map['requestId'] as String? ?? '';
    switch (type) {
      case 'batch':
        final items = (map['items'] as List<Object?>? ?? const [])
            .map((item) => _readAudio(item! as Map<Object?, Object?>))
            .toList();
        return ScanEvent.batch(
          items: items,
          processedCount: processed,
          totalCount: total,
        ).withRequestId(requestId);
      case 'failure':
        return ScanEvent.failure(
          processedCount: processed,
          totalCount: total,
          failure: ScanFailure(
            uri: map['uri'] as String? ?? '',
            reason: map['reason'] as String? ?? '无法读取文件',
            fileId: map['fileId'] as String?,
          ),
        ).withRequestId(requestId);
      case 'complete':
        return ScanEvent.complete(
          processedCount: processed,
          totalCount: total,
          isCancelled: map['isCancelled'] as bool? ?? false,
          isSuccessful: map['isSuccessful'] as bool? ?? true,
        ).withRequestId(requestId);
      default:
        throw FormatException('Unknown library event: $type');
    }
  }

  static ScannedAudio _readAudio(Map<Object?, Object?> map) {
    final identityKey = map['identityKey'] as String;
    final path = map['relativePath'] as String? ?? '';
    final fileName = path.split(RegExp(r'[\\/]')).last;
    final fallbackTitle = fileName.replaceFirst(RegExp(r'\.[^.]+$'), '');
    final title =
        _nonBlank(map['embeddedTitle']) ??
        _nonBlank(map['mediaTitle']) ??
        (fallbackTitle.isEmpty ? '未知歌曲' : fallbackTitle);
    final embeddedArtist = _knownValue(map['embeddedArtist']);
    final mediaArtist = _knownValue(map['mediaArtist']);
    final artist = displayArtistName(embeddedArtist ?? mediaArtist ?? unknownArtistName);
    final rawGenres = (map['rawGenres'] as List<Object?>? ?? const [])
        .whereType<String>()
        .where((value) => value.trim().isNotEmpty)
        .toList();
    final mediaGenre = _nonBlank(map['mediaGenre']);
    final duration = _positiveInt(map['embeddedDurationMs']) ?? _positiveInt(map['durationMs']);
    return ScannedAudio(
      source: AudioSource(
        id: map['sourceId'] as String,
        type: map['sourceType'] == 'saf' ? SourceType.saf : SourceType.mediaStore,
        uri: map['sourceUri'] as String,
        displayName: map['sourceName'] as String,
      ),
      file: AudioFileIdentity(
        externalId: map['externalId'] as String,
        identityKey: identityKey,
        uri: map['uri'] as String,
        relativePath: path,
        sizeBytes: map['sizeBytes'] as int?,
        mtimeMs: map['mtimeMs'] as int?,
        contentHash: map['contentHash'] as String?,
      ),
      metadata: AudioMetadata(
        title: title,
        artistName: artist,
        // Keyed only by the normalized singer name. The previous form
        // embedded the per-file content hash (identityKey), which split
        // one singer into one artist row per song; the MediaStore artist
        // id likewise split embedded-tag tracks from MediaStore tracks.
        artistId: scannedArtistId(artist),
        albumName: _nonBlank(map['embeddedAlbum']) ?? _nonBlank(map['albumName']),
        durationMs: duration,
        mimeType: _nonBlank(map['mimeType']),
        container: _nonBlank(map['container']),
        codec: _nonBlank(map['codec']),
        artworkRef: _nonBlank(map['artworkRef']),
        genres: rawGenres.isNotEmpty
            ? rawGenres
            : mediaGenre == null
            ? const []
            : [mediaGenre],
      ),
    );
  }

  static String? _nonBlank(Object? value) {
    final text = value as String?;
    return text == null || text.trim().isEmpty ? null : text;
  }

  static String? _knownValue(Object? value) {
    final text = _nonBlank(value);
    return text == '<unknown>' ? null : text;
  }

  static int? _positiveInt(Object? value) {
    final number = value as int?;
    return number == null || number <= 0 ? null : number;
  }
}

class MethodChannelLibraryGateway implements LibraryPlatformGateway {
  MethodChannelLibraryGateway({MethodChannel? methodChannel, EventChannel? eventChannel})
    : _methods = methodChannel ?? const MethodChannel('local_music/library'),
      _events = eventChannel ?? const EventChannel('local_music/library/events');

  final MethodChannel _methods;
  final EventChannel _events;
  late final Stream<Object?> _eventStream = _events.receiveBroadcastStream().asBroadcastStream();

  @override
  Stream<ScanEvent> scanAll(String requestId) => _scan('scanAll', requestId, null);

  @override
  Stream<ScanEvent> importSaf(String requestId, List<String> uris) =>
      _scan('importSaf', requestId, uris);

  @override
  Stream<ScanEvent> retryFailures(String requestId, List<String> uris) =>
      _scan('retryFailures', requestId, uris);

  Stream<ScanEvent> _scan(String method, String requestId, List<String>? uris) async* {
    final controller = StreamController<ScanEvent>();
    final subscription = _eventStream.listen((event) {
      if (event is! Map<Object?, Object?>) return;
      final type = event['type'];
      if (type != 'batch' && type != 'failure' && type != 'complete') return;
      final decoded = ScanEventCodec.decode(event);
      if (decoded.requestId == requestId) controller.add(decoded);
    }, onError: controller.addError);
    try {
      await _methods.invokeMethod<void>(method, {'requestId': requestId, 'uris': ?uris});
      await for (final event in controller.stream) {
        yield event;
        if (event.type == ScanEventType.complete) break;
      }
    } finally {
      await subscription.cancel();
      await controller.close();
    }
  }

  @override
  Future<List<String>> pickAudioFiles() async {
    final result = await _methods.invokeListMethod<String>('pickAudioFiles');
    return result ?? const [];
  }

  @override
  Future<String?> pickAudioDirectory() => _methods.invokeMethod<String>('pickAudioDirectory');

  @override
  Future<void> cancelScan(String requestId) =>
      _methods.invokeMethod<void>('cancelScan', {'requestId': requestId});

  @override
  Stream<String> watchChanges() => _eventStream
      .where((event) => event is Map<Object?, Object?>)
      .cast<Map<Object?, Object?>>()
      .map((event) => event['type'])
      .where((type) => type is String)
      .cast<String>()
      .where((type) => type == 'mediaStoreChanged' || type == 'sourceAvailabilityChanged');
}
