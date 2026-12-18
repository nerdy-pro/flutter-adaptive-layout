import 'dart:math' as math;

import 'package:flutter_adaptive_layout/flutter_adaptive_layout.dart';
import 'package:flutter_adaptive_layout_example/demo/landscape.dart';
import 'package:flutter_adaptive_layout_example/src/material.dart';

/// Shows the same three destinations in the layout selected by [AdaptiveLayout].
class TrailPreview extends StatelessWidget {
  /// Arranges the gallery for the selected [ScreenSize].
  const TrailPreview(this.category, {super.key});

  /// The category reported by the active [AdaptiveLayout] builder.
  final ScreenSize category;

  @override
  Widget build(BuildContext context) {
    final side = MediaQuery.of(context).size.shortestSide;
    final gap = (side / 36).clamp(8.0, 18.0);
    const lake = _Postcard(Landscape.lake, 'Lake Louise', 'Alberta, Canada');
    const valley = _Postcard(
      Landscape.valley,
      'Monument Valley',
      'Arizona, USA',
    );
    const mountain = _Postcard(Landscape.peak, 'Mount Fuji', 'Honshu, Japan');

    Widget group(Axis axis, List<Widget> cards) => Flex(
          direction: axis,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              if (i > 0) SizedBox.square(dimension: gap),
              Expanded(child: cards[i]),
            ],
          ],
        );

    Widget gallery() {
      switch (category) {
        case ScreenSize.small:
          return group(Axis.vertical, [lake, valley, mountain]);
        case ScreenSize.medium:
          return group(Axis.horizontal, [
            lake,
            group(Axis.vertical, [valley, mountain]),
          ]);
        case ScreenSize.large:
          return group(Axis.horizontal, [lake, valley, mountain]);
      }
    }

    final columns = category.index + 1;
    return ColoredBox(
      color: Colors.white,
      child: Padding(
        padding: EdgeInsets.all(gap * 1.6),
        child: Column(
          children: [
            Row(
              children: [
                const Icon(Icons.landscape_rounded,
                    color: Color(0xff107768), size: 32),
                const SizedBox(width: 8),
                const Expanded(
                  flex: 2,
                  child: FittedBox(
                    alignment: Alignment.centerLeft,
                    fit: BoxFit.scaleDown,
                    child: Text('Trail atlas',
                        style: TextStyle(
                          color: Color(0xff152f34),
                          fontWeight: FontWeight.w700,
                          fontSize: 24,
                          letterSpacing: -0.8,
                        )),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: FittedBox(
                    alignment: Alignment.centerRight,
                    fit: BoxFit.scaleDown,
                    child: Text(columns == 1 ? '1 column' : '$columns columns',
                        style: const TextStyle(
                          color: Color(0xff58666d),
                          fontSize: 14,
                          fontWeight: FontWeight.w500,
                        )),
                  ),
                ),
              ],
            ),
            SizedBox(height: gap * 1.3),
            Expanded(child: gallery()),
          ],
        ),
      ),
    );
  }
}

class _Postcard extends StatelessWidget {
  const _Postcard(this.landscape, this.title, this.location);

  final Landscape landscape;
  final String title;
  final String location;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(builder: (context, bounds) {
      final inset = math.min(22.0, bounds.biggest.shortestSide * 0.1);
      final wide = bounds.maxWidth > 2.5 * bounds.maxHeight;
      return ClipRRect(
        borderRadius: BorderRadius.circular(14),
        child: CustomPaint(
          painter: LandscapePainter(landscape),
          child: Container(
            alignment: Alignment.bottomLeft,
            padding: EdgeInsets.all(inset),
            decoration: BoxDecoration(
              gradient: LinearGradient(
                begin: wide ? Alignment.centerRight : Alignment.topCenter,
                end: wide ? Alignment.centerLeft : Alignment.bottomCenter,
                colors: const [Colors.transparent, Color(0xc0081720)],
                stops: const [0.36, 1],
              ),
            ),
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        letterSpacing: -0.6,
                      )),
                  const SizedBox(height: 4),
                  Text(location,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 15,
                        fontWeight: FontWeight.w500,
                      )),
                ],
              ),
            ),
          ),
        ),
      );
    });
  }
}
