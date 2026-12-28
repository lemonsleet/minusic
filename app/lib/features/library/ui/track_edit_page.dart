import 'dart:io';

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/track_editor_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/shared/widgets/app_surface_card.dart';
import 'package:minusic/shared/widgets/genre_picker_sheet.dart';

class TrackEditPage extends ConsumerStatefulWidget {
  const TrackEditPage({super.key, required this.trackId});

  final String trackId;

  @override
  ConsumerState<TrackEditPage> createState() => _TrackEditPageState();
}

class _TrackEditPageState extends ConsumerState<TrackEditPage> {
  final _title = TextEditingController();
  final _artist = TextEditingController();
  final _album = TextEditingController();
  final _lyrics = TextEditingController();
  final _titleFocus = FocusNode();
  final _scroll = ScrollController();
  final _titleKey = GlobalKey();
  var _hydrated = false;
  var _saving = false;
  var _importingLyrics = false;
  var _lyricsSource = 'paste';
  String? _lyricsFileName;
  String? _lyricsError;
  String? _titleError;
  String? _saveError;
  var _genreNames = const <String>[];
  String? _artworkRef;
  bool _programmaticLyricsChange = false;
  String? _tagArtistName;
  var _artistIsManual = false;
  var _restoreArtist = false;

  @override
  void initState() {
    super.initState();
    final initial = ref.read(trackDetailProvider(widget.trackId)).value;
    if (initial != null) _hydrate(initial);
  }

