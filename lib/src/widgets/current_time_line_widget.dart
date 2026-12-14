import 'package:flutter/material.dart';

/// Default current time line: a thin line with a dot at its start.
///
/// Must be placed inside a [Stack]. The line starts at [left] and is [width]
/// wide; the dot is centered on the line's start.
class CurrentTimeLineWidget extends StatelessWidget {
  const CurrentTimeLineWidget({
    super.key,
    required this.top,
    required this.width,
    this.left = 0,
    this.color,
    this.showDot = true,
  });

  final double top;
  final double left;
  final double width;
  final Color? color;
  final bool showDot;

  @override
  Widget build(BuildContext context) {
    final lineColor = color ?? Colors.red;
    return Positioned(
      top: top,
      left: left,
      width: width,
      child: IgnorePointer(
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            Divider(color: lineColor, thickness: 1, height: 0),
            if (showDot)
              Positioned(
                top: -5,
                left: -5,
                child: Container(
                  height: 10,
                  width: 10,
                  decoration: BoxDecoration(color: lineColor, shape: BoxShape.circle),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
