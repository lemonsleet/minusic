import 'dart:io';

import 'package:flutter/services.dart';
import 'package:minusic/ui/haptics.dart';
import 'package:path_provider/path_provider.dart';

// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/features/library/data/library_models.dart';
import 'package:minusic/features/library/data/track_editor_repository.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/cover_palette.dart';
import 'package:minusic/features/library/ui/immersive_detail_scaffold.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/shared/widgets/app_bottom_sheet.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/icons.dart';

/// PAGE-TRACK-EDIT（深色详情式，2026-12-29 定版）：封面取色渐变融进近黑整屏、
/// 左上返回纯图标，无标题、无路由标记；160dp 方形封面（圆角 8dp）居中 +
/// 右下 20dp 相机小角标；深色半透明输入框；歌词只留入口行（底部抽屉）；
/// 底部 40dp 扁胶囊「✓ 保存修改」吸底。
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
  String? _artworkRef;
  String? _coverDraft;
  bool _pickingCover = false;
  String? _coverError;

  Future<void> _pickCover() async {
    if (_saving || _pickingCover) return;
    AppHaptics.selectionClick();
    setState(() {
      _pickingCover = true;
      _coverError = null;
    });
    try {
      final path = await const MethodChannel('local_music/library')
          .invokeMethod<String>('pickTrackCover');
      if (mounted && path != null) {
        setState(() {
          _artworkRef = path;
          _coverDraft = path;
        });
      }
    } catch (_) {
      if (mounted) setState(() => _coverError = AppLocalizations.of(context)!.coverReadFailed);
    } finally {
      if (mounted) setState(() => _pickingCover = false);
    }
  }

  Future<String?> _storeCover() async {
    final draft = _coverDraft;
    if (draft == null) return null;
    final root = await getApplicationSupportDirectory();
    final directory = await Directory('${root.path}/track-covers').create(recursive: true);
    final stored = await File(draft)
        .copy('${directory.path}/${DateTime.now().microsecondsSinceEpoch}.jpg');
    return stored.path;
  }

  bool _programmaticLyricsChange = false;
  String? _tagArtistName;
  var _artistIsManual = false;
  var _restoreArtist = false;
  var _navHidden = false;
  late final ImmersiveNavVisibility _navVisibility = ref.read(immersiveNavHiddenProvider);

  @override
  void initState() {
    super.initState();
    final initial = ref.read(trackDetailProvider(widget.trackId)).value;
    if (initial != null) _hydrate(initial);
    // Editing hides the tab bar and mini disc (DESIGN.md 编辑歌曲页). The app
    // shell watches immersiveNavHiddenProvider and applies the hidden state.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted && !_navHidden) {
        _navHidden = true;
        _navVisibility.acquire();
      }
    });
  }

  @override
  void dispose() {
    // Defer past the locked build phase; safe without a Riverpod ref.
    if (_navHidden) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _navVisibility.release());
    }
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

  Future<void> _save() async {
    if (_saving || _pickingCover || !_hydrated) return;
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
      final repository = ref.read(trackEditorRepositoryProvider);
      await repository.saveTrackEdits(
        newArtworkRef: await _storeCover(),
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

  Future<void> _openLyricSheet() async {
    await showAppBottomSheet<void>(
      context: context,
      builder: (sheetContext) => _LyricSheet(
        title: _title.text.trim(),
        artist: _artist.text.trim(),
        lyrics: _lyrics,
        source: _lyricsSource,
        fileName: _lyricsFileName,
        importing: _importingLyrics,
        error: _lyricsError,
        saving: _saving,
        onPick: _pickLyrics,
        onClear: () {
          setState(() {
            _programmaticLyricsChange = true;
            _lyrics.clear();
            _programmaticLyricsChange = false;
            _lyricsSource = 'paste';
            _lyricsFileName = null;
            _lyricsError = null;
          });
          Navigator.of(sheetContext).maybePop();
        },
        onChanged: () {
          if (!_programmaticLyricsChange) _lyricsSource = 'paste';
          setState(() {});
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final detailAsync = ref.watch(trackDetailProvider(widget.trackId));
    final value = detailAsync.value;
    if (!_hydrated && value != null) _hydrate(value);

    final lines = _lyrics.text.trim().isEmpty
        ? 0
        : _lyrics.text.trim().split('\n').where((line) => line.trim().isNotEmpty).length;
    final isLrc = isLrcLyrics(_lyrics.text);
    final bottomInset = MediaQuery.viewInsetsOf(context).bottom > 0
        ? MediaQuery.viewInsetsOf(context).bottom
        : MediaQuery.viewPaddingOf(context).bottom;
    final lyricSummary = _lyrics.text.trim().isEmpty
        ? l10n.lyricsEmptyPreview
        : '${_lyricsSource == 'file' ? l10n.lyricsSourceFile : l10n.lyricsSourcePaste}'
              ' · $lines ${l10n.lyricsSection}'
              '${isLrc ? ' · ${l10n.lrcLyricsLabel}' : ' · ${l10n.plainLyricsLabel}'}'
              '${_lyricsFileName != null ? ' · $_lyricsFileName' : ''}';

    return PopScope(
      canPop: !_saving,
      child: FutureBuilder<List<Color>>(
        future: coverPaletteFor(_artworkRef),
        initialData: defaultAlbumPalette,
        builder: (context, snapshot) {
          final stops = snapshot.data ?? defaultAlbumPalette;
          return AnnotatedRegion<SystemUiOverlayStyle>(
            value: statusBarStyleForBackground(stops.first),
            child: Material(
              color: immersiveBottomBlack,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned.fill(
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [...stops, immersiveBottomBlack],
                        ),
                      ),
                    ),
                  ),
                  SafeArea(
                    bottom: false,
                    child: detailAsync.when(
                      skipLoadingOnReload: true,
                      loading: () => const Center(child: CircularProgressIndicator()),
                      error: (_, _) => _EditorUnavailable(l10n: l10n),
                      data: (detail) => detail == null && !_hydrated
                          ? _EditorUnavailable(l10n: l10n)
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: [
                                Expanded(
                                  child: ListView(
                                    controller: _scroll,
                                    keyboardDismissBehavior:
                                        ScrollViewKeyboardDismissBehavior.onDrag,
                                    padding: const EdgeInsets.fromLTRB(22, 8, 22, 12),
                                    children: [
                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: Tooltip(
                                          message: MaterialLocalizations.of(context)
                                              .backButtonTooltip,
                                          excludeFromSemantics: true,
                                          child: UiPressable(
                                            onTap: _saving
                                                ? null
                                                : () => Navigator.of(context).maybePop(),
                                            enabled: !_saving,
                                            semanticLabel: MaterialLocalizations.of(context)
                                                .backButtonTooltip,
                                            builder: (context, pressed) => SizedBox(
                                              width: 48,
                                              height: 48,
                                              child: Center(
                                                child: MinusicIcon(
                                                  MinusicIcons.back,
                                                  color: pressed ? Colors.white70 : Colors.white,
                                                  size: 24,
                                                ),
                                              ),
                                            ),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 10),
                                      Center(
                                        child: UiPressable(
                                          semanticLabel: l10n.changeTrackCover,
                                          enabled: !_saving && !_pickingCover,
                                          onTap: _pickCover,
                                          builder: (context, pressed) => DecoratedBox(
                                            decoration: BoxDecoration(
                                              borderRadius: BorderRadius.circular(8),
                                              boxShadow: const [
                                                BoxShadow(
                                                  color: Color(0x7a000000),
                                                  blurRadius: 38,
                                                  offset: Offset(0, 18),
                                                ),
                                              ],
                                            ),
                                            child: Opacity(
                                              opacity: pressed ? 0.8 : 1,
                                              child: _buildCover(),
                                            ),
                                          ),
                                        ),
                                      ),
                                      if (_coverError != null)
                                        Text(
                                          _coverError!,
                                          style: const TextStyle(color: Color(0xFFE8837A)),
                                        ),
                                      const SizedBox(height: 22),
                                      KeyedSubtree(
                                        key: _titleKey,
                                        child: _DarkField(
                                          label: l10n.trackTitleLabel,
                                          errorText: _titleError,
                                          child: TextField(
                                            key: const Key('track-edit-title-field'),
                                            controller: _title,
                                            readOnly: _saving,
                                            focusNode: _titleFocus,
                                            textInputAction: TextInputAction.next,
                                            style: const TextStyle(
                                              color: Colors.white,
                                              fontSize: 15,
                                            ),
                                            decoration: _darkInputDecoration(
                                              invalid: _titleError != null,
                                            ),
                                            onChanged: (_) => setState(() {
                                              if (_titleError != null &&
                                                  _title.text.trim().isNotEmpty) {
                                                _titleError = null;
                                              }
                                            }),
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 14),
                                      _DarkField(
                                        label: l10n.trackArtistLabel,
                                        child: TextField(
                                          key: const Key('track-edit-artist-field'),
                                          controller: _artist,
                                          readOnly: _saving,
                                          textInputAction: TextInputAction.next,
                                          style: const TextStyle(color: Colors.white, fontSize: 15),
                                          decoration: _darkInputDecoration(),
                                          onChanged: (_) => setState(() => _restoreArtist = false),
                                        ),
                                      ),
                                      if (_tagArtistName != null &&
                                          !_restoreArtist &&
                                          (_artistIsManual ||
                                              _artist.text.trim() != _tagArtistName))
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
                                              foregroundColor: immersiveCurrentTitle,
                                            ),
                                            icon: const MinusicIcon(
                                              MinusicIcons.rotateCcw,
                                              size: 18,
                                              color: immersiveCurrentTitle,
                                            ),
                                            label: Text(
                                              '${l10n.restoreTagArtist}（$_tagArtistName）',
                                            ),
                                          ),
                                        ),
                                      const SizedBox(height: 14),
                                      _DarkField(
                                        label: l10n.trackAlbumLabel,
                                        child: TextField(
                                          key: const Key('track-edit-album-field'),
                                          controller: _album,
                                          readOnly: _saving,
                                          textInputAction: TextInputAction.done,
                                          style: const TextStyle(color: Colors.white, fontSize: 15),
                                          decoration: _darkInputDecoration(),
                                          onChanged: (_) => setState(() {}),
                                        ),
                                      ),
                                      const SizedBox(height: 16),
                                      _LyricEntry(summary: lyricSummary, onTap: _openLyricSheet),
                                      if (_saveError != null)
                                        Padding(
                                          padding: const EdgeInsets.only(top: 12),
                                          child: Semantics(
                                            liveRegion: true,
                                            child: Text(
                                              _saveError!,
                                              style: const TextStyle(
                                                color: Color(0xFFE8837A),
                                                fontSize: 12,
                                              ),
                                            ),
                                          ),
                                        ),
                                      Padding(
                                        padding: const EdgeInsets.only(top: 16, bottom: 4),
                                        child: Text(
                                          l10n.trackEditNote,
                                          style: TextStyle(
                                            color: Colors.white.withValues(alpha: 0.62),
                                            fontSize: 12,
                                            height: 1.6,
                                          ),
                                        ),
                                      ),
                                      const SizedBox(height: 18),
                                    ],
                                  ),
                                ),
                                Padding(
                                  padding: EdgeInsets.fromLTRB(22, 6, 22, 18 + bottomInset),
                                  child: UiPressable(
                                    enabled: !_saving && !_pickingCover,
                                    onTap: () {
                                      AppHaptics.lightImpact();
                                      _save();
                                    },
                                    builder: (context, pressed) => Container(
                                      key: const Key('track-edit-save'),
                                      constraints: const BoxConstraints(minHeight: 40),
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: immersiveAccent.withValues(
                                          alpha: pressed || _saving ? 0.65 : 1,
                                        ),
                                        borderRadius: BorderRadius.circular(20),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          MinusicIcon(
                                            _saving ? MinusicIcons.hourglass : MinusicIcons.check,
                                            size: 17,
                                            color: immersiveAccentInk,
                                          ),
                                          const SizedBox(width: 7),
                                          Flexible(
                                            child: Text(
                                              _saving ? l10n.processing : l10n.save,
                                              style: const TextStyle(
                                                color: immersiveAccentInk,
                                                fontSize: 15,
                                                fontWeight: FontWeight.w700,
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildCover() {
    return SizedBox(
      width: 160,
      height: 160,
      child: Stack(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: Container(
              key: const Key('track-edit-cover'),
              width: 160,
              height: 160,
              color: const Color(0xFF101418),
              child: _artworkRef == null
                  ? const MinusicIcon(MinusicIcons.disc, color: Colors.white54, size: 48)
                  : Image.file(
                      File(_artworkRef!),
                      width: 160,
                      height: 160,
                      fit: BoxFit.cover,
                      cacheWidth: 480,
                      cacheHeight: 480,
                      errorBuilder: (_, _, _) =>
                          const MinusicIcon(MinusicIcons.disc, color: Colors.white54, size: 48),
                    ),
            ),
          ),
          Positioned(
            right: 4,
            bottom: 4,
            child: Container(
              key: const Key('track-edit-cover-badge'),
              width: 20,
              height: 20,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: const Color(0xD118181C),
                border: Border.all(color: Colors.white.withValues(alpha: 0.3)),
              ),
              child: const MinusicIcon(MinusicIcons.camera, size: 12, color: Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  InputDecoration _darkInputDecoration({bool invalid = false}) {
    return InputDecoration(
      filled: true,
      fillColor: Colors.white.withValues(alpha: 0.08),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(
          color: invalid ? const Color(0xFFE8837A) : Colors.white.withValues(alpha: 0.14),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(
          color: invalid ? const Color(0xFFE8837A) : Colors.white.withValues(alpha: 0.14),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(24),
        borderSide: BorderSide(
          color: invalid ? const Color(0xFFE8837A) : immersiveCurrentTitle.withValues(alpha: 0.65),
        ),
      ),
    );
  }
}

class _DarkField extends StatelessWidget {
  const _DarkField({required this.label, required this.child, this.errorText});

  final String label;
  final Widget child;
  final String? errorText;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(label, style: TextStyle(color: Colors.white.withValues(alpha: 0.62), fontSize: 12.5)),
        const SizedBox(height: 6),
        child,
        if (errorText != null)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Semantics(
              liveRegion: true,
              child: Text(
                errorText!,
                style: const TextStyle(color: Color(0xFFE8837A), fontSize: 12),
              ),
            ),
          ),
      ],
    );
  }
}

class _LyricEntry extends StatelessWidget {
  const _LyricEntry({required this.summary, required this.onTap});

  final String summary;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return Material(
      color: Colors.white.withValues(alpha: 0.08),
      borderRadius: BorderRadius.circular(14),
      child: InkWell(
        key: const Key('track-edit-lyric-entry'),
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: Container(
          decoration: BoxDecoration(
            border: Border.all(color: Colors.white.withValues(alpha: 0.14)),
            borderRadius: BorderRadius.circular(14),
          ),
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l10n.lyricsSection,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      summary,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(color: Colors.white.withValues(alpha: 0.55), fontSize: 12.5),
                    ),
                  ],
                ),
              ),
              MinusicIcon(
                MinusicIcons.forward,
                size: 20,
                color: Colors.white.withValues(alpha: 0.45),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _LyricSheet extends StatefulWidget {
  const _LyricSheet({
    required this.title,
    required this.artist,
    required this.lyrics,
    required this.source,
    required this.fileName,
    required this.importing,
    required this.error,
    required this.saving,
    this.onDone,
    required this.onPick,
    required this.onClear,
    required this.onChanged,
  });

  final String title;
  final String artist;
  final TextEditingController lyrics;
  final String source;
  final String? fileName;
  final bool importing;
  final String? error;
  final bool saving;
  final VoidCallback? onDone;
  final VoidCallback onPick;
  final VoidCallback onClear;
  final VoidCallback onChanged;

  @override
  State<_LyricSheet> createState() => _LyricSheetState();
}

class _LyricSheetState extends State<_LyricSheet> {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final media = MediaQuery.of(context);

    return Padding(
      padding: EdgeInsets.only(bottom: media.viewInsets.bottom),
      child: SafeArea(
        top: false,
        child: ConstrainedBox(
          constraints: BoxConstraints(maxHeight: media.size.height * 0.85),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        l10n.lyricsSection,
                        style: Theme.of(context).textTheme.titleLarge
                            ?.copyWith(fontWeight: FontWeight.w800),
                      ),
                    ),
                    TextButton(
                      key: const Key('track-edit-lyric-done'),
                      onPressed: widget.saving || widget.importing
                          ? null
                          : widget.onDone ?? () => Navigator.of(context).maybePop(),
                      child: Text(l10n.confirm),
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 18),
                child: Text(
                  '${widget.title.isEmpty ? l10n.trackTitleLabel : widget.title}'
                  '${widget.artist.isEmpty ? '' : ' · ${widget.artist}'}',
                  style: const TextStyle(fontSize: 12.5),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              const SizedBox(height: 14),
              Flexible(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 18),
                  child: TextField(
                    key: const Key('track-edit-lyrics-field'),
                    controller: widget.lyrics,
                    readOnly: widget.saving,
                    expands: true,
                    maxLines: null,
                    minLines: null,
                    textAlignVertical: TextAlignVertical.top,
                    style: const TextStyle(fontSize: 14.5, height: 1.85),
                    decoration: appInputDecoration(context: context),
                    onChanged: (_) => widget.onChanged(),
                  ),
                ),
              ),
              if (widget.error != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(18, 8, 18, 0),
                  child: Text(
                    widget.error!,
                    style: TextStyle(color: Theme.of(context).colorScheme.error, fontSize: 12),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
                child: Row(
                  children: [
                    TextButton(
                      key: const Key('track-edit-pick-lyrics'),
                      onPressed: widget.importing || widget.saving ? null : widget.onPick,
                      child: Text(widget.importing ? l10n.processing : l10n.pickLyricsFile),
                    ),
                    TextButton(
                      onPressed: widget.lyrics.text.isEmpty || widget.saving
                          ? null
                          : widget.onClear,
                      child: Text(l10n.clearLyrics),
                    ),
                    const Spacer(),
                    // Listen to the shared controller: importing a file updates
                    // the text from the parent page, which does not rebuild
                    // this sheet route on its own.
                    AnimatedBuilder(
                      animation: widget.lyrics,
                      builder: (context, _) {
                        final currentLines = widget.lyrics.text.trim().isEmpty
                            ? 0
                            : widget.lyrics.text.trim().split('\n').length;
                        final currentChars = widget.lyrics.text.runes.length;
                        return Text(
                          l10n.lyricsTextStats(currentLines, currentChars),
                          style: const TextStyle(fontSize: 12.5),
                        );
                      },
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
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
      child: Text(
        l10n.trackInfoUnavailable,
        textAlign: TextAlign.center,
        style: const TextStyle(color: Colors.white),
      ),
    ),
  );
}

Future<bool?> showAddLyrics(BuildContext context, String id, TrackDetail detail) =>
    showAppBottomSheet<bool>(context: context, builder: (_) => _AddLyrics(id, detail));

class _AddLyrics extends ConsumerStatefulWidget {
  const _AddLyrics(this.id, this.detail);
  final String id;
  final TrackDetail detail;
  @override
  ConsumerState<_AddLyrics> createState() => _AddLyricsState();
}

class _AddLyricsState extends ConsumerState<_AddLyrics> {
  final _text = TextEditingController();
  String? _file, _error;
  bool _saving = false, _importing = false;
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _run({required bool save}) async {
    if (_saving || _importing) return;
    final strings = AppLocalizations.of(context)!;
    setState(() {
      _saving = save;
      _importing = !save;
      _error = null;
    });
    try {
      if (save) {
        await ref.read(lyricsWriterProvider)(widget.id, _text.text, _file);
        if (mounted) Navigator.pop(context, true);
      } else {
        final result = await ref.read(lyricsFilePickerProvider).pickLyricsFile();
        if (mounted && result != null) {
          _file = result.fileName;
          _text.text = result.text;
        }
      }
    } catch (_) {
      _error = save ? strings.trackEditSaveFailed : strings.lyricsImportFailed;
    } finally {
      if (mounted) {
        setState(() {
          _saving = false;
          _importing = false;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => _LyricSheet(
    title: widget.detail.title,
    artist: widget.detail.artistName,
    lyrics: _text,
    source: _file == null ? 'paste' : 'file',
    fileName: _file,
    importing: _importing,
    error: _error,
    saving: _saving,
    onPick: () => _run(save: false),
    onDone: () => _run(save: true),
    onClear: () => setState(() {
      _text.clear();
      _file = null;
    }),
    onChanged: () => setState(() {
      _file = null;
    }),
  );
}
