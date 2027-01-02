import 'dart:io';

// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/collections/data/collections_failure.dart';
import 'package:minusic/features/collections/data/playlist_repository.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_dialog.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/tokens.dart';

/// Formats [PlaylistSummary.lastUsedAt] for the `playlistLastUsed` copy.
/// [localeTag] comes from `Localizations.localeOf(context).toLanguageTag()` at
/// widget call sites so non-Chinese locales never get hardcoded Chinese units.
String formatPlaylistLastUsed(DateTime when, {DateTime? now, String localeTag = 'zh'}) {
  final local = when.toLocal();
  final reference = (now ?? DateTime.now()).toLocal();
  String two(int value) => value.toString().padLeft(2, '0');
  if (local.year == reference.year &&
      local.month == reference.month &&
      local.day == reference.day) {
    return '${two(local.hour)}:${two(local.minute)}';
  }
  if (local.year == reference.year) {
    return DateFormat.MMMd(localeTag).format(local);
  }
  return DateFormat.yMMMd(localeTag).format(local);
}

String playlistBranchPrefix(BuildContext context) {
  final path = GoRouterState.of(context).uri.path;
  return path.startsWith('/mine') ? '/mine' : '/library';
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
  final busy = ValueNotifier<bool>(false);
  return showAppDialog<T>(
    context: context,
    busyListenable: busy,
    builder: (dialogContext) => _PlaylistNameDialog<T>(
      title: title,
      confirmLabel: confirmLabel,
      initialName: initialName,
      busyListenable: busy,
      onSubmit: onSubmit,
    ),
  ).whenComplete(busy.dispose);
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
    required this.busyListenable,
    required this.onSubmit,
  });

  final String title;
  final String confirmLabel;
  final String initialName;
  final ValueNotifier<bool> busyListenable;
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

  bool get _canSubmit => !_submitting && _errorText == null && _controller.text.trim().isNotEmpty;

  Future<void> _submit() async {
    if (!_canSubmit) return;
    final l10n = AppLocalizations.of(context)!;
    widget.busyListenable.value = true;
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
      widget.busyListenable.value = false;
      setState(() {
        _errorText = _failureText(l10n, failure);
        _submitting = false;
      });
    } catch (_) {
      if (!mounted) return;
      widget.busyListenable.value = false;
      setState(() {
        _errorText = l10n.playlistLoadFailed;
        _submitting = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !_submitting,
      child: AppDialog(
        busy: _submitting,
        title: widget.title,
        content: TextField(
          controller: _controller,
          autofocus: true,
          enabled: !_submitting,
          textInputAction: TextInputAction.done,
          onChanged: (_) => setState(() => _errorText = null),
          onSubmitted: (_) => _submit(),
          decoration: InputDecoration(
            labelText: l10n.playlistName,
            errorText: _errorText,
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(14)),
          ),
        ),
        actions: [
          AppDialogAction(
            label: l10n.cancel,
            onPressed: _submitting ? null : () => Navigator.of(context).pop(),
          ),
          AppDialogAction(
            label: widget.confirmLabel,
            primary: true,
            onPressed: _canSubmit ? _submit : null,
          ),
        ],
      ),
    );
  }
}

