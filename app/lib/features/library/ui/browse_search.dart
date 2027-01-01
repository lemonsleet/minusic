// ignore: deprecated_member_use — 待设计重做迁移 material_ui
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:minusic/l10n/app_localizations.dart';
import 'package:minusic/ui/icons.dart';
import 'package:minusic/ui/buttons.dart';
import 'package:minusic/ui/tokens.dart';

mixin BrowseSearch<T extends ConsumerStatefulWidget> on ConsumerState<T> {
  final _text = TextEditingController();
  bool searching = false;
  String get query => _text.text.trim();
  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void openSearch() => setState(() => searching = true);
  void closeSearch() => setState(() {
    searching = false;
    _text.clear();
  });
  Widget withSearch(BuildContext context, Widget child) {
    final strings = AppLocalizations.of(context)!;
    return PopScope(
      canPop: !searching,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && searching) closeSearch();
      },
      child: SafeArea(
        bottom: false,
        child: Column(
          children: [
            if (searching)
              Padding(
                padding: const EdgeInsets.fromLTRB(10, 8, 18, 12),
                child: Row(
                  children: [
                    UiIconButton(
                      icon: MinusicIcons.back,
                      plain: true,
                      semanticLabel: MaterialLocalizations.of(context).backButtonTooltip,
                      onPressed: closeSearch,
                    ),
                    Expanded(
                      child: TextField(
                        controller: _text,
                        autofocus: true,
                        onChanged: (_) => setState(() {}),
                        textInputAction: TextInputAction.search,
                        decoration: InputDecoration(
                          hintText: strings.searchHint,
                          filled: true,
                          fillColor: UiColors.of(context).surface,
                          border: OutlineInputBorder(
                            borderRadius: BorderRadius.circular(24),
                            borderSide: BorderSide.none,
                          ),
                          suffixIcon: UiIconButton(
                            icon: MinusicIcons.close,
                            plain: true,
                            semanticLabel: strings.clearSearch,
                            tooltip: strings.clearSearch,
                            onPressed: () {
                              if (_text.text.isEmpty) {
                                closeSearch();
                              } else {
                                setState(_text.clear);
                              }
                            },
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            Expanded(child: child),
          ],
        ),
      ),
    );
  }
}
