import 'package:flutter/material.dart';

import '../../constants/branding.dart';
import '../../services/app_state.dart';

/// Shared studio footer used by the home menu and Settings.
class BrandFooter extends StatelessWidget {
  const BrandFooter({super.key});

  @override
  Widget build(BuildContext context) {
    final dark = AppScope.of(context).theme.isDark;
    final ink = dark ? Colors.white.withValues(alpha: 0.90) : const Color(0xFF241C33);
    final muted = dark ? Colors.white.withValues(alpha: 0.88) : const Color(0xFF302840);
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
