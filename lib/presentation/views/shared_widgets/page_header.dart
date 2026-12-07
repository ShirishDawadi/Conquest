import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

class AppPageHeader extends StatelessWidget {
  final String title;
  final double? font;
  const AppPageHeader({super.key, required this.title, this.font});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        IconButton(
          icon: SvgPicture.asset(
            'assets/icons/nav_left.svg',
            width: 30,
            height: 30,
            colorFilter: ColorFilter.mode(
              Theme.of(context).colorScheme.onSurface,
              BlendMode.srcIn,
            ),
          ),
          onPressed: () => Navigator.pop(context),
        ),
        Expanded(
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Vertigo', fontSize: font ?? 24),
          ),
        ),
        const SizedBox(width: 32),
      ],
    );
  }
}