// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/collections/data/collections_failure.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/core/theme/app_overlay_colors.dart';
import 'package:minusic/shared/overlay/app_dialog.dart';

/// Formats [PlaylistSummary.lastUsedAt] for the `playlistLastUsed` copy.
String formatPlaylistLastUsed(DateTime when, {DateTime? now}) {
  final local = when.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  if (local.year == reference.year &&
      local.month == reference.month &&
      local.day == reference.day) {
    return '${two(local.hour)}:${two(local.minute)}';
  }
  if (local.year == reference.year) {
    return '${local.month}月${local.day}日';
  }
  return '${local.year}年${local.month}月${local.day}日';
}

String _branchPrefix(BuildContext context) {
  final path = GoRouterState.of(context).uri.path;
  return path.startsWith('/mine') ? '/mine' : '/library';
}

void _backToParent(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(_branchPrefix(context));
  }
}

/// Shared name dialog for creating and renaming a playlist. Failures stay
/// inside the dialog (PAGES.md: duplicate names never silently overwrite).
Future<T?> showPlaylistNameDialog<T>(
  BuildContext context, {
  required String title,
  required String confirmLabel,
  String initialName = '',
  required Future<T> Function(String name) onSubmit,
}) {
  return showAppDialog<T>(
    context,
    builder: (dialogContext) => _PlaylistNameDialog<T>(
      title: title,
      confirmLabel: confirmLabel,
      initialName: initialName,
      onSubmit: onSubmit,
    ),
  );
}

String _failureText(AppLocalizations l10n, CollectionsFailure failure) {
  return switch (failure.kind) {
    'name_taken' => l10n.playlistNameTaken,
    'empty_name' => l10n.playlistNameEmpty,
    _ => l10n.playlistLoadFailed,
  };
}

class _PlaylistNameDialog<T> extends StatefulWidget {
  const _PlaylistNameDialog({
    required this.title,
    required this.confirmLabel,
    required this.initialName,
    required this.onSubmit,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final Future<T> Function(String name) onSubmit;

  @override
  State<_PlaylistNameDialog<T>> createState() => _PlaylistNameDialogState<T>();
}

class _PlaylistNameDialogState<T> extends State<_PlaylistNameDialog<T>> {
  late final TextEditingController _controller = TextEditingController(text: widget.initialName);
  String? _errorText;
  var _submitting = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  bool get _canSubmit => !_submitting && _controller.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _submitting = true;
      _errorText = null;
    });
    try {
      final result = await widget.onSubmit(_controller.text.trim());
      if (!mounted) return;
      Navigator.of(context).pop(result);
    } on CollectionsFailure catch (failure) {
      if (!mounted) return;
      setState(() {
        _errorText = _failureText(l10n, failure);
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _errorText = l10n.playlistLoadFailed;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final t = AppOverlayColors.of(context);
    return AppDialogShell(
      title: widget.title,
      primaryLabel: widget.confirmLabel,
      secondaryLabel: l10n.cancel,
      defaultFocusSecondary: false,
      busy: _submitting,
      labelText: l10n.playlistName,
      errorText: _errorText ?? '',
      onPrimary: _canSubmit ? _submit : null,
      onSecondary: () => Navigator.of(context).pop(),
      input: TextField(
        controller: _controller,
        autofocus: true,
        enabled: !_submitting,
        textInputAction: TextInputAction.done,
        onChanged: (_) => setState(() {}),
        onSubmitted: (_) => _submit(),
        style: TextStyle(fontSize: 15, color: t.dlgText),
        decoration: InputDecoration(
          hintText: l10n.playlistName,
          filled: true,
          fillColor: t.dlgInputBg,
          isDense: true,
          contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: _errorText != null ? t.dlgErrorText : colorsLine(context),
            ),
          ),
          enabledBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: _errorText != null ? t.dlgErrorText : colorsLine(context),
            ),
          ),
          focusedBorder: OutlineInputBorder(
            borderRadius: BorderRadius.circular(14),
            borderSide: BorderSide(
              color: _errorText != null ? t.dlgErrorText : t.dlgFocusRing,
              width: 1.5,
            ),
          ),
        ),
      ),
    );
  }

  Color colorsLine(BuildContext context) => Theme.of(context).extension<AppColors>()!.line;
}

