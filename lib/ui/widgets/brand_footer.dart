import 'package:flutter/material.dart';

import '../../constants/branding.dart';

/// Shared studio footer used by the home menu and Settings.
class BrandFooter extends StatelessWidget {
  const BrandFooter({super.key});

  @override
  Widget build(BuildContext context) {
    const ink = Color(0xFFF6EDC9);
    const muted = Color(0xFFF6EDC9);
    return Column(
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
    );
  }
}
