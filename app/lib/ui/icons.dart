// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:minusic/ui/tokens.dart';

/// Immutable vector icon descriptor rendered by [MinusicIcon] via a
/// [CustomPainter]. No Material or Cupertino icon-font glyphs are used.
@immutable
class MinusicIconData {
  const MinusicIconData(
    this.name,
    this.path, {
    this.filled = false,
    this.strokeWidth = UiTokens.iconStrokeWidth,
  });

  /// Semantic name aligned with `prototype.html` `PATHS` / Lucide naming.
  final String name;

  /// SVG `d` attribute on a `0 0 24 24` viewBox.
  final String path;

  /// When true the path is painted with [PaintingStyle.fill] instead of stroke.
  final bool filled;

  /// Stroke width in viewBox units (1.5dp at 24dp per DESIGN.md §3).
  final double strokeWidth;

  MinusicIconData copyWith({bool? filled}) =>
      MinusicIconData(name, path, filled: filled ?? this.filled, strokeWidth: strokeWidth);

  @override
  bool operator ==(Object other) =>
      other is MinusicIconData &&
      other.name == name &&
      other.path == path &&
      other.filled == filled &&
      other.strokeWidth == strokeWidth;

  @override
  int get hashCode => Object.hash(name, path, filled, strokeWidth);

  @override
  String toString() => 'MinusicIconData($name)';
}

