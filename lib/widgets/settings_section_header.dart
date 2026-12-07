import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// The small gold label above a settings group.
///
/// The mockup uses a quiet eyebrow here rather than an icon tile, so the icon
/// the callers still pass is kept only for signature compatibility.
class SettingsSectionHeader extends StatelessWidget {
  final IconData icon;
  final String title;
  final Color? iconColor;

  const SettingsSectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.iconColor,
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: 20, bottom: 8, left: 6, right: 6),
      child: Align(
        alignment: AlignmentDirectional.centerStart,
        child: Text(
          title,
          style: Aya.eyebrow.copyWith(color: iconColor ?? Aya.goldMid),
        ),
      ),
    );
  }
}
