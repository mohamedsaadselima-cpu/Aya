import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../repo.dart';
import '../theme.dart';
import '../util/ar.dart';

class RepoScope extends InheritedNotifier<BookingsRepo> {
  const RepoScope({super.key, required BookingsRepo repo, required super.child})
      : super(notifier: repo);

  static BookingsRepo of(BuildContext context) {
    final scope = context.dependOnInheritedWidgetOfExactType<RepoScope>();
    assert(scope != null, 'RepoScope missing');
    return scope!.notifier!;
  }
}

/// The shop's WhatsApp number, used by the "كلّم المحل" actions in this build.
const String kShopPhoneE164 = '+201134104656';
const String kShopPhoneLocal = '01134104656';

class BrandHeader extends StatelessWidget {
  const BrandHeader({super.key, this.trailing, this.logoKey, this.onLogoLongPress});
  final Widget? trailing;
  final Key? logoKey;
  final VoidCallback? onLogoLongPress;

  @override
  Widget build(BuildContext context) {
    final brand = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Text('النصر', style: tStyle(size: 22, weight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('لدهان وحماية السيارات', style: tStyle(size: 12, color: C.muted)),
          ],
        ),
        const SizedBox(width: 10),
        GestureDetector(
          key: logoKey,
          onLongPress: onLogoLongPress,
          child: Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(R.r17),
              border: Border.all(color: C.goldSoft, width: 1),
              color: C.cardSoft,
            ),
            child: const Icon(Icons.water_drop_outlined, size: 20, color: C.gold),
          ),
        ),
      ],
    );
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [brand, trailing ?? const SizedBox.shrink()],
    );
  }
}

/// Small "لوحة المحل" style chip button.
class ChipButton extends StatelessWidget {
  const ChipButton({super.key, required this.label, this.onTap, this.icon});
  final String label;
  final VoidCallback? onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(R.r12),
      child: InkWell(
        borderRadius: BorderRadius.circular(R.r12),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(R.r12),
            border: Border.all(color: C.goldSoft, width: 1),
            color: C.cardSoft,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              if (icon != null) ...[Icon(icon, size: 15, color: C.gold), const SizedBox(width: 6)],
              Text(label, style: tStyle(size: 12.5, weight: FontWeight.w700)),
            ],
          ),
        ),
      ),
    );
  }
}

class ShopContactSheet extends StatelessWidget {
  const ShopContactSheet({super.key});

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 38,
                height: 4,
                decoration: BoxDecoration(
                  color: C.goldSoft,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Text('كلّم النصر', style: tStyle(size: 20, weight: FontWeight.w800)),
            const SizedBox(height: 6),
            Text(
              'الحجز والتأكيد على واتساب المحل. في النسخة الأولى بنعرض الرقم بس، '
              'والفتح المباشر لواتساب هيتضاف بعدين.',
              style: tBody.copyWith(color: C.muted, fontSize: 12.5),
            ),
            const SizedBox(height: 16),
            Surface(
              radius: R.r19,
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(arDigits(kShopPhoneLocal),
                      style: tStyle(size: 17, weight: FontWeight.w700, spacing: 1)),
                  const Icon(Icons.chat_bubble_outline, size: 18, color: C.gold),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GoldButton(
              label: 'انسخ الرقم',
              height: 50,
              onTap: () async {
                await Clipboard.setData(const ClipboardData(text: kShopPhoneE164));
                if (context.mounted) Navigator.of(context).pop();
              },
            ),
          ],
        ),
      ),
    );
  }
}

void openShopContact(BuildContext context) {
  showModalBottomSheet<void>(
    context: context,
    backgroundColor: C.sheet,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(R.r26)),
    ),
    builder: (ctx) => const ShopContactSheet(),
  );
}