/// Creates a playlist from the list page or from the mine card, then opens it.
Future<void> createPlaylistFlow(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final prefix = _branchPrefix(context);
  final repository = ref.read(playlistRepositoryProvider);
  final id = await showPlaylistNameDialog<String>(
    context,
    title: l10n.playlistNew,
    confirmLabel: l10n.create,
    onSubmit: (name) => repository.createPlaylist(name),
  );
  if (id == null || !context.mounted) return;
  await context.push('$prefix/playlists/$id');
}

class PlaylistsPage extends ConsumerWidget {
  const PlaylistsPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final prefix = _branchPrefix(context);
    final playlists = ref.watch(playlistsProvider);
    final items = playlists.value;
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _CollectionsHeader(
              title: l10n.playlistsTitle,
              trailing: items != null && items.isNotEmpty
                  ? IconButton(
                      onPressed: () => createPlaylistFlow(context, ref),
                      icon: const Icon(Icons.add),
                      tooltip: l10n.playlistNew,
                    )
                  : null,
            ),
            Expanded(
              child: playlists.when(
                loading: () => const Center(child: CircularProgressIndicator()),
                error: (error, stackTrace) =>
                    _PlaylistLoadError(onRetry: () => ref.invalidate(playlistsProvider)),
                data: (items) => items.isEmpty
                    ? _EmptyPlaylists(onCreate: () => createPlaylistFlow(context, ref))
                    : ListView.builder(
                        padding: const EdgeInsets.fromLTRB(18, 4, 18, 24),
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final summary = items[index];
                          return Padding(
                            padding: const EdgeInsets.only(bottom: 12),
                            child: _PlaylistCard(
                              summary: summary,
                              onTap: () => context.push('$prefix/playlists/${summary.id}'),
                            ),
                          );
                        },
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CollectionsHeader extends StatelessWidget {
  const _CollectionsHeader({required this.title, this.trailing});

  final String title;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 6, 12, 6),
      child: Row(
        children: [
          IconButton(
            onPressed: () => _backToParent(context),
            icon: const Icon(Icons.chevron_left),
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
          ),
          Expanded(
            child: Text(
              title,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(fontWeight: FontWeight.w800, color: colors.text),
            ),
          ),
          ?trailing,
        ],
      ),
    );
  }
}

class _PlaylistCard extends StatelessWidget {
  const _PlaylistCard({required this.summary, required this.onTap});

  final PlaylistSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final lastUsed = summary.lastUsedAt;
    return Material(
      color: colors.surface,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.line),
      ),
      child: InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: Theme.of(context).textTheme.titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      l10n.trackCount(summary.itemCount),
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                    if (lastUsed != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        l10n.playlistLastUsed(formatPlaylistLastUsed(lastUsed)),
                        style: TextStyle(color: colors.muted, fontSize: 12),
                      ),
                    ],
                  ],
                ),
              ),
              Icon(Icons.chevron_right, color: colors.muted),
            ],
          ),
        ),
      ),
    );
  }
}

class _EmptyPlaylists extends StatelessWidget {
  const _EmptyPlaylists({required this.onCreate});

  final VoidCallback onCreate;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.queue_music, size: 40, color: colors.muted),
            const SizedBox(height: 12),
            Text(l10n.playlistsEmpty, textAlign: TextAlign.center),
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: onCreate,
              icon: const Icon(Icons.add),
              label: Text(l10n.playlistNew),
            ),
          ],
        ),
      ),
    );
  }
}

class _PlaylistLoadError extends StatelessWidget {
  const _PlaylistLoadError({required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(l10n.playlistLoadFailed),
          const SizedBox(height: 8),
          TextButton(onPressed: onRetry, child: Text(l10n.retry)),
        ],
      ),
    );
  }
}
