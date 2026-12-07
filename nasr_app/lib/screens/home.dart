import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util/ar.dart';
import '../widgets/shell.dart';
import 'photos.dart';
import 'shop.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  Service? _selected;

  void _start() {
    if (_selected == null) {
      _pickService();
      return;
    }
    _go(_selected!);
  }

  void _go(Service service) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => PhotosScreen(draft: Draft(service: service))),
    );
  }

  void _pickService() {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(R.r26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('اختار الخدمة الأول', style: tStyle(size: 18, weight: FontWeight.w800)),
              const SizedBox(height: 14),
              ...kServices.map(
                (s) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Surface(
                    radius: R.r17,
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
                    child: InkWell(
                      onTap: () {
                        Navigator.of(ctx).pop();
                        _go(s);
                      },
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceBetween,
                        children: [
                          Text(s.title, style: tStyle(size: 15, weight: FontWeight.w700)),
                          Text('من ${arNum(s.fromPrice)} ج.م',
                              style: tStyle(size: 12.5, color: C.muted)),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _openShop() {
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => const ShopScreen()));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.only(left: 18, right: 18, top: 10),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    BrandHeader(
                      logoKey: const ValueKey('shop-entry'),
                      onLogoLongPress: _openShop,
                    ),
                    const SizedBox(height: 22),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('أهلاً بك في النصر', style: tStyle(size: 13, color: C.muted)),
                    ),
                    const SizedBox(height: 4),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('اختار الخدمة', style: tTitle),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'ابعت صور العربية، اختار ميعاد، وهنأكدلك على واتساب.',
                        style: tBody.copyWith(color: C.muted),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(height: 18),
                    _ServiceGrid(selected: _selected, onTap: (s) => setState(() => _selected = s)),
                    const SizedBox(height: 26),
                    _SectionLabel(label: 'ليه النصر'),
                    _WhyRow(
                      icon: Icons.shield_outlined,
                      title: 'ضمان سنتين على الدهان',
                      subtitle: 'لو اللون اتغيّر نعيده على حسابنا',
                    ),
                    const Hairline(),
                    _WhyRow(
                      icon: Icons.schedule,
                      title: 'العربية بتدخل وتخرج في نفس اليوم',
                      subtitle: 'المواعيد محسوبة على كده من الأول',
                    ),
                    const Hairline(),
                    _WhyRow(
                      icon: Icons.chat_bubble_outline,
                      title: 'تأكيد ومتابعة على واتساب',
                      subtitle: 'من غير مكالمات ولا انتظار على التليفون',
                    ),
                    const SizedBox(height: 18),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('الزقازيق · الشرقية',
                          style: tStyle(size: 12.5, color: C.muted)),
                    ),
                    const SizedBox(height: 6),
                  ],
                ),
              ),
            ),
            BottomCta(
              child: GoldButton(label: 'احجز ميعاد', onTap: _start),
            ),
          ],
        ),
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Hairline(),
          const SizedBox(height: 10),
          Align(
            alignment: Alignment.centerRight,
            child: Text(label, style: tStyle(size: 12, color: C.muted)),
          ),
          const SizedBox(height: 6),
        ],
      ),
    );
  }
}

class _ServiceGrid extends StatelessWidget {
  const _ServiceGrid({required this.selected, required this.onTap});
  final Service? selected;
  final ValueChanged<Service> onTap;

  @override
  Widget build(BuildContext context) {
    Widget card(Service s) => Expanded(
          child: _ServiceCard(
            service: s,
            selected: selected?.id == s.id,
            onTap: () => onTap(s),
          ),
        );

    return Column(
      children: [
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [card(kServices[0]), const SizedBox(width: 10), card(kServices[1])],
          ),
        ),
        const SizedBox(height: 10),
        IntrinsicHeight(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [card(kServices[2]), const SizedBox(width: 10), card(kServices[3])],
          ),
        ),
      ],
    );
  }
}

class _ServiceCard extends StatelessWidget {
  const _ServiceCard({required this.service, required this.selected, required this.onTap});
  final Service service;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: selected ? C.goldFaint : C.card,
          borderRadius: BorderRadius.circular(R.r26),
          border: Border.all(color: selected ? C.gold : C.goldSoft, width: 1),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Align(
              alignment: Alignment.centerLeft,
              child: IconChip(icon: service.icon, size: 34, iconSize: 17),
            ),
            const SizedBox(height: 14),
            Text(service.title,
                style: tStyle(size: 16, weight: FontWeight.w700), textAlign: TextAlign.right),
            const SizedBox(height: 6),
            Text(service.subtitle,
                style: tStyle(size: 11.5, color: C.muted, height: 1.55),
                textAlign: TextAlign.right),
            const Spacer(),
            const SizedBox(height: 14),
            const Hairline(),
            const SizedBox(height: 10),
            RichText(
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              text: TextSpan(
                children: [
                  TextSpan(text: 'تبدأ من ', style: tStyle(size: 11.5, color: C.muted)),
                  TextSpan(
                    text: '${arNum(service.fromPrice)} ج.م',
                    style: tStyle(size: 13.5, weight: FontWeight.w700),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _WhyRow extends StatelessWidget {
  const _WhyRow({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: tStyle(size: 14.5, weight: FontWeight.w700), textAlign: TextAlign.right),
                const SizedBox(height: 3),
                Text(subtitle, style: tStyle(size: 12, color: C.muted), textAlign: TextAlign.right),
              ],
            ),
          ),
          const SizedBox(width: 12),
          IconChip(icon: icon, size: 38, iconSize: 17),
        ],
      ),
    );
  }
}
