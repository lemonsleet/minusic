import 'package:minusic/features/library/data/library_models.dart';

ScannedAudio scannedAudio({
  String sourceId = 'media-store',
  SourceType sourceType = SourceType.mediaStore,
  String externalId = '1',
  String identityKey = 'recording-1',
  String title = '夜航',
  String artist = '林一',
  int? durationMs = 120000,
  List<String> genres = const ['独立', '摇滚'],
  String? albumName = '测试专辑',
}) {
  return ScannedAudio(
    source: AudioSource(
      id: sourceId,
      type: sourceType,
      uri: 'content://$sourceId',
      displayName: sourceId == 'media-store' ? '设备音频' : '手动来源',
    ),
    file: AudioFileIdentity(
      externalId: externalId,
      identityKey: identityKey,
      uri: 'content://$sourceId/$externalId',
      relativePath: 'Music/$externalId.mp3',
      sizeBytes: 1024,
      mtimeMs: 100,
    ),
    metadata: AudioMetadata(
      title: title,
      artistName: artist,
      artistId: 'artist-$artist',
      albumName: albumName,
      durationMs: durationMs,
      mimeType: 'audio/mpeg',
      genres: genres,
    ),
  );
}
