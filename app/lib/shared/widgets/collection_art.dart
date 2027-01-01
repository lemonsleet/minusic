// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';
import 'package:minusic/ui/icons.dart';

/// Decorative local artwork, also available before storage permission.
class CollectionArt extends StatelessWidget {
  const CollectionArt({super.key, this.caption});
  final String? caption;
  @override
  Widget build(BuildContext context) {
    final colors = appColorsOf(context);
    return ExcludeSemantics(
      child: SizedBox(
        height: MediaQuery.sizeOf(context).height < 700 ? 132 : 220,
        child: FittedBox(
          fit: BoxFit.scaleDown,
          child: SizedBox(
            width: 310,
            height: 182,
            child: Stack(
              alignment: Alignment.center,
              children: [
                for (final side in [-1, 1, 0])
                  Transform.translate(
                    offset: Offset(70.0 * side, side == 0 ? -6 : 5),
                    child: Transform.rotate(
                      angle: side * .19,
                      child: Container(
                        width: 130,
                        height: 130,
                        decoration: BoxDecoration(
                          borderRadius: BorderRadius.circular(18),
                          gradient: LinearGradient(
                            begin: Alignment.topLeft,
                            end: Alignment.bottomRight,
                            colors: switch (side) {
                              -1 => [const Color(0xfff0c6a0), const Color(0xff723f36)],
                              1 => [const Color(0xff252039), const Color(0xffb95368)],
                              _ => [colors.accentAux, colors.accent],
                            },
                          ),
                          boxShadow: const [
                            BoxShadow(color: Colors.black26, blurRadius: 18, offset: Offset(0, 9)),
                          ],
                        ),
                        child: Center(
                          child: MinusicIcon(
                            switch (side) {
                              -1 => MinusicIcons.music,
                              1 => MinusicIcons.waveform,
                              _ => MinusicIcons.disc,
                            },
                            size: side == 0 ? 94 : 74,
                            color: Colors.white70,
                          ),
                        ),
                      ),
                    ),
                  ),
                if (caption != null)
                  Positioned(
                    bottom: 0,
                    child: SizedBox(
                      width: 120,
                      height: 24,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          caption!,
                          style: TextStyle(
                            fontSize: 15,
                            letterSpacing: 1,
                            fontWeight: FontWeight.w800,
                            color: colors.accentFg,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
