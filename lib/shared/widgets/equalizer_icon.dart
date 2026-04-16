import 'package:flutter/material.dart';

import '../../core/theme/app_theme.dart';

/// 재생 중 이퀄라이저 아이콘 (3개 바 애니메이션)
class EqualizerIcon extends StatefulWidget {
  final double size;
  final Color? color;

  const EqualizerIcon({
    super.key,
    this.size = 18,
    this.color,
  });

  @override
  State<EqualizerIcon> createState() => _EqualizerIconState();
}

class _EqualizerIconState extends State<EqualizerIcon>
    with TickerProviderStateMixin {
  late final List<AnimationController> _controllers;
  late final List<Animation<double>> _animations;

  static const _barCount = 3;
  static const _durations = [600, 450, 520];
  static const _minHeight = 0.2;

  @override
  void initState() {
    super.initState();
    _controllers = List.generate(_barCount, (i) {
      return AnimationController(
        vsync: this,
        duration: Duration(milliseconds: _durations[i]),
      )..repeat(reverse: true);
    });
    _animations = _controllers.map((c) {
      return Tween<double>(begin: _minHeight, end: 1.0).animate(
        CurvedAnimation(parent: c, curve: Curves.easeInOut),
      );
    }).toList();
  }

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final color = widget.color ?? AppColors.primary;
    final barWidth = widget.size / 5;
    final gap = widget.size / 10;

    return SizedBox(
      width: widget.size,
      height: widget.size,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: List.generate(_barCount, (i) {
          return AnimatedBuilder(
            animation: _animations[i],
            builder: (_, _) {
              return Container(
                width: barWidth,
                height: widget.size * _animations[i].value,
                margin: EdgeInsets.only(right: i < _barCount - 1 ? gap : 0),
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(1),
                ),
              );
            },
          );
        }),
      ),
    );
  }
}