/// Project vector icon set. Paths are ported from `docs/design/prototype.html`
/// `icon(name)` / `PATHS` (Lucide-style 24×24, 1.5dp round stroke), with
/// additional semantic glyphs (appearance, share, volume, lyrics, waveform)
/// drawn in the same grammar.
abstract final class MinusicIcons {
  static const play = MinusicIconData('play', 'm8 5 11 7-11 7V5Z');
  static const playFilled = MinusicIconData('play', 'm8 5 11 7-11 7V5Z', filled: true);
  static const pause = MinusicIconData('pause', 'M9 5v14M15 5v14');
  static const pauseFilled = MinusicIconData(
    'pauseFilled',
    'M8 5h3v14H8zM13 5h3v14h-3z',
    filled: true,
  );
  static const skipBack = MinusicIconData('skipBack', 'M19 20 9 12l10-8v16ZM5 19V5');
  static const skipForward = MinusicIconData('skipForward', 'm5 4 10 8-10 8V4ZM19 5v14');
  static const list = MinusicIconData('list', 'M8 6h13M8 12h13M8 18h13M3 6h.01M3 12h.01M3 18h.01');
  static const listPlus = MinusicIconData(
    'listPlus',
    'M8 6h13M8 12h8M8 18h8M3 6h.01M3 12h.01M3 18h.01M18 15v6m-3-3h6',
  );
  static const listCheck = MinusicIconData(
    'listCheck',
    'M10 6h11M10 12h11M10 18h11M3 6l1.2 1.2L6.5 5M3 12l1.2 1.2L6.5 11M3 18l1.2 1.2L6.5 17',
  );
  static const queuePlay = MinusicIconData(
    'queuePlay',
    'M4 6h13M4 12h13M4 18h8M17 14.5l6 3.5-6 3.5Z',
  );
  static const repeat = MinusicIconData(
    'repeat',
    'm17 2 4 4-4 4M3 11V9a3 3 0 0 1 3-3h15M7 22l-4-4 4-4m14-1v2a3 3 0 0 1-3 3H3',
  );
  static const repeatOne = MinusicIconData(
    'repeat1',
    'm17 2 4 4-4 4M3 11V9a3 3 0 0 1 3-3h15M7 22l-4-4 4-4m14-1v2a3 3 0 0 1-3 3H3M11 8v6l3 2',
  );
  static const shuffle = MinusicIconData(
    'shuffle',
    'm18 4 3 3-3 3m0 4 3 3-3 3M3 7h3c5 0 7 10 12 10h3M3 17h3c2 0 3-2 4-4m4-3c1-2 2-3 4-3h3',
  );
  static const heart = MinusicIconData(
    'heart',
    'M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1.1-1.1a5.5 5.5 0 0 0-7.8 7.8l1.1 1.1L12 21l7.8-7.5 1.1-1.1a5.5 5.5 0 0 0-.1-7.8Z',
  );
  static const heartFilled = MinusicIconData(
    'heart',
    'M20.8 4.6a5.5 5.5 0 0 0-7.8 0L12 5.7l-1.1-1.1a5.5 5.5 0 0 0-7.8 7.8l1.1 1.1L12 21l7.8-7.5 1.1-1.1a5.5 5.5 0 0 0-.1-7.8Z',
    filled: true,
  );
  static const search = MinusicIconData(
    'search',
    'm21 21-4.35-4.35M19 11a8 8 0 1 1-16 0 8 8 0 0 1 16 0Z',
  );
  static const settings = MinusicIconData(
    'settings',
    'M12 15.5a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7Zm7.4-2.1a7.8 7.8 0 0 0 0-2.8l2-1.5-2-3.4-2.4 1a8 8 0 0 0-2.4-1.4L14.2 2h-4l-.4 2.6a8 8 0 0 0-2.4 1.4l-2.4-1-2 3.4 2 1.5a7.8 7.8 0 0 0 0 2.8l-2 1.5 2 3.4 2.4-1a8 8 0 0 0 2.4 1.4l.4 2.6h4l.4-2.6a8 8 0 0 0 2.4-1.4l2.4 1 2-3.4-2-1.5Z',
  );
  static const appearance = MinusicIconData(
    'appearance',
    'M12 22a10 10 0 1 1 10-10 2.2 2.2 0 0 1-2.2 2.2H17a2 2 0 0 0-1.6 3.2c.4.6.6 1.2.6 1.9 0 1.5-1.2 2.7-2.7 2.7H12ZM7.5 10.5h.01M10.5 7h.01M15 7.5h.01M17.5 12h.01',
  );
  static const disc = MinusicIconData(
    'disc',
    'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20Zm0-7a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z',
  );
  static const music = MinusicIconData(
    'music',
    'M9 18V5l12-2v13M9 9l12-2M6 21a3 3 0 1 0 0-6 3 3 0 0 0 0 6Zm12-2a3 3 0 1 0 0-6 3 3 0 0 0 0 6Z',
  );
  static const back = MinusicIconData('back', 'm15 18-6-6 6-6');
  static const forward = MinusicIconData('forward', 'm9 18 6-6-6-6');
  static const share = MinusicIconData(
    'share',
    'M4 12v8a2 2 0 0 0 2 2h12a2 2 0 0 0 2-2v-8M16 6l-4-4-4 4M12 2v13',
  );
  static const edit = MinusicIconData(
    'edit',
    'M12 20h9M16.5 3.5a2.12 2.12 0 0 1 3 3L7 19l-4 1 1-4Z',
  );
  static const trash = MinusicIconData(
    'trash',
    'M4 7h16M10 11v6M14 11v6M6 7l1 13h10l1-13M9 7V4h6v3',
  );
  static const plus = MinusicIconData('plus', 'M12 5v14M5 12h14');
  static const check = MinusicIconData('check', 'm5 12 4 4L19 6');
  static const close = MinusicIconData('close', 'M18 6 6 18M6 6l12 12');
  static const more = MinusicIconData(
    'more',
    'M5 12a1 1 0 1 0 2 0 1 1 0 1 0-2 0M11 12a1 1 0 1 0 2 0 1 1 0 1 0-2 0M17 12a1 1 0 1 0 2 0 1 1 0 1 0-2 0',
  );
  static const volume = MinusicIconData(
    'volume',
    'M11 5 6 9H3v6h3l5 4V5ZM15.5 8.5a5 5 0 0 1 0 7M19 5a10 10 0 0 1 0 14',
  );
  static const volumeOff = MinusicIconData(
    'volumeOff',
    'M11 5 6 9H3v6h3l5 4V5ZM16 9l5 6M21 9l-5 6',
  );
  static const lyrics = MinusicIconData('lyrics', 'M3 6h18M3 11h12M3 16h16M3 21h8');
  static const wave = MinusicIconData(
    'wave',
    'M2 12c2.5 0 2.5-6 5-6s2.5 12 5 12 2.5-12 5-12 2.5 6 5 6',
  );
  static const waveform = MinusicIconData('waveform', 'M3 10v4M7 6v12M11 3v18M15 7v10M19 10v4');

