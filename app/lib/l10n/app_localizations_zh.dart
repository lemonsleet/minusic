// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Chinese (`zh`).
class AppLocalizationsZh extends AppLocalizations {
  AppLocalizationsZh([String locale = 'zh']) : super(locale);

  @override
  String get appName => 'minusic';

  @override
  String get appReady => '工程骨架已就绪';

  @override
  String get permissionTitle => '离线音乐，随时可听';

  @override
  String get permissionExplanation => '授权后会扫描此设备上的全部共享音频。也可以不授权，手动选择文件或目录；不会上传曲库。';

  @override
  String get allowAudio => '允许访问音频';

  @override
  String get openSystemSettings => '打开系统设置';

  @override
  String get later => '稍后';

  @override
  String get permissionDeferred => '已暂时跳过系统授权，仍可手动添加音频。';

  @override
  String get manualPickFiles => '手动选择文件';

  @override
  String get manualPickDirectory => '选择目录';

  @override
  String get allSongs => '全部歌曲';

  @override
  String scanProgress(int processed) {
    return '已处理 $processed 首';
  }

  @override
  String scanProgressWithTotal(int processed, int total) {
    return '已处理 $processed / $total 首';
  }

  @override
  String get cancelScan => '取消扫描';

  @override
  String partialFailureSummary(int count) {
    return '$count 个文件未导入';
  }

  @override
  String get viewDetails => '查看详情';

  @override
  String get failureDetailsTitle => '导入失败详情';

  @override
  String get close => '关闭';

  @override
  String get scanFailed => '扫描未完成，请重试或改用手动选择。';

  @override
  String get libraryReadFailed => '曲库暂时无法读取，请重新打开应用后再试。';

  @override
  String get emptyLibrary => '还没有发现歌曲';

  @override
  String get rescan => '重新扫描';

  @override
  String get retryFailures => '重试';
}
