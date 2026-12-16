import 'package:conquest/core/theme/app_colors.dart';
import 'package:flutter/material.dart';

void showAppSnackBar(BuildContext context, String message, {Color? color}) {
  ScaffoldMessenger.of(context)
    ..hideCurrentSnackBar()
    ..showSnackBar(
      SnackBar(
        duration: const Duration(milliseconds: 1500),
        backgroundColor: color ?? AppColors.master_mid,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Center(
          child: Text(
            message,
            style: const TextStyle(
              fontFamily: 'Gpkn',
              color: Colors.white,
              fontSize: 10,
            ),
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
}