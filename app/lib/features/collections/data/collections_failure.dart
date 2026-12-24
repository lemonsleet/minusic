/// Typed failure surfaced by the collections repositories.
///
/// The UI localizes [kind]; adapters never return bare strings. Known kinds:
/// `empty_name`, `name_taken`, `not_found`, `source_offline`.
class CollectionsFailure implements Exception {
  const CollectionsFailure(this.kind, {this.playlistId, this.name});

  final String kind;
  final String? playlistId;
  final String? name;

  @override
  String toString() => 'CollectionsFailure($kind)';
}
