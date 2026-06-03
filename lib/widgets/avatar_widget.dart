import 'package:flutter/material.dart';

class AvatarData {
  final List<Color> gradientColors;
  final IconData icon;

  const AvatarData(this.gradientColors, this.icon);
}

class AvatarWidget extends StatelessWidget {
  final int index;
  final double size;
  final bool showBorder;

  static const List<AvatarData> avatars = [
    AvatarData([Color(0xFFFF5F6D), Color(0xFFFFC371)], Icons.school_rounded),         // Graduate/Academic
    AvatarData([Color(0xFF2193b0), Color(0xFF6dd5ed)], Icons.code_rounded),           // Coding
    AvatarData([Color(0xFFee0979), Color(0xFFff6a00)], Icons.sports_esports_rounded),  // Gaming
    AvatarData([Color(0xFF11998e), Color(0xFF38ef7d)], Icons.sports_cricket_rounded),  // Cricket/Sports
    AvatarData([Color(0xFF8E2DE2), Color(0xFF4A00E0)], Icons.directions_bus_rounded),  // Bus/Commuter
    AvatarData([Color(0xFFf12711), Color(0xFFf5af19)], Icons.bolt_rounded),           // Spark/General
    AvatarData([Color(0xFF00c6ff), Color(0xFF0072ff)], Icons.psychology_rounded),     // Thought Space
    AvatarData([Color(0xFFFC466B), Color(0xFF3F5EFB)], Icons.auto_awesome_rounded),   // Star/Growth
  ];

  const AvatarWidget({
    Key? key,
    required this.index,
    this.size = 48.0,
    this.showBorder = false,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    // Graceful out of bound handling
    final data = avatars[index % avatars.length];

    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        gradient: LinearGradient(
          colors: data.gradientColors,
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        border: showBorder
            ? Border.all(
                color: Colors.white.withOpacity(0.8),
                width: 2.0,
              )
            : null,
        boxShadow: [
          BoxShadow(
            color: data.gradientColors[0].withOpacity(0.3),
            blurRadius: 8,
            offset: const Offset(0, 3),
          )
        ],
      ),
      child: Center(
        child: Icon(
          data.icon,
          size: size * 0.5,
          color: Colors.white,
        ),
      ),
    );
  }
}
