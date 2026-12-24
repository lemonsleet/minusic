import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Loaded window for long collection surfaces; growth is always user-driven.
class CollectionListLimitController extends Notifier<int> {
  static const pageSize = 500;

  @override
  int build() => pageSize;

  void loadMore() => state += pageSize;
}