  @override
  void dispose() {
    _title.dispose();
    _artist.dispose();
    _album.dispose();
    _lyrics.dispose();
    _titleFocus.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _hydrate(TrackDetail detail) {
    _title.text = detail.title;
    _artist.text = detail.artistName;
    _album.text = detail.albumName ?? '';
    _lyrics.text = detail.lyricsText ?? '';
    _lyricsSource = detail.lyricsSource ?? 'paste';
    _lyricsFileName = detail.lyricsFileName;
    _genreNames = detail.effectiveGenreNames;
    _artworkRef = detail.artworkRef;
    _tagArtistName = detail.tagArtistName;
    _artistIsManual = detail.artistSource == 'manual';
    _restoreArtist = false;
    _hydrated = true;
  }

  Future<void> _pickLyrics() async {
    if (_importingLyrics || _saving) return;
    final l10n = AppLocalizations.of(context)!;
    setState(() {
      _importingLyrics = true;
      _lyricsError = null;
    });
    try {
      final result = await ref.read(lyricsFilePickerProvider).pickLyricsFile();
      if (!mounted || result == null) return;
      setState(() {
        _programmaticLyricsChange = true;
        _lyrics.text = result.text;
        _programmaticLyricsChange = false;
        _lyricsSource = 'file';
        _lyricsFileName = result.fileName;
      });
    } catch (_) {
      if (mounted) setState(() => _lyricsError = l10n.lyricsImportFailed);
    } finally {
      if (mounted) setState(() => _importingLyrics = false);
    }
  }

  Future<void> _editGenres() async {
    await showGenrePicker(context, trackId: widget.trackId);
    if (!mounted) return;
    ref.invalidate(trackDetailProvider(widget.trackId));
    try {
      final fresh = await ref.read(trackDetailProvider(widget.trackId).future);
      if (mounted && fresh != null) {
        setState(() => _genreNames = fresh.effectiveGenreNames);
      }
    } catch (_) {
      // The genre picker already surfaced its own save failure.
    }
  }

  Future<void> _save() async {
    if (_saving || !_hydrated) return;
    final l10n = AppLocalizations.of(context)!;
    if (_title.text.trim().isEmpty) {
      setState(() => _titleError = l10n.trackTitleRequired);
      _titleFocus.requestFocus();
      final fieldContext = _titleKey.currentContext;
      if (fieldContext != null) {
        await Scrollable.ensureVisible(fieldContext, duration: const Duration(milliseconds: 220));
      }
      return;
    }
    setState(() {
      _saving = true;
      _saveError = null;
      _titleError = null;
    });
    final container = ProviderScope.containerOf(context, listen: false);
    try {
      await ref
          .read(trackEditorRepositoryProvider)
          .saveTrackEdits(
            trackId: widget.trackId,
            title: _title.text,
            artistName: _artist.text,
            albumName: _album.text,
            lyricsText: _lyrics.text,
            lyricsSource: _lyricsSource,
            lyricsFileName: _lyricsFileName,
            restoreArtist: _restoreArtist,
          );
      container.invalidate(trackDetailProvider(widget.trackId));
      if (!mounted) return;
      Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      setState(() => _saveError = l10n.trackEditSaveFailed);
    } finally {
      if (mounted && _saving) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final colors = Theme.of(context).extension<AppColors>()!;
    final detailAsync = ref.watch(trackDetailProvider(widget.trackId));
    final value = detailAsync.value;
    if (!_hydrated && value != null) _hydrate(value);

    final lines = _lyrics.text.trim().isEmpty ? 0 : _lyrics.text.trim().split('\n').length;
    final chars = _lyrics.text.runes.length;
    final isLrc = isLrcLyrics(_lyrics.text);
    final previewTitle = _title.text.trim().isEmpty ? l10n.trackTitleLabel : _title.text.trim();
    final previewArtist = _artist.text.trim().isEmpty ? l10n.unknownArtist : _artist.text.trim();
    final bottomInset = MediaQuery.viewPaddingOf(context).bottom;

    return PopScope(
      canPop: !_saving,
      child: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color.lerp(colors.background, colors.accentSoft, 0.46)!, colors.background],
          ),
        ),
        child: SafeArea(
          bottom: false,
          child: detailAsync.when(
            skipLoadingOnReload: true,
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (_, _) => _EditorUnavailable(l10n: l10n),
            data: (detail) => detail == null && !_hydrated
                ? _EditorUnavailable(l10n: l10n)
                : ListView(
                    controller: _scroll,
                    keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
                    padding: EdgeInsets.fromLTRB(18, 10, 18, 112 + bottomInset),
                    children: [
                      _Header(
                        l10n: l10n,
                        onBack: _saving ? null : () => Navigator.of(context).maybePop(),
                      ),
                      const SizedBox(height: 18),
                      _PreviewCard(
                        title: previewTitle,
                        subtitle: previewArtist,
                        album: _album.text.trim(),
                        artworkPath: _artworkRef,
                      ),
                      if (_saveError != null) ...[
                        const SizedBox(height: 14),
                        Semantics(
                          liveRegion: true,
                          child: _InlineNotice(text: _saveError!, isError: true),
                        ),
                      ],
                      const SizedBox(height: 24),
                      _SectionLabel(title: l10n.basicInfoSection, icon: Icons.tune),
                      const SizedBox(height: 10),
                      AppSurfaceCard(
                        radius: 24,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            KeyedSubtree(
                              key: _titleKey,
                              child: _LabeledField(
                                label: l10n.trackTitleLabel,
                                errorText: _titleError,
                                child: TextField(
                                  key: const Key('track-edit-title-field'),
                                  controller: _title,
                                  readOnly: _saving,
                                  focusNode: _titleFocus,
                                  textInputAction: TextInputAction.next,
                                  maxLength: 120,
                                  decoration: appInputDecoration(context: context),
                                  onChanged: (_) => setState(() {
                                    if (_titleError != null && _title.text.trim().isNotEmpty) {
                                      _titleError = null;
                                    }
                                  }),
                                ),
                              ),
                            ),
                            const SizedBox(height: 16),
                            _LabeledField(
                              label: l10n.trackArtistLabel,
                              child: TextField(
                                key: const Key('track-edit-artist-field'),
                                controller: _artist,
                                readOnly: _saving,
                                textInputAction: TextInputAction.next,
                                maxLength: 120,
                                decoration: appInputDecoration(context: context),
                                onChanged: (_) => setState(() => _restoreArtist = false),
                              ),
                            ),
                            if (_tagArtistName != null &&
                                !_restoreArtist &&
                                (_artistIsManual || _artist.text.trim() != _tagArtistName)) ...[
                              Align(
                                alignment: Alignment.centerLeft,
                                child: TextButton.icon(
                                  key: const Key('track-edit-restore-artist'),
                                  onPressed: _saving
                                      ? null
                                      : () => setState(() {
                                          _artist.text = _tagArtistName!;
                                          _restoreArtist = true;
                                        }),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    foregroundColor: colors.accentFg,
                                  ),
                                  icon: const Icon(Icons.restart_alt_rounded, size: 18),
                                  label: Text('${l10n.restoreTagArtist}（$_tagArtistName）'),
                                ),
                              ),
                            ],
                            const SizedBox(height: 16),
                            _LabeledField(
                              label: l10n.trackAlbumLabel,
                              child: TextField(
                                key: const Key('track-edit-album-field'),
                                controller: _album,
                                readOnly: _saving,
                                textInputAction: TextInputAction.done,
                                maxLength: 160,
                                decoration: appInputDecoration(context: context),
                                onChanged: (_) => setState(() {}),
                              ),
                            ),
                            const SizedBox(height: 12),
                            _GenreEntry(
                              label: l10n.trackManualGenresLabel,
                              actionLabel: l10n.editGenres,
                              genres: _genreNames,
                              onTap: _editGenres,
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 24),
                      _SectionLabel(title: l10n.lyricsSection, icon: Icons.lyrics_outlined),
                      const SizedBox(height: 10),
                      AppSurfaceCard(
                        radius: 24,
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.lyricsInputLabel,
                                    style: Theme.of(context).textTheme.titleSmall
                                        ?.copyWith(fontWeight: FontWeight.w600, color: colors.text),
                                  ),
                                ),
                                _MiniBadge(
                                  label: isLrc ? l10n.lrcLyricsLabel : l10n.plainLyricsLabel,
                                ),
                              ],
                            ),
                            const SizedBox(height: 6),
                            Text(
                              l10n.lyricsInputHint,
                              style: TextStyle(color: colors.muted, fontSize: 12.5, height: 1.45),
                            ),
                            const SizedBox(height: 12),
                            TextField(
                              key: const Key('track-edit-lyrics-field'),
                              controller: _lyrics,
                              readOnly: _saving,
                              minLines: 7,
                              maxLines: 12,
                              textAlignVertical: TextAlignVertical.top,
                              style: const TextStyle(fontSize: 14.5, height: 1.6),
                              decoration: appInputDecoration(context: context),
                              onChanged: (_) => setState(() {
                                if (!_programmaticLyricsChange) {
                                  _lyricsSource = 'paste';
                                }
                              }),
                            ),
                            const SizedBox(height: 10),
                            Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    l10n.lyricsTextStats(lines, chars),
                                    style: TextStyle(color: colors.muted, fontSize: 12),
                                  ),
                                ),
                                Text(
                                  _lyricsSource == 'file'
                                      ? l10n.lyricsSourceFile
                                      : l10n.lyricsSourcePaste,
                                  style: TextStyle(color: colors.accentFg, fontSize: 12),
                                ),
                              ],
                            ),
                            if (_lyricsFileName != null && _lyricsSource == 'file') ...[
                              const SizedBox(height: 8),
                              Align(
                                alignment: Alignment.centerLeft,
                                child: Container(
                                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
                                  decoration: BoxDecoration(
                                    color: colors.accentSoft,
                                    borderRadius: BorderRadius.circular(10),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      ExcludeSemantics(
                                        child: Icon(
                                          Icons.description_outlined,
                                          size: 16,
                                          color: colors.accentFg,
                                        ),
                                      ),
                                      const SizedBox(width: 6),
                                      Flexible(
                                        child: Text(
                                          _lyricsFileName!,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(color: colors.text, fontSize: 12.5),
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                            ],
                            if (_lyricsError != null) ...[
                              const SizedBox(height: 12),
                              Semantics(
                                liveRegion: true,
                                child: _InlineNotice(text: _lyricsError!, isError: true),
                              ),
                            ],
                            const SizedBox(height: 14),
                            Wrap(
                              spacing: 10,
                              runSpacing: 8,
                              children: [
                                OutlinedButton.icon(
                                  key: const Key('track-edit-pick-lyrics'),
                                  onPressed: _importingLyrics ? null : _pickLyrics,
                                  style: OutlinedButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    foregroundColor: colors.accentFg,
                                    side: BorderSide(color: colors.accent.withValues(alpha: 0.38)),
                                    backgroundColor: colors.accentSoft.withValues(alpha: 0.55),
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 16,
                                      vertical: 12,
                                    ),
                                  ),
                                  icon: Icon(
                                    _importingLyrics
                                        ? Icons.hourglass_top
                                        : Icons.upload_file_outlined,
                                    size: 19,
                                  ),
                                  label: Text(
                                    _importingLyrics ? l10n.processing : l10n.pickLyricsFile,
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _lyrics.text.isEmpty || _saving
                                      ? null
                                      : () => setState(() {
                                          _programmaticLyricsChange = true;
                                          _lyrics.clear();
                                          _programmaticLyricsChange = false;
                                          _lyricsSource = 'paste';
                                          _lyricsFileName = null;
                                          _lyricsError = null;
                                        }),
                                  style: TextButton.styleFrom(
                                    minimumSize: const Size(48, 48),
                                    foregroundColor: colors.muted,
                                    shape: RoundedRectangleBorder(
                                      borderRadius: BorderRadius.circular(14),
                                    ),
                                  ),
                                  icon: const Icon(Icons.delete_outline, size: 18),
                                  label: Text(l10n.clearLyrics),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 16),
                      _InlineNotice(text: l10n.trackEditNote, icon: Icons.verified_user_outlined),
                      const SizedBox(height: 20),
                      FilledButton.icon(
                        key: const Key('track-edit-save'),
                        onPressed: _saving ? null : _save,
                        style: FilledButton.styleFrom(
                          minimumSize: const Size.fromHeight(54),
                          backgroundColor: colors.accent,
                          foregroundColor: Theme.of(context).colorScheme.onPrimary,
                          disabledBackgroundColor: colors.muted.withValues(alpha: 0.3),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                          elevation: 0,
                          textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
                        ),
                        icon: Icon(_saving ? Icons.hourglass_top : Icons.check_rounded, size: 20),
                        label: Text(_saving ? l10n.processing : l10n.save),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.l10n, required this.onBack});
  final AppLocalizations l10n;
  final VoidCallback? onBack;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return SizedBox(
      height: 52,
      child: Row(
        children: [
          Material(
            color: colors.surface,
            shape: const CircleBorder(),
            clipBehavior: Clip.antiAlias,
            child: IconButton(
              onPressed: onBack,
              icon: Icon(Icons.arrow_back_rounded, color: colors.text, size: 22),
              tooltip: MaterialLocalizations.of(context).backButtonTooltip,
              constraints: const BoxConstraints(minWidth: 48, minHeight: 48),
            ),
          ),
          Expanded(
            child: Text(
              l10n.editTrack,
              textAlign: TextAlign.center,
              style: Theme.of(context).textTheme.titleLarge
                  ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
            ),
          ),
          const SizedBox(width: 48),
        ],
      ),
    );
  }
}

class _PreviewCard extends StatelessWidget {
  const _PreviewCard({
    required this.title,
    required this.subtitle,
    required this.album,
    required this.artworkPath,
  });
  final String title;
  final String subtitle;
  final String album;
  final String? artworkPath;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Color.lerp(colors.surface, colors.accentSoft, 0.48)!, colors.surface],
        ),
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: colors.line.withValues(alpha: 0.85)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(16),
            child: SizedBox(
              width: 68,
              height: 68,
              child: artworkPath == null
                  ? _CoverFallback(colors: colors)
                  : Image.file(
                      File(artworkPath!),
                      fit: BoxFit.cover,
                      cacheWidth: 256,
                      cacheHeight: 256,
                      errorBuilder: (_, _, _) => _CoverFallback(colors: colors),
                    ),
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleMedium
                      ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
                ),
                const SizedBox(height: 4),
                Text(
                  album.isEmpty ? subtitle : '$subtitle · $album',
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: colors.muted, fontSize: 13, height: 1.35),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _CoverFallback extends StatelessWidget {
  const _CoverFallback({required this.colors});
  final AppColors colors;
  @override
  Widget build(BuildContext context) => Container(
    color: colors.accentSoft,
    alignment: Alignment.center,
    child: Icon(Icons.album_outlined, color: colors.accentFg, size: 28),
  );
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title, required this.icon});
  final String title;
  final IconData icon;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Row(
      children: [
        ExcludeSemantics(child: Icon(icon, size: 18, color: colors.accentFg)),
        const SizedBox(width: 8),
        Text(
          title,
          style: Theme.of(context).textTheme.titleMedium
              ?.copyWith(color: colors.text, fontWeight: FontWeight.w600),
        ),
      ],
    );
  }
}