  // Additional paths from prototype.html for incremental migration.
  static const home = MinusicIconData(
    'home',
    'm3 9 9-7 9 7v11a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2zM9 22V12h6v10',
  );
  static const user = MinusicIconData(
    'user',
    'M20 21a8 8 0 0 0-16 0M12 13a5 5 0 1 0 0-10 5 5 0 0 0 0 10Z',
  );
  static const users = MinusicIconData(
    'users',
    'M15 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M13 7a4 4 0 1 1-8 0 4 4 0 0 1 8 0ZM22 21v-2a4 4 0 0 0-3-3.87M16 3.13a4 4 0 0 1 0 7.75',
  );
  static const clock = MinusicIconData(
    'clock',
    'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20Zm0-14v5l3 2',
  );
  static const info = MinusicIconData(
    'info',
    'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20Zm0-10v6m0-10h.01',
  );
  static const alert = MinusicIconData(
    'alert',
    'M12 9v4m0 4h.01M10.3 3.7 2.2 18a2 2 0 0 0 1.7 3h16.2a2 2 0 0 0 1.7-3L13.7 3.7a2 2 0 0 0-3.4 0Z',
  );
  static const wifiOff = MinusicIconData(
    'wifi',
    'M5 12.6a11 11 0 0 1 14 0M8.5 16a6 6 0 0 1 7 0M12 20h.01M2 9a16 16 0 0 1 20 0',
  );
  static const refresh = MinusicIconData(
    'refresh',
    'M20 7v5h-5M4 17v-5h5M6.1 8a7 7 0 0 1 11.5-1L20 12M4 12l2.4 5a7 7 0 0 0 11.5-1',
  );
  static const download = MinusicIconData('download', 'M12 3v12m-5-5 5 5 5-5M5 21h14');
  static const upload = MinusicIconData('upload', 'M12 16V4m-5 5 5-5 5 5M5 21h14');
  static const camera = MinusicIconData(
    'camera',
    'M23 19a2 2 0 0 1-2 2H3a2 2 0 0 1-2-2V8a2 2 0 0 1 2-2h4l2-3h6l2 3h4a2 2 0 0 1 2 2ZM12 16a3.5 3.5 0 1 0 0-7 3.5 3.5 0 0 0 0 7Z',
  );
  static const folder = MinusicIconData(
    'folder',
    'M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7Z',
  );
  static const tag = MinusicIconData(
    'tag',
    'M12.6 2.6A2 2 0 0 0 11.2 2H4a2 2 0 0 0-2 2v7.2a2 2 0 0 0 .6 1.4l8.7 8.7a2.4 2.4 0 0 0 3.4 0l6.6-6.6a2.4 2.4 0 0 0 0-3.4ZM7 7h.01',
  );
  static const sliders = MinusicIconData(
    'sliders',
    'M4 21v-7M4 10V3M12 21v-9M12 8V3M20 21v-5M20 12V3M1 14h6M9 8h6M17 16h6',
  );
  static const globe = MinusicIconData(
    'globe',
    'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20ZM2 12h20M12 2a15.3 15.3 0 0 1 4 10 15.3 15.3 0 0 1-4 10 15.3 15.3 0 0 1-4-10 15.3 15.3 0 0 1 4-10Z',
  );
  static const image = MinusicIconData(
    'image',
    'M4 5h16v14H4zM4 16l4-4 3 3 3-4 6 6M8.5 9.5a1.5 1.5 0 1 0 0-3 1.5 1.5 0 0 0 0 3Z',
  );
  static const file = MinusicIconData('file', 'M7 3h7l5 5v13H7zM14 3v5h5M10 13h6M10 17h4');

