import 'package:flutter/material.dart';

class WorkIllustration extends StatelessWidget {
  const WorkIllustration(
    this.asset, {
    super.key,
    required this.width,
    required this.height,
  });

  final String asset;
  final double width, height;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: width,
    height: height,
    child: Image.asset(
      asset,
      fit: BoxFit.contain,
      cacheWidth: (width * MediaQuery.devicePixelRatioOf(context)).round(),
      excludeFromSemantics: true,
    ),
  );
}
