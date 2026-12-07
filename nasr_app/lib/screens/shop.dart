import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util/ar.dart';
import '../widgets/car.dart';
import '../widgets/shell.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final repo = RepoScope.of(context);
    final today = dayOnly(DateTime.now());
    final bookings = repo.forDay(today);
    final pending = bookings.where((b) => b.status == BStatus.pending).length;
    final total = bookings.fold<int>(0, (sum, b) => sum + b.price);
    final upcoming = repo.all.where((b) => b.day.isAfter(today)).toList()
      ..sort((a, b) => a.day != b.day ? a.day.compareTo(b.day) : a.slot.compareTo(b.slot));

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
                      trailing: ChipButton(
                        label: 'واجهة العميل',
                        icon: Icons.arrow_forward,
                        onTap: () => Navigator.of(context).pop(),
                      ),
                    ),
                    const SizedBox(height: 22),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(arDate(today), style: tStyle(size: 12.5, color: C.muted)),
                    ),
                    const SizedBox(height: 2),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text('النهاردة', style: tTitle),
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'الزقازيق · الشرقية · ${arNum(bookings.length)} حجوزات · '
                        '${arNum(pending)} في انتظار التأكيد · ${arNum(total)} ج.م',
                        style: tStyle(size: 12, color: C.muted, height: 1.6),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(height: 18),
                    if (bookings.isEmpty)
                      Surface(
                        radius: R.r26,
                        padding: const EdgeInsets.all(20),
                        child: Column(
                          children: [
                            const Icon(Icons.event_available_outlined, size: 26, color: C.gold),
                            const SizedBox(height: 10),
                            Text('مفيش حجوزات النهاردة',
                                style: tStyle(size: 15, weight: FontWeight.w700),
                                textAlign: TextAlign.center),
                            const SizedBox(height: 6),
                            Text(
                              'أي حجز جديد من ناحية العميل هيظهر هنا على طول.',
                              style: tStyle(size: 12, color: C.muted, height: 1.6),
                              textAlign: TextAlign.center,
                            ),
                          ],
                        ),
                      )
                    else
                      for (final b in bookings) ...[
                        _BookingCard(
                          booking: b,
                          onAdvance: () => repo.setStatus(
                            b.id,
                            b.status == BStatus.pending ? BStatus.working : BStatus.delivered,
                          ),
                        ),
                        const SizedBox(height: 10),
                      ],
                    if (upcoming.isNotEmpty) ...[
                      const SizedBox(height: 8),
                      Row(
                        children: [
                          Text('الجاي', style: tStyle(size: 12, color: C.muted)),
                          const SizedBox(width: 10),
                          const Expanded(child: Hairline()),
                        ],
                      ),
                      const SizedBox(height: 4),
                      for (final b in upcoming) _UpcomingRow(booking: b),
                    ],
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            _BottomNav(),
          ],
        ),
      ),
    );
  }
}

class _BookingCard extends StatelessWidget {
  const _BookingCard({required this.booking, required this.onAdvance});
  final Booking booking;
  final VoidCallback onAdvance;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final action = switch (b.status) {
      BStatus.pending => SizedBox(
          width: 86,
          child: GoldButton(label: 'تأكيد', height: 42, onTap: onAdvance),
        ),
      BStatus.working => Pill(label: statusLabel(b.status), color: C.text),
      BStatus.delivered => Pill(label: statusLabel(b.status), color: C.muted),
    };

    return Surface(
      radius: R.r26,
      padding: const EdgeInsets.all(14),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.displayName,
                    style: tStyle(size: 16.5, weight: FontWeight.w700),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 4),
                Text(
                  b.carModel == null ? b.service.title : '${b.service.title} · ${b.carModel}',
                  style: tStyle(size: 12, color: C.muted),
                  textAlign: TextAlign.right,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
                const SizedBox(height: 6),
                Text(arTime(b.slot), style: tStyle(size: 13, weight: FontWeight.w700)),
              ],
            ),
          ),
          const SizedBox(width: 10),
          CarThumb(size: 58, radius: R.r17),
          const SizedBox(width: 10),
          GestureDetector(
            onTap: b.status == BStatus.working ? onAdvance : null,
            child: action,
          ),
        ],
      ),
    );
  }
}

class _BottomNav extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    Widget item(String label, {bool active = false, VoidCallback? onTap}) {
      return Expanded(
        child: GestureDetector(
          onTap: onTap,
          behavior: HitTestBehavior.opaque,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                label,
                style: tStyle(
                  size: 13,
                  weight: active ? FontWeight.w700 : FontWeight.w400,
                  color: active ? C.text : C.muted,
                ),
              ),
              const SizedBox(height: 6),
              Container(
                width: active ? 22 : 0,
                height: 2,
                color: active ? C.gold : Colors.transparent,
              ),
            ],
          ),
        ),
      );
    }

    return Container(
      decoration: const BoxDecoration(
        border: Border(top: BorderSide(color: C.goldSoft, width: 1)),
      ),
      padding: EdgeInsets.only(bottom: MediaQuery.of(context).padding.bottom),
      height: 58 + MediaQuery.of(context).padding.bottom,
      child: Row(
        children: [
          item('النهاردة', active: true),
          item('العملاء', onTap: () => _soon(context)),
          item('التقارير', onTap: () => _soon(context)),
        ],
      ),
    );
  }

  void _soon(BuildContext context) {
    showModalBottomSheet<void>(
      context: context,
      backgroundColor: C.sheet,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(R.r26)),
      ),
      builder: (ctx) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text('الشاشة دي لسه مش مبنية',
                  style: tStyle(size: 17, weight: FontWeight.w800), textAlign: TextAlign.right),
              const SizedBox(height: 8),
              Text(
                'النسخة الأولى فيها لوحة النهاردة بس. العملاء والتقارير بييجوا بعد كده.',
                style: tStyle(size: 12.5, color: C.muted, height: 1.7),
                textAlign: TextAlign.right,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _UpcomingRow extends StatelessWidget {
  const _UpcomingRow({required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 10),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(b.displayName,
                    style: tStyle(size: 13.5, weight: FontWeight.w700),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
                const SizedBox(height: 2),
                Text('${b.service.title} · ${arDate(b.day)} · ${arTime(b.slot)}',
                    style: tStyle(size: 11.5, color: C.muted),
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Pill(label: statusLabel(b.status), color: C.muted),
        ],
      ),
    );
  }
}
