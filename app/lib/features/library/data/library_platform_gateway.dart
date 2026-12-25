import 'package:minusic/features/library/data/library_models.dart';

enum ScanEventType { batch, failure, complete }

class ScanEvent {
  const ScanEvent._({
    required this.type,
    required this.processedCount,
    this.requestId = '',
    this.totalCount,
    this.items = const [],
    this.failure,
    this.isCancelled = false,
    this.isSuccessful = true,
  });

  const ScanEvent.batch({
    required List<ScannedAudio> items,
    required int processedCount,
    int? totalCount,
  }) : this._(
         type: ScanEventType.batch,
         items: items,
         processedCount: processedCount,
         totalCount: totalCount,
       );

  const ScanEvent.failure({
    required int processedCount,
    required ScanFailure failure,
    int? totalCount,
  }) : this._(
         type: ScanEventType.failure,
         processedCount: processedCount,
         totalCount: totalCount,
         failure: failure,
       );

  const ScanEvent.complete({
    required int processedCount,
    int? totalCount,
    bool isCancelled = false,
    bool? isSuccessful,
  }) : this._(
         type: ScanEventType.complete,
         processedCount: processedCount,
         totalCount: totalCount,
         isCancelled: isCancelled,
         isSuccessful: isSuccessful ?? !isCancelled,
       );

  final ScanEventType type;
  final String requestId;
  final int processedCount;
  final int? totalCount;
  final List<ScannedAudio> items;
  final ScanFailure? failure;
  final bool isCancelled;
  final bool isSuccessful;

  ScanEvent withRequestId(String value) => ScanEvent._(
    type: type,
    requestId: value,
    processedCount: processedCount,
    totalCount: totalCount,
    items: items,
    failure: failure,
    isCancelled: isCancelled,
    isSuccessful: isSuccessful,
  );
}

abstract class LibraryPlatformGateway {
  Stream<ScanEvent> scanAll(String requestId);
  Stream<ScanEvent> importSaf(String requestId, List<String> uris);
  Future<List<String>> pickAudioFiles();
  Future<String?> pickAudioDirectory();
  Future<void> cancelScan(String requestId);
  Stream<String> watchChanges();

  Stream<ScanEvent> retryFailures(String requestId, List<String> uris) =>
      importSaf(requestId, uris);
}
