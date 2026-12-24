/// Approved preset categories (docs/product/M0-DECISIONS.md) and the explicit
/// tag aliases that map raw ID3/Vorbis genre values onto them.
///
/// Rules:
/// - Mapping is by name only: never guess a category from the file name, the
///   artist, or whether the recording has vocals.
/// - The original tag value is always preserved, even when it was mapped.
/// - Anything that does not match stays out of the presets and is reachable
///   through the unclassified view until the user classifies it manually.
class PresetGenre {
  const PresetGenre({
    required this.id,
    required this.name,
    required this.sortOrder,
    required this.aliases,
  });

  final String id;
  final String name;
  final int sortOrder;
  final List<String> aliases;
}

/// Virtual category for tracks with no effective genre; never stored.
const String unclassifiedGenreId = 'unclassified';

final Set<String> editableManualGenreIds = <String>{
  unclassifiedGenreId,
  for (final genre in presetGenres) genre.id,
};

const List<PresetGenre> presetGenres = <PresetGenre>[
  PresetGenre(
    id: 'preset:古典',
    name: '古典',
    sortOrder: 10,
    aliases: ['classical', 'classical music', '古典音乐'],
  ),
  PresetGenre(
    id: 'preset:轻音乐',
    name: '轻音乐',
    sortOrder: 20,
    aliases: ['light music', 'easy listening'],
  ),
  PresetGenre(id: 'preset:流行', name: '流行', sortOrder: 30, aliases: ['pop', 'pop music', '流行歌曲']),
  PresetGenre(id: 'preset:摇滚', name: '摇滚', sortOrder: 40, aliases: ['rock', 'rock music', '摇滚乐']),
  PresetGenre(id: 'preset:爵士', name: '爵士', sortOrder: 50, aliases: ['jazz', '爵士乐']),
  PresetGenre(id: 'preset:民谣', name: '民谣', sortOrder: 60, aliases: ['folk', 'folk music']),
  PresetGenre(
    id: 'preset:电子',
    name: '电子',
    sortOrder: 70,
    aliases: ['electronic', 'electronic music', 'edm', '电子音乐'],
  ),
  PresetGenre(
    id: 'preset:嘻哈',
    name: '嘻哈',
    sortOrder: 80,
    aliases: ['hip hop', 'hip-hop', 'hiphop', 'rap', '说唱'],
  ),
  PresetGenre(id: 'preset:原声', name: '原声', sortOrder: 90, aliases: ['acoustic', 'unplugged']),
];

/// Normalizes a tag for alias comparison: case, spacing, punctuation and word
/// separators are not significant, so `Hip-Hop`, `hip hop` and `HIP_HOP` match.
String normalizeGenreTag(String raw) => raw
    .toLowerCase()
    .replaceAll(RegExp('[^\\p{L}\\p{N}]+', unicode: true), ' ')
    .trim()
    .replaceAll(RegExp(' +'), ' ');

final Map<String, String> presetGenreAliases = <String, String>{
  for (final preset in presetGenres) normalizeGenreTag(preset.name): preset.id,
  for (final preset in presetGenres)
    for (final alias in preset.aliases) normalizeGenreTag(alias): preset.id,
};

/// Returns the preset id a raw tag maps onto, or null when it maps to nothing.
String? matchPresetGenre(String rawTag) => presetGenreAliases[normalizeGenreTag(rawTag)];

/// Stable genre id for a raw tag that does not map onto a preset.
String tagGenreId(String rawTag) => 'genre:${normalizeGenreTag(rawTag)}';
