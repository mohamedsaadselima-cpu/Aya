import 'package:flutter/material.dart';

import 'aya_design.dart';

/// Kept for the three screens that still import it. The values now come from
/// the design tokens, so those screens inherit the palette instead of carrying
/// their own copy of it.
class AppColors {
  AppColors._();

  static const Color gold = Aya.gold;
  static const Color green = Aya.goldMid;
  static const Color teal = Aya.goldDim;
}
