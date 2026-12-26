// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/library/data/classification_service.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

class GenresPage extends ConsumerWidget {
  const GenresPage({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = AppLocalizations.of(context)!;
    final genres = ref.watch(browseGenresProvider);
    final prefix = browseBranchPrefix(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          children: [
            ListTile(
              leading: BackButton(onPressed: () => Navigator.maybePop(context)),
              title: Text(l10n.genresTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            Expanded(
              child: genres.when(
                loading: () => ListView.builder(
                  itemCount: 6,
                  itemBuilder: (_, _) => const BrowseSkeletonTile(),
                ),
                error: (_, _) => BrowseMessage(
                  icon: Icons.error_outline,
                  message: l10n.libraryReadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(browseGenresProvider),
                ),
                data: (items) => ListView.builder(
                  itemCount: items.length,
                  itemBuilder: (context, index) {
                    final genre = items[index];
                    return ListTile(
                      leading: Icon(genre.trackCount == 0 ? Icons.label_outline : Icons.label),
                      title: Text(genre.name),
                      subtitle: Text(l10n.trackCount(genre.trackCount)),
                      trailing: const Icon(Icons.chevron_right),
                      onTap: () => context.push('$prefix/genres/${Uri.encodeComponent(genre.id)}'),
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
