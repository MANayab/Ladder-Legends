import 'package:flutter/material.dart';

import '../../constants/branding.dart';

/// Shared studio footer used by the home menu and Settings.
class BrandFooter extends StatelessWidget {
  const BrandFooter({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFFF6EDC9);
    const muted = Color(0xFFF6EDC9);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [Color(0xFF80502D), Color(0xFF684126), Color(0xFF432819)],
        ),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFE0B777), width: 1.2),
      ),
      child: Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(kStudioWordmark, textAlign: TextAlign.center, style: TextStyle(
          color: ink, fontSize: 22, fontWeight: FontWeight.w600, letterSpacing: 3.0,
        )),
        const SizedBox(height: 3),
        Text(kBrandCreditLine, textAlign: TextAlign.center, style: TextStyle(
          color: ink, fontSize: 15, fontWeight: FontWeight.w600,
        )),
        const SizedBox(height: 5),
        Text(kAppVersionLine, textAlign: TextAlign.center, style: TextStyle(
          color: muted, fontSize: 13, fontWeight: FontWeight.w600,
        )),
        Text(kCopyrightLine, textAlign: TextAlign.center, style: TextStyle(
          color: muted, fontSize: 13, fontWeight: FontWeight.w600,
        )),
      ],
      ),
    );
  }
}
