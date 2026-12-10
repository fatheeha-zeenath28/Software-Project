import 'package:flutter/material.dart';
import '../theme/app_colors.dart';

class HeroBanner extends StatelessWidget {
  const HeroBanner({
    super.key,
    required this.title,
    required this.subtitle,
    this.imagePath,
    this.firstTitleColor = Colors.white,
    this.secondTitle,
  });

  final String title;
  final String subtitle;
  final String? imagePath;
  final String? secondTitle;
  final Color firstTitleColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      height: 190,
      decoration: BoxDecoration(
        color: AppColors.surfaceHigh,
        borderRadius: BorderRadius.circular(24),
        image: imagePath != null
            ? DecorationImage(
                image: AssetImage(imagePath!),
                fit: BoxFit.cover,
              )
            : null,
      ),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(24),
          gradient: LinearGradient(
            colors: [
              AppColors.bg.withValues(alpha: 0.95),
              AppColors.bg.withValues(alpha: 0.25),
            ],
            begin: Alignment.bottomLeft,
            end: Alignment.topRight,
          ),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            RichText(
              text: TextSpan(
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.w700,
                  fontFamily: 'Poppins',
                ),
                children: [
                  TextSpan(
                    text: title,
                    style: TextStyle(color: firstTitleColor),
                  ),
                  if (secondTitle != null)
                    TextSpan(
                      text: secondTitle!,
                      style: const TextStyle(
                        color: AppColors.amber,
                      ),
                    ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              subtitle,
              style: const TextStyle(
                color: AppColors.textMuted,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
