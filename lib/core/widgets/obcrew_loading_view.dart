import 'package:flutter/material.dart';
import 'package:lottie/lottie.dart';

/// Shared OBCrew loading view matching OBpark's two-dot Lottie animation.
class ObCrewLoadingView extends StatelessWidget {
  final Color backgroundColor;
  final double size;

  const ObCrewLoadingView({
    super.key,
    this.backgroundColor = Colors.white,
    this.size = 150,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      color: backgroundColor,
      child: Center(
        child: Lottie.asset(
          'assets/images/loading.json',
          width: size,
          height: size,
        ),
      ),
    );
  }
}
