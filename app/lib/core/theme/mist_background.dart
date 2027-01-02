// ignore: deprecated_member_use
import 'package:flutter/material.dart';
import 'package:minusic/core/theme/app_theme.dart';

/// Anchored to the route bounds, independent of scroll extent.
class MistBackground extends StatelessWidget {
  const MistBackground({super.key});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final mist = theme.extension<AppMaterialStyle>()?.mist;
    if (mist == null) {
      return DecoratedBox(decoration: BoxDecoration(color: theme.scaffoldBackgroundColor));
    }
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        if (size.isEmpty) return const SizedBox.shrink();
        Widget glow(Alignment center, double radius, Color color) => DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              center: center,
              radius: radius * size.longestSide / size.shortestSide,
              colors: [color, color.withValues(alpha: 0)],
            ),
          ),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: mist.top,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [mist.top, mist.bottom],
                ),
              ),
            ),
            glow(const Alignment(.84, -1), .62, mist.primary),
            glow(Alignment.bottomLeft, .55, mist.haze),
          ],
        );
      },
    );
  }
}

/// Mask only the strip beneath the tabs. The background retains the route's
/// full dimensions so its radial gradients meet the page without a seam.
class TabBarVeil extends StatelessWidget {
  const TabBarVeil({super.key});

  @override
  Widget build(BuildContext context) {
    const fadeHeight = 100.0;
    const bottomGap = 12.0;
    final inset = MediaQuery.viewPaddingOf(context).bottom;
    return IgnorePointer(
      child: LayoutBuilder(
        builder: (context, constraints) {
          final height = constraints.maxHeight;
          return Align(
            alignment: Alignment.bottomCenter,
            child: SizedBox(
              height: fadeHeight + bottomGap + inset,
              width: double.infinity,
              child: ClipRect(
                child: ShaderMask(
                  blendMode: BlendMode.dstIn,
                  shaderCallback: (rect) =>
                      const LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: [
                          Colors.transparent,
                          Color(0x0A000000),
                          Color(0x4C000000),
                          Color(0x52000000),
                        ],
                        stops: [0, .25, .75, 1],
                      ).createShader(
                        Rect.fromLTWH(
                          0,
                          rect.height - inset - bottomGap - fadeHeight,
                          rect.width,
                          fadeHeight,
                        ),
                      ),
                  child: OverflowBox(
                    alignment: Alignment.bottomCenter,
                    minHeight: height,
                    maxHeight: height,
                    child: const MistBackground(),
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
