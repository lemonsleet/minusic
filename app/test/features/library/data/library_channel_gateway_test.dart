import 'package:flutter_test/flutter_test.dart';
import 'package:minusic/features/library/data/library_channel_gateway.dart';
import 'package:minusic/features/library/data/library_models.dart';

void main() {
  test('native payload prefers embedded tags and preserves all raw genres', () {
    final event = ScanEventCodec.decode({
      'type': 'batch',
      'requestId': 'request-native',
      'processedCount': 1,
      'totalCount': 1,
      'items': [
        {
          'sourceId': 'media-store',
          'sourceType': 'mediaStore',
          'sourceUri': 'content://media/external/audio/media',
          'sourceName': '设备音频',
          'externalId': '42',
          'identityKey': 'media-store:42',
          'uri': 'content://media/external/audio/media/42',
          'relativePath': 'Music/example.flac',
          'sizeBytes': 2048,
          'mtimeMs': 123456,
          'mediaTitle': '媒体标题',
          'embeddedTitle': '内嵌标题',
          'mediaArtist': '媒体歌手',
          'embeddedArtist': '内嵌歌手',
          'artistId': '7',
          'albumName': '专辑',
          'durationMs': 1000,
          'embeddedDurationMs': 2000,
          'mimeType': 'audio/flac',
          'rawGenres': ['摇滚', '独立', '摇滚'],
          'mediaGenre': '媒体流派',
          'artworkRef': '/cache/artwork/42',
        },
      ],
    });

    final audio = event.items.single;
    expect(audio.metadata.title, '内嵌标题');
    expect(audio.metadata.artistName, '内嵌歌手');
    // Keyed by normalized singer name only; the per-file identityKey must
    // never leak into the artist id (that split one singer per song).
    expect(audio.metadata.artistId, 'metadata-artist:内嵌歌手');
    expect(audio.metadata.artistId, isNot(contains('media-store:42')));
    expect(audio.metadata.durationMs, 2000);
    expect(audio.metadata.genres, ['摇滚', '独立', '摇滚']);
    expect(audio.metadata.artworkRef, '/cache/artwork/42');
    expect(event.requestId, 'request-native');
  });

  test('native payload falls back to MediaStore then filename and unknown artist', () {
    final event = ScanEventCodec.decode({
      'type': 'batch',
      'processedCount': 2,
      'items': [
        {
          'sourceId': 'media-store',
          'sourceType': 'mediaStore',
          'sourceUri': 'content://media/external/audio/media',
          'sourceName': '设备音频',
          'externalId': '8',
          'identityKey': 'media-store:8',
          'uri': 'content://media/external/audio/media/8',
          'relativePath': 'Recordings/语音备忘.m4a',
          'mediaTitle': '',
          'mediaArtist': '<unknown>',
          'mediaGenre': '录音',
          'durationMs': 0,
        },
      ],
    });

    final audio = event.items.single;
    expect(audio.metadata.title, '语音备忘');
    expect(audio.metadata.artistName, '未知歌手');
    expect(audio.metadata.artistId, 'metadata-artist:未知歌手');
    expect(audio.metadata.durationMs, isNull);
    expect(audio.metadata.genres, ['录音']);
    expect(audio.source.type, SourceType.mediaStore);
  });

  test('same singer on different files maps to one stable artist id', () {
    Map<String, Object?> item(String externalId, String hash, String artist) => {
      'sourceId': 'media-store',
      'sourceType': 'mediaStore',
      'sourceUri': 'content://media/external/audio/media',
      'sourceName': '设备音频',
      'externalId': externalId,
      'identityKey': 'content-sha256:$hash',
      'contentHash': hash,
      'uri': 'content://media/external/audio/media/$externalId',
      'relativePath': 'Music/$externalId.mp3',
      'embeddedTitle': '歌$externalId',
      'embeddedArtist': artist,
      'artistId': '7',
    };
    final event = ScanEventCodec.decode({
      'type': 'batch',
      'processedCount': 3,
      'items': [item('1', 'aaa', '林 一'), item('2', 'bbb', '林  一'), item('3', 'ccc', '周野')],
    });
    final ids = event.items.map((audio) => audio.metadata.artistId).toList();
    expect(ids[0], ids[1]);
    expect(ids[0], isNot(contains('aaa')));
    expect(ids[0], isNot(contains('bbb')));
    expect(ids[2], isNot(ids[0]));
  });

  test('embedded and MediaStore artist sources aggregate by name', () {
    final event = ScanEventCodec.decode({
      'type': 'batch',
      'processedCount': 2,
      'items': [
        {
          'sourceId': 'media-store',
          'sourceType': 'mediaStore',
          'sourceUri': 'content://media/external/audio/media',
          'sourceName': '设备音频',
          'externalId': '1',
          'identityKey': 'content-sha256:aaa',
          'uri': 'content://media/external/audio/media/1',
          'relativePath': 'Music/1.mp3',
          'embeddedArtist': 'Adele',
        },
        {
          'sourceId': 'media-store',
          'sourceType': 'mediaStore',
          'sourceUri': 'content://media/external/audio/media',
          'sourceName': '设备音频',
          'externalId': '2',
          'identityKey': 'content-sha256:bbb',
          'uri': 'content://media/external/audio/media/2',
          'relativePath': 'Music/2.mp3',
          'mediaArtist': 'adele',
          'artistId': '42',
        },
      ],
    });
    expect(event.items[0].metadata.artistId, event.items[1].metadata.artistId);
  });
}
