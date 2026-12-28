// ignore: deprecated_member_use — project material import convention
import 'package:flutter/material.dart';
import 'package:minusic/core/database/app_database.dart';

/// Shown instead of the library when the on-disk database was written by a
/// newer app version. The database is not opened, migrated or deleted;
/// reinstalling the newer build restores access with data intact.
class DatabaseDowngradeApp extends StatelessWidget {
  const DatabaseDowngradeApp({super.key, required this.error});

  final DatabaseDowngradeException error;

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'minusic',
      home: Scaffold(
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Icon(Icons.system_update_alt_rounded, size: 40),
                  const SizedBox(height: 16),
                  const Text(
                    '曲库数据版本较新',
                    style: TextStyle(fontSize: 22, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    '本机曲库由更新版本的 minusic 创建'
                    '（数据版本 ${error.databaseVersion}，当前应用支持 '
                    '${error.appVersion}），当前版本无法安全打开它。\n\n'
                    '请重新安装更新版本的应用即可继续使用，收藏、歌单与'
                    '编辑内容都还在。请勿卸载应用，卸载会删除本机曲库数据。',
                    style: const TextStyle(fontSize: 15, height: 1.6),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