  // Lucide 24x24 vector paths (ISC license, see docs/release/LICENSES.md).
  static const chevronDown = MinusicIconData('chevronDown', 'm6 9 6 6 6-6');
  static const chevronUp = MinusicIconData('chevronUp', 'm18 15-6-6-6 6');
  static const arrowDown = MinusicIconData('arrowDown', 'M12 5v14m-7-7 7 7 7-7');
  static const arrowUp = MinusicIconData('arrowUp', 'm5 12 7-7 7 7M12 19V5');
  static const circleAlert = MinusicIconData(
    'circleAlert',
    'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20ZM12 8v4m0 4h.01',
  );
  static const circleCheck = MinusicIconData(
    'circleCheck',
    'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20Zm-5-10 3.5 3.5L17 9',
  );
  static const circlePlay = MinusicIconData(
    'circlePlay',
    'M12 22a10 10 0 1 0 0-20 10 10 0 0 0 0 20Zm-2-15 7 5-7 5V7Z',
  );
  static const listMusic = MinusicIconData(
    'listMusic',
    'M21 15V6M18.5 18a2.5 2.5 0 1 0 0-5 2.5 2.5 0 0 0 0 5ZM12 12H3M16 6H3M12 18H3',
  );
  static const listX = MinusicIconData(
    'listX',
    'M21 6H8M21 12H8M13 18H8M3 6h.01M3 12h.01M3 18h.01M18 16l4 4m0-4-4 4',
  );
  static const listOrdered = MinusicIconData(
    'listOrdered',
    'M10 6h11M10 12h11M10 18h11M4 6h1v4M4 10h2M6 18H4c0-1 2-2 2-3s-1-1.5-2-1',
  );
  static const folderOpen = MinusicIconData(
    'folderOpen',
    'm6 14 1.5-2.9A2 2 0 0 1 9.24 10H20a2 2 0 0 1 1.94 2.5l-1.54 6a2 2 0 0 1-1.95 1.5H4a2 2 0 0 1-2-2V5a2 2 0 0 1 2-2h3.9a2 2 0 0 1 1.69.9l.81 1.2a2 2 0 0 0 1.67.9H18a2 2 0 0 1 2 2v2',
  );
  static const folderPlus = MinusicIconData(
    'folderPlus',
    'M3 7a2 2 0 0 1 2-2h4l2 2h8a2 2 0 0 1 2 2v9a2 2 0 0 1-2 2H5a2 2 0 0 1-2-2V7ZM12 11v6M9 14h6',
  );
  static const arrowUpDown = MinusicIconData(
    'arrowUpDown',
    'm21 16-4 4-4-4M17 20V4M3 8l4-4 4 4M7 4v16',
  );
  static const history = MinusicIconData(
    'history',
    'M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8M3 3v5h5M12 7v5l4 2',
  );
  static const smartphone = MinusicIconData(
    'smartphone',
    'M7 2h10a2 2 0 0 1 2 2v16a2 2 0 0 1-2 2H7a2 2 0 0 1-2-2V4a2 2 0 0 1 2-2ZM12 18h.01',
  );
  static const musicOff = MinusicIconData(
    'musicOff',
    'M9 18V5l12-2v13M9 9l12-2M6 21a3 3 0 1 0 0-6 3 3 0 0 0 0 6Zm12-2a3 3 0 1 0 0-6 3 3 0 0 0 0 6ZM3 3l18 18',
  );
  static const userX = MinusicIconData(
    'userX',
    'M16 21v-2a4 4 0 0 0-4-4H6a4 4 0 0 0-4 4v2M8 11a4 4 0 1 0 0-8 4 4 0 0 0 0 8ZM17 8l5 5m0-5-5 5',
  );
  static const searchX = MinusicIconData(
    'searchX',
    'M13.5 8.5l-5 5M8.5 8.5l5 5M19 11a8 8 0 1 0-16 0 8 8 0 0 0 16 0Zm2 10-4.35-4.35',
  );
  static const hourglass = MinusicIconData(
    'hourglass',
    'M5 22h14M5 2h14M17 22v-4.172a2 2 0 0 0-.586-1.414L12 12l-4.414 4.414A2 2 0 0 0 7 17.828V22M7 2v4.172a2 2 0 0 0 .586 1.414L12 12l4.414-4.414A2 2 0 0 0 17 6.172V2',
  );
  static const linkIcon = MinusicIconData(
    'link',
    'M10 13a5 5 0 0 0 7.54.54l3-3a5 5 0 0 0-7.07-7.07l-1.72 1.71M14 11a5 5 0 0 0-7.54-.54l-3 3a5 5 0 0 0 7.07 7.07l1.71-1.71',
  );
  static const infinity = MinusicIconData(
    'infinity',
    'M6 16c5 0 7-8 12-8a4 4 0 0 1 0 8c-5 0-7-8-12-8a4 4 0 0 0 0 8',
  );
  static const power = MinusicIconData('power', 'M12 2v10M18.4 6.6a9 9 0 1 1-12.77.04');
  static const swap = MinusicIconData('swap', 'M8 3 4 7l4 4M4 7h16M16 21l4-4-4-4M20 17H4');
  static const activity = MinusicIconData('activity', 'M22 12h-4l-3 9L9 3l-3 9H2');
  static const eye = MinusicIconData(
    'eye',
    'M2.062 12.348a1 1 0 0 1 0-.696 10.75 10.75 0 0 1 19.876 0 1 1 0 0 1 0 .696 10.75 10.75 0 0 1-19.876 0M15 12a3 3 0 1 0-6 0 3 3 0 0 0 6 0',
  );
  static const eyeOff = MinusicIconData(
    'eyeOff',
    'M10.733 5.076a10.744 10.744 0 0 1 11.205 6.575 1 1 0 0 1 0 .696 10.747 10.747 0 0 1-1.444 2.49M14.084 14.158a3 3 0 0 1-4.242-4.242M17.479 17.499a10.75 10.75 0 0 1-15.417-5.151 1 1 0 0 1 0-.696 10.75 10.75 0 0 1 4.446-5.143M2 2l20 20',
  );
  static const minus = MinusicIconData('minus', 'M5 12h14');
  static const rotateCcw = MinusicIconData(
    'rotateCcw',
    'M3 12a9 9 0 1 0 9-9 9.75 9.75 0 0 0-6.74 2.74L3 8M3 3v5h5',
  );