class _LabeledField extends StatelessWidget {
  const _LabeledField({required this.label, required this.child, this.errorText});
  final String label;
  final Widget child;
  final String? errorText;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          label,
          style: TextStyle(color: colors.text, fontSize: 13.5, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 8),
        child,
        if (errorText != null) ...[
          const SizedBox(height: 6),
          Semantics(
            liveRegion: true,
            child: Text(
              errorText!,
              style: TextStyle(
                color: Theme.of(context).colorScheme.error,
                fontSize: 12.5,
                height: 1.3,
              ),
            ),
          ),
        ],
      ],
    );
  }
}

class _GenreEntry extends StatelessWidget {
  const _GenreEntry({
    required this.label,
    required this.actionLabel,
    required this.genres,
    required this.onTap,
  });
  final String label;
  final String actionLabel;
  final List<String> genres;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(16),
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Color.lerp(colors.surface, colors.accentSoft, 0.3),
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: colors.line.withValues(alpha: 0.8)),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 2),
              child: Icon(Icons.category_outlined, size: 20, color: colors.accentFg),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: TextStyle(color: colors.muted, fontSize: 12.5)),
                  const SizedBox(height: 6),
                  Wrap(
                    spacing: 6,
                    runSpacing: 6,
                    children: [for (final genre in genres) _MiniBadge(label: genre)],
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Text(actionLabel, style: TextStyle(color: colors.accentFg, fontSize: 13)),
          ],
        ),
      ),
    );
  }
}