/// Creates a playlist, then opens its in-app song list page.
Future<void> createPlaylistFlow(BuildContext context, WidgetRef ref) async {
  final l10n = AppLocalizations.of(context)!;
  final prefix = playlistBranchPrefix(context);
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

/// The playlist section embedded in the Mine page (v1.13 §2.4): playlists
/// are a list under the artist/album cards, not a separate page. Zero
/// playlists is the real default and shows a dashed empty state with a
/// create-first CTA; tapping a row opens the in-app song list page.
class MinePlaylistSection extends ConsumerWidget {
  const MinePlaylistSection({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final prefix = playlistBranchPrefix(context);
    final playlists = ref.watch(playlistsProvider);
    final items = playlists.value ?? const <PlaylistSummary>[];
    final trackTotal = items.fold<int>(0, (sum, item) => sum + item.itemCount);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Flexible(
              child: Text(
                l10n.minePlaylists,
                style: TextStyle(color: colors.text, fontSize: 18, fontWeight: FontWeight.w800),
              ),
            ),
            if (items.isNotEmpty) ...[
              const SizedBox(width: 9),
              Text(
                l10n.minePlaylistSummary(items.length, trackTotal),
                style: TextStyle(color: colors.muted, fontSize: 12),
              ),
              const SizedBox(width: 8),
            ],
            const Spacer(),
            TextButton.icon(
              key: const Key('mine-playlist-new'),
              onPressed: () => createPlaylistFlow(context, ref),
              icon: MinusicIcon(MinusicIcons.plus, size: 18, color: colors.accentFg),
              label: Text(l10n.playlistNew),
              style: TextButton.styleFrom(
                minimumSize: const Size(48, 48),
                foregroundColor: colors.accentFg,
              ),
            ),
          ],
        ),
        const SizedBox(height: 4),
        if (playlists.hasError && playlists.value == null)
          AppSurfaceCard(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Expanded(child: Text(l10n.playlistLoadFailed)),
                TextButton(
                  onPressed: () => ref.invalidate(playlistsProvider),
                  child: Text(l10n.retry),
                ),
              ],
            ),
          )
        else if (items.isEmpty)
          _EmptyPlaylists(onCreate: () => createPlaylistFlow(context, ref))
        else
          for (final summary in items) ...[
            _PlaylistRow(
              summary: summary,
              onTap: () => context.push('$prefix/playlists/${summary.id}'),
            ),
          ],
      ],
    );
  }
}

class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow({required this.summary, required this.onTap});

  final PlaylistSummary summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final lastUsed = summary.lastUsedAt;
    final detail = [
      l10n.trackCount(summary.itemCount),
      if (lastUsed != null)
        l10n.playlistLastUsed(
          formatPlaylistLastUsed(
            lastUsed,
            localeTag: Localizations.localeOf(context).toLanguageTag(),
          ),
        ),
    ].join(' · ');
    return Semantics(
      button: true,
      label: '${summary.name}，$detail',
      child: UiPressable(
        onTap: onTap,
        builder: (context, pressed) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: SizedBox.square(
                  dimension: 72,
                  child: ColoredBox(
                    color: colors.accentSoft,
                    child: summary.cover == null
                        ? MinusicIcon(MinusicIcons.listMusic, color: colors.accentFg, size: 26)
                        : Image.file(
                            File(summary.cover!),
                            fit: BoxFit.cover,
                            cacheWidth: 200,
                            errorBuilder: (_, _, _) => MinusicIcon(
                              MinusicIcons.listMusic,
                              color: colors.accentFg,
                              size: 26,
                            ),
                          ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      summary.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: colors.text,
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      detail,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: colors.muted, fontSize: 12),
                    ),
                  ],
                ),
              ),
              ExcludeSemantics(
                child: MinusicIcon(MinusicIcons.forward, color: colors.muted, size: 18),
              ),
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
    return CustomPaint(
      painter: _DashedBorderPainter(color: colors.line),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
        child: Column(
          children: [
            MinusicIcon(MinusicIcons.listMusic, size: 36, color: colors.muted),
            const SizedBox(height: 12),
            Text(
              l10n.playlistsEmpty,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.text, fontSize: 15, fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              l10n.playlistEmptyHint,
              textAlign: TextAlign.center,
              style: TextStyle(color: colors.muted, fontSize: 13),
            ),
            const SizedBox(height: 16),
            FilledButton.icon(
              key: const Key('mine-playlist-create-first'),
              onPressed: onCreate,
              icon: MinusicIcon(MinusicIcons.plus, size: 18, color: UiColors.primaryText(context)),
              label: Text(l10n.playlistCreateFirst),
              style: FilledButton.styleFrom(
                minimumSize: const Size(48, 48),
                backgroundColor: UiColors.primaryFill(context),
                foregroundColor: UiColors.primaryText(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Dashed rounded-rectangle border for the zero-playlist empty state.
class _DashedBorderPainter extends CustomPainter {
  const _DashedBorderPainter({required this.color});

  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.2;
    final path = Path()
      ..addRRect(RRect.fromRectAndRadius(Offset.zero & size, const Radius.circular(16)));
    const dash = 6.0;
    const gap = 4.0;
    for (final metric in path.computeMetrics()) {
      var distance = 0.0;
      while (distance < metric.length) {
        final end = (distance + dash).clamp(0.0, metric.length);
        canvas.drawPath(metric.extractPath(distance, end), paint);
        distance = end + gap;
      }
    }
  }

  @override
  bool shouldRepaint(_DashedBorderPainter oldDelegate) => oldDelegate.color != color;
}