  /// All named icons, useful for catalog/gallery views and tests.
  static const List<MinusicIconData> all = [
    play,
    playFilled,
    pause,
    pauseFilled,
    skipBack,
    skipForward,
    list,
    listPlus,
    listCheck,
    queuePlay,
    repeat,
    repeatOne,
    shuffle,
    heart,
    heartFilled,
    search,
    settings,
    appearance,
    disc,
    music,
    back,
    forward,
    share,
    edit,
    trash,
    plus,
    check,
    close,
    more,
    volume,
    volumeOff,
    lyrics,
    wave,
    waveform,
    home,
    user,
    users,
    clock,
    info,
    alert,
    wifiOff,
    refresh,
    download,
    upload,
    camera,
    folder,
    tag,
    sliders,
    globe,
    image,
    file,
    chevronDown,
    chevronUp,
    arrowDown,
    arrowUp,
    circleAlert,
    circleCheck,
    circlePlay,
    listMusic,
    listX,
    listOrdered,
    folderOpen,
    folderPlus,
    arrowUpDown,
    history,
    smartphone,
    musicOff,
    userX,
    searchX,
    hourglass,
    linkIcon,
    infinity,
    power,
    swap,
    activity,
    minus,
    eye,
    eyeOff,
    rotateCcw,
  ];

  /// Resolves a semantic name to its icon (falls back to [music]).
  static MinusicIconData byName(String name) {
    for (final icon in all) {
      if (icon.name == name && icon.filled == false) return icon;
    }
    return music;
  }
}

/// Parses an SVG path `d` string into a Flutter [Path]. Supports absolute and
/// relative `M/L/H/V/C/S/Q/T/A/Z` commands on the `0..24` viewBox.
class SvgPathParser {
  SvgPathParser._();

  static final Map<String, Path> _cache = <String, Path>{};

  static Path parse(String source) => _cache.putIfAbsent(source, () => _parseUncached(source));

  static Path _parseUncached(String source) {
    final path = Path();
    final scanner = _Scanner(source);
    var command = '';
    var current = Offset.zero;
    var start = Offset.zero;
    Offset? previousControl;

    while (!scanner.done) {
      if (scanner.isCommand) {
        command = scanner.readCommand();
      } else if (command.isEmpty) {
        break;
      }
      final relative = command == command.toLowerCase();
      final upper = command.toUpperCase();

      Offset toAbsolute(double x, double y) => relative ? current + Offset(x, y) : Offset(x, y);

      switch (upper) {
        case 'M':
          final point = toAbsolute(scanner.number(), scanner.number());
          path.moveTo(point.dx, point.dy);
          current = point;
          start = point;
          // Subsequent coordinate pairs after M are implicit L segments.
          command = relative ? 'l' : 'L';
          previousControl = null;
        case 'L':
          final point = toAbsolute(scanner.number(), scanner.number());
          path.lineTo(point.dx, point.dy);
          current = point;
          previousControl = null;
        case 'H':
          final x = scanner.number();
          final point = Offset(relative ? current.dx + x : x, current.dy);
          path.lineTo(point.dx, point.dy);
          current = point;
          previousControl = null;
        case 'V':
          final y = scanner.number();
          final point = Offset(current.dx, relative ? current.dy + y : y);
          path.lineTo(point.dx, point.dy);
          current = point;
          previousControl = null;
        case 'C':
          final c1 = toAbsolute(scanner.number(), scanner.number());
          final c2 = toAbsolute(scanner.number(), scanner.number());
          final end = toAbsolute(scanner.number(), scanner.number());
          path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
          previousControl = c2;
          current = end;
        case 'S':
          final prevControl = previousControl;
          final c1 = prevControl == null ? current : current + (current - prevControl);
          final c2 = toAbsolute(scanner.number(), scanner.number());
          final end = toAbsolute(scanner.number(), scanner.number());
          path.cubicTo(c1.dx, c1.dy, c2.dx, c2.dy, end.dx, end.dy);
          previousControl = c2;
          current = end;
        case 'Q':
          final control = toAbsolute(scanner.number(), scanner.number());
          final end = toAbsolute(scanner.number(), scanner.number());
          path.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
          previousControl = control;
          current = end;
        case 'T':
          final prevControlT = previousControl;
          final control = prevControlT == null ? current : current + (current - prevControlT);
          final end = toAbsolute(scanner.number(), scanner.number());
          path.quadraticBezierTo(control.dx, control.dy, end.dx, end.dy);
          previousControl = control;
          current = end;
        case 'A':
          final rx = scanner.number().abs();
          final ry = scanner.number().abs();
          final rotation = scanner.number();
          final largeArc = scanner.flag() == 1;
          final sweep = scanner.flag() == 1;
          final end = toAbsolute(scanner.number(), scanner.number());
          if (rx == 0 || ry == 0 || end == current) {
            path.lineTo(end.dx, end.dy);
          } else {
            path.arcToPoint(
              end,
              radius: Radius.elliptical(rx, ry),
              rotation: rotation,
              largeArc: largeArc,
              clockwise: sweep,
            );
          }
          previousControl = null;
          current = end;
        case 'Z':
          path.close();
          current = start;
          previousControl = null;
          command = '';
        default:
          return path;
      }
    }
    return path;
  }
}