class _MiniBadge extends StatelessWidget {
  const _MiniBadge({required this.label});
  final String label;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(color: colors.accentSoft, borderRadius: BorderRadius.circular(99)),
      child: Text(
        label,
        style: TextStyle(color: colors.accentFg, fontSize: 11.5, fontWeight: FontWeight.w500),
      ),
    );
  }
}

class _InlineNotice extends StatelessWidget {
  const _InlineNotice({required this.text, this.icon = Icons.info_outline, this.isError = false});
  final String text;
  final IconData icon;
  final bool isError;
  @override
  Widget build(BuildContext context) {
    final colors = Theme.of(context).extension<AppColors>()!;
    final tint = isError ? Theme.of(context).colorScheme.error : colors.accentFg;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isError ? tint.withValues(alpha: 0.08) : colors.accentSoft.withValues(alpha: 0.6),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 18, color: tint),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(color: isError ? tint : colors.text, fontSize: 12.5, height: 1.45),
            ),
          ),
        ],
      ),
    );
  }
}

class _EditorUnavailable extends StatelessWidget {
  const _EditorUnavailable({required this.l10n});
  final AppLocalizations l10n;
  @override
  Widget build(BuildContext context) => Center(
    child: Padding(
      padding: const EdgeInsets.all(24),
      child: Text(l10n.trackInfoUnavailable, textAlign: TextAlign.center),
    ),
  );
}
