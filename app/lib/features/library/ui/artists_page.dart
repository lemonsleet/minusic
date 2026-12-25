// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:minusic/features/library/ui/browse_providers.dart';
import 'package:minusic/features/library/ui/library_page.dart';
import 'package:minusic/l10n/app_localizations.dart';

class ArtistsPage extends ConsumerStatefulWidget {
  const ArtistsPage({super.key});
  @override
  ConsumerState<ArtistsPage> createState() => _ArtistsPageState();
}

class _ArtistsPageState extends ConsumerState<ArtistsPage> {
  var _search = '';
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final artists = ref.watch(artistsProvider(_search));
    final prefix = browseBranchPrefix(context);
    return SafeArea(
      bottom: false,
      child: Padding(
        padding: EdgeInsets.only(bottom: 122 + MediaQuery.viewPaddingOf(context).bottom),
        child: Column(
          children: [
            ListTile(
              leading: BackButton(onPressed: () => Navigator.maybePop(context)),
              title: Text(l10n.artistsTitle, style: const TextStyle(fontWeight: FontWeight.w800)),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
              child: TextField(
                onChanged: (value) => setState(() => _search = value.trim()),
                decoration: InputDecoration(
                  hintText: l10n.searchHint,
                  prefixIcon: const Icon(Icons.search),
                ),
              ),
            ),
            Expanded(
              child: artists.when(
                loading: () => ListView.builder(
                  itemCount: 6,
                  itemBuilder: (_, _) => const BrowseSkeletonTile(),
                ),
                error: (_, _) => BrowseMessage(
                  icon: Icons.error_outline,
                  message: l10n.libraryReadFailed,
                  actionLabel: l10n.retry,
                  onAction: () => ref.invalidate(artistsProvider(_search)),
                ),
                data: (items) => items.isEmpty
                    ? ListView(
                        children: [
                          BrowseMessage(
                            icon: Icons.person_off_outlined,
                            message: l10n.searchNoResults,
                          ),
                        ],
                      )
                    : ListView.builder(
                        itemCount: items.length,
                        itemBuilder: (context, index) {
                          final artist = items[index];
                          return ListTile(
                            leading: const CircleAvatar(child: Icon(Icons.person_outline)),
                            title: Text(artist.name.isEmpty ? l10n.unknownArtist : artist.name),
                            subtitle: Text(l10n.trackCount(artist.trackCount)),
                            trailing: const Icon(Icons.chevron_right),
                            onTap: () =>
                                context.push('$prefix/artists/${Uri.encodeComponent(artist.id)}'),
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
