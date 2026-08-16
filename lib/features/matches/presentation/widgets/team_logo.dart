import 'package:flutter/material.dart';

class TeamLogo extends StatelessWidget {
  const TeamLogo({
    required this.logoUrl,
    required this.teamName,
    this.size = 40,
    super.key,
  });

  final String logoUrl;
  final String teamName;
  final double size;

  @override
  Widget build(BuildContext context) {
    final fallback = CircleAvatar(
      radius: size / 2,
      child: Text(
        teamName.isEmpty ? '?' : teamName.characters.first.toUpperCase(),
        style: TextStyle(fontSize: size * .36, fontWeight: FontWeight.bold),
      ),
    );
    if (logoUrl.isEmpty) return fallback;
    return Image.network(
      logoUrl,
      width: size,
      height: size,
      fit: BoxFit.contain,
      errorBuilder: (context, error, stackTrace) => fallback,
    );
  }
}