class _Scanner {
  _Scanner(this.source);

  final String source;
  int _index = 0;

  bool get done => _index >= source.length;

  void _skipSeparators() {
    while (!done) {
      final char = source.codeUnitAt(_index);
      if (char == 32 || char == 44 || char == 10 || char == 13 || char == 9) {
        _index++;
      } else {
        break;
      }
    }
  }

  bool get isCommand {
    _skipSeparators();
    if (done) return false;
    final code = source.codeUnitAt(_index);
    return (code >= 65 && code <= 90) || (code >= 97 && code <= 122);
  }

  String readCommand() {
    _skipSeparators();
    final char = source[_index];
    _index++;
    return char;
  }

  double number() {
    _skipSeparators();
    final start = _index;
    if (!done && (source[_index] == '+' || source[_index] == '-')) _index++;
    while (!done) {
      final code = source.codeUnitAt(_index);
      final digit = code >= 48 && code <= 57;
      final dot = code == 46;
      final exponent = code == 101 || code == 69;
      if (digit || dot) {
        _index++;
      } else if (exponent) {
        _index++;
        if (!done && (source[_index] == '+' || source[_index] == '-')) _index++;
      } else {
        break;
      }
    }
    if (_index == start || (start != _index && source[start] == '.' && _index == start + 1)) {
      return 0;
    }
    return double.tryParse(source.substring(start, _index)) ?? 0;
  }

  int flag() {
    _skipSeparators();
    if (!done && (source[_index] == '0' || source[_index] == '1')) {
      final value = source[_index] == '1' ? 1 : 0;
      _index++;
      return value;
    }
    return number().round();
  }
}

class _MinusicIconPainter extends CustomPainter {
  _MinusicIconPainter(this.icon, this.color);

  final MinusicIconData icon;
  final Color color;

  @override
  void paint(Canvas canvas, Size size) {
    final scale = size.width / UiTokens.iconViewBox;
    final path = SvgPathParser.parse(icon.path);
    final paint = Paint()
      ..color = color
      ..style = icon.filled ? PaintingStyle.fill : PaintingStyle.stroke
      ..strokeWidth = icon.strokeWidth
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round
      ..isAntiAlias = true;
    canvas.save();
    canvas.scale(scale, scale);
    canvas.drawPath(path, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_MinusicIconPainter old) => old.icon != icon || old.color != color;

  @override
  bool hitTest(Offset position) => true;
}

/// Themed custom vector icon. Decorative by default (hidden from TalkBack);
/// pass [semanticLabel] when the icon conveys standalone meaning.
class MinusicIcon extends StatelessWidget {
  const MinusicIcon(
    this.icon, {
    super.key,
    this.size = UiTokens.iconSizeMd,
    this.color,
    this.semanticLabel,
  });

  final MinusicIconData icon;
  final double size;
  final Color? color;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final painter = _MinusicIconPainter(icon, color ?? UiColors.of(context).text);
    final glyph = CustomPaint(size: Size.square(size), foregroundPainter: painter);
    if (semanticLabel != null) {
      return Semantics(label: semanticLabel, child: glyph);
    }
    return ExcludeSemantics(child: glyph);
  }
}
