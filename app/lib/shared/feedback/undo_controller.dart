import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

/// One reversible action.
///
/// Undo is deliberately scoped to the latest action only (docs/arch/API.yaml
/// collections rules, docs/design/PAGES.md 3): an operation older than the
/// current entry cannot be undone, and irreversible operations never create one.
class UndoAction {
  const UndoAction({
    required this.message,
    this.revert,
    this.viewLabel,
    this.onView,
    this.tone = UndoTone.success,
  });

  final String message;

  /// Null for an informational message that cannot be undone (clear history,
  /// delete playlist): no undo affordance is offered for those.
  final Future<void> Function()? revert;
  final String? viewLabel;
  final VoidCallback? onView;
  final UndoTone tone;

  bool get undoable => revert != null;
}

enum UndoTone { success, warning }

/// Holds at most one pending undo across the app surface that shows it.
class UndoController extends Notifier<UndoAction?> {
  var _serial = 0;

  @override
  UndoAction? build() => null;

  /// Pushes a new undoable action, dropping any earlier one: only the last
  /// operation stays undoable.
  void push(UndoAction action) {
    _serial += 1;
    state = action;
  }

  void pushMessage(String message, {UndoTone tone = UndoTone.warning}) {
    push(UndoAction(message: message, tone: tone));
  }

  Future<bool> undo() async {
    final action = state;
    if (action == null) return false;
    final serial = ++_serial;
    state = null;
    final revert = action.revert;
    if (revert == null) return false;
    try {
      await revert();
    } catch (_) {
      if (serial == _serial) {
        state = UndoAction(message: action.message, revert: action.revert, tone: UndoTone.warning);
      }
      return false;
    }
    return true;
  }

  void clear() {
    _serial += 1;
    if (state != null) state = null;
  }
}

final undoControllerProvider = NotifierProvider<UndoController, UndoAction?>(UndoController.new);
