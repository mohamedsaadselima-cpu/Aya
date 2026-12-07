import 'package:flutter/material.dart';

import '../theme/aya_design.dart';

/// One destination in the bottom bar.
class AyaNavItem {
  final IconData icon;
  final IconData activeIcon;
  final String label;

  const AyaNavItem({
    required this.icon,
    required this.activeIcon,
    required this.label,
  });
}

/// The four-tab bar: a hairline, a small gold dash over the active tab, and
/// nothing else. No shadow, no blur, no indicator pill.
class AyaBottomNav extends StatelessWidget {
  final int currentIndex;
  final ValueChanged<int> onTap;
  final List<AyaNavItem> items;

  const AyaBottomNav({
    super.key,
    required this.currentIndex,
    required this.onTap,
    required this.items,
  });

  @override
  Widget build(BuildContext context) {
    final bottomInset = MediaQuery.of(context).padding.bottom;
    return Container(
      height: Aya.navHeight + bottomInset,
      padding: EdgeInsets.only(bottom: bottomInset),
      decoration: const BoxDecoration(
        color: Aya.ground,
        border: Border(top: BorderSide(color: Aya.hairline, width: 1)),
      ),
      child: Row(
        children: [
          for (var i = 0; i < items.length; i++)
            Expanded(child: _item(items[i], i == currentIndex, i)),
        ],
      ),
    );
  }

  Widget _item(AyaNavItem item, bool active, int index) {
    return InkWell(
      onTap: () => onTap(index),
      splashColor: Colors.transparent,
      highlightColor: Colors.transparent,
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 14,
            height: 3,
            decoration: BoxDecoration(
              color: active ? Aya.gold : Colors.transparent,
              borderRadius: BorderRadius.circular(2),
            ),
          ),
          const SizedBox(height: 9),
          Icon(
            active ? item.activeIcon : item.icon,
            size: 22,
            color: active ? Aya.gold : Aya.textTertiary,
          ),
          const SizedBox(height: 5),
          Text(
            item.label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: Aya.kufi(
              9.5,
              weight: active ? 600 : 500,
              color: active ? Aya.gold : Aya.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}
