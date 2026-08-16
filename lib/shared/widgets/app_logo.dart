import 'package:flutter/material.dart';

import '../../core/theme/app_colors.dart';

class AppLogo extends StatelessWidget {
  const AppLogo({super.key, this.size = 72});

  final double size;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: AppColors.pitchGreen,
        borderRadius: BorderRadius.circular(size * .3),
      ),
      child: Icon(Icons.sports_soccer, color: Colors.black, size: size * .58),
    );
  }
}
