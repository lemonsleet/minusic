/// Abstraction over the platform document (SAF) read/write surface.
///
/// The domain layer depends only on this interface; the Android MethodChannel
/// implementation lives in backup/data so UI and rules never touch platform
/// channels directly (AGENTS.md 4.3).
abstract interface class BackupFileGateway {
  /// Opens a pick-document picker and returns the chosen URI, or null on cancel.
  Future<String?> pickDocument();

  /// Opens a create-document picker and writes [contents] to [fileName].
  /// Returns the resulting document URI, or null when the user cancels.
  Future<String?> createDocument(String fileName, String contents);

  /// Reads a previously selected document URI back as UTF-8 text.
  Future<String> readDocument(String uri);
}
