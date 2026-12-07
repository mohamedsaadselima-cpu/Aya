import 'package:flutter/material.dart';

import '../models.dart';
import '../repo.dart';
import '../theme.dart';
import '../util/ar.dart';
import '../widgets/shell.dart';
import 'confirm.dart';

class TimesScreen extends StatefulWidget {
  const TimesScreen({super.key, required this.draft});
  final Draft draft;

  @override
  State<TimesScreen> createState() => _TimesScreenState();
}

class _TimesScreenState extends State<TimesScreen> {
  late DateTime _day;
  int? _slot;

  bool _inited = false;

  @override
  void initState() {
    super.initState();
    _day = widget.draft.day ?? dayOnly(DateTime.now());
    _slot = widget.draft.slot;
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_inited) return;
    _inited = true;
    // Start on today when the shop still has room today, else tomorrow.
    if (widget.draft.day == null && RepoScope.of(context).freeSlotsOn(_day) == 0) {
      _day = _day.add(const Duration(days: 1));
    }
  }

  List<DateTime> get _days =>
      List.generate(5, (i) => dayOnly(DateTime.now()).add(Duration(days: i)));

  bool _taken(BookingsRepo repo, int minutes) => repo.slotTaken(_day, minutes);

  int? _firstFreeOn(BookingsRepo repo) {
    final slots = [...kMorningSlots, ...kAfternoonSlots];
    for (final s in slots) {
      if (s.blockedByShop) continue;
      if (!repo.slotTaken(_day, s.minutes)) return s.minutes;
    }
    return null;
  }

  void _next(BookingsRepo repo) {
    if (_slot == null) {
      final free = _firstFreeOn(repo);
      if (free == null) return;
      _slot = free;
    }
    widget.draft.day = _day;
    widget.draft.slot = _slot;
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => ConfirmScreen(draft: widget.draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final repo = RepoScope.of(context);
    final nearest = repo.nextFree(dayOnly(DateTime.now()));
    final freeCount = repo.freeSlotsOn(_day);
    final service = widget.draft.service;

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
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('الخطوة ٣ من ٣', style: tStyle(size: 12, color: C.muted)),
                        Text('اختار ميعاد', style: tScreen),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const StepBar(current: 3),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'الميعاد بيتمسك ربع ساعة، والعربية بتدخل في نفس اليوم.',
                        style: tBody.copyWith(color: C.muted),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        for (var i = 0; i < _days.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(child: _DayChip(
                            day: _days[i],
                            selected: sameDay(_days[i], _day),
                            onTap: () => setState(() {
                              _day = _days[i];
                              _slot = null;
                            }),
                          )),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    _GroupLabel(label: 'صباحاً'),
                    Row(
                      children: [
                        for (var i = 0; i < kMorningSlots.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _SlotTile(
                              minutes: kMorningSlots[i].minutes,
                              selected: _slot == kMorningSlots[i].minutes,
                              taken: kMorningSlots[i].blockedByShop || _taken(repo, kMorningSlots[i].minutes),
                              onTap: () => setState(() => _slot = kMorningSlots[i].minutes),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    _GroupLabel(label: 'بعد الظهر'),
                    Row(
                      children: [
                        for (var i = 0; i < kAfternoonSlots.length; i++) ...[
                          if (i > 0) const SizedBox(width: 8),
                          Expanded(
                            child: _SlotTile(
                              minutes: kAfternoonSlots[i].minutes,
                              selected: _slot == kAfternoonSlots[i].minutes,
                              taken: kAfternoonSlots[i].blockedByShop || _taken(repo, kAfternoonSlots[i].minutes),
                              onTap: () => setState(() => _slot = kAfternoonSlots[i].minutes),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 20),
                    Surface(
                      radius: R.r26,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('أقرب ميعاد فاضي',
                                    style: tStyle(size: 12, color: C.muted),
                                    textAlign: TextAlign.right),
                                const SizedBox(height: 4),
                                Text(
                                  nearest == null
                                      ? 'مفيش مواعيد فاضية قريب'
                                      : '${arDate(nearest.$1)} ${arTime(nearest.$2)}',
                                  style: tStyle(size: 15, weight: FontWeight.w700),
                                  textAlign: TextAlign.right,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Pill(label: '${arNum(freeCount)} أوقات فاضية'),
                        ],
                      ),
                    ),
                    const SizedBox(height: 20),
                    const Hairline(),
                    _InfoRow(
                      icon: Icons.schedule,
                      title: 'مدة الشغل ${arDuration(service.workHours)}',
                      subtitle: service.id == 'ceramic'
                          ? 'حماية السيراميك بتاخد اليوم كله'
                          : '${service.title} بتاخد حوالي ${arDuration(service.workHours)}',
                    ),
                    const Hairline(),
                    _InfoRow(
                      icon: Icons.place_outlined,
                      title: 'تسيب العربية وتستلمها نفس اليوم',
                      subtitle: 'الزقازيق · الشرقية',
                    ),
                    const SizedBox(height: 16),
                    OutlineButton2(
                      label: 'مش لاقي وقت يناسبك؟ كلّمنا',
                      onTap: () => openShopContact(context),
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            BottomCta(child: GoldButton(label: 'كمّل الحجز', onTap: () => _next(repo))),
          ],
        ),
      ),
    );
  }
}

class _GroupLabel extends StatelessWidget {
  const _GroupLabel({required this.label});
  final String label;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Hairline(),
          const SizedBox(height: 8),
          Align(
            alignment: Alignment.centerRight,
            child: Text(label, style: tStyle(size: 12, color: C.muted)),
          ),
        ],
      ),
    );
  }
}

class _DayChip extends StatelessWidget {
  const _DayChip({required this.day, required this.selected, required this.onTap});
  final DateTime day;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12),
        decoration: BoxDecoration(
          color: selected ? C.goldFaint : C.card,
          borderRadius: BorderRadius.circular(R.r17),
          border: Border.all(color: selected ? C.gold : C.goldSoft, width: 1),
        ),
        child: Column(
          children: [
            Text(weekdayOf(day),
                style: tStyle(size: 11.5, color: selected ? C.gold : C.muted)),
            const SizedBox(height: 6),
            Text(
              arNum(day.day),
              style: tStyle(
                size: 20,
                weight: FontWeight.w700,
                color: selected ? C.gold : C.text,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SlotTile extends StatelessWidget {
  const _SlotTile({
    required this.minutes,
    required this.selected,
    required this.taken,
    required this.onTap,
  });
  final int minutes;
  final bool selected;
  final bool taken;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: taken ? null : onTap,
      child: Container(
        height: 74,
        decoration: BoxDecoration(
          color: selected ? C.gold : C.card,
          borderRadius: BorderRadius.circular(R.r17),
          border: Border.all(color: selected ? C.gold : C.goldSoft, width: 1),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(
              arClock(minutes),
              style: tStyle(
                size: 15.5,
                weight: FontWeight.w700,
                color: selected ? C.onGold : (taken ? C.dim : C.text),
              ),
            ),
            if (taken) ...[
              const SizedBox(height: 3),
              Text('محجوز', style: tStyle(size: 10.5, color: C.dim)),
            ],
          ],
        ),
      ),
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({required this.icon, required this.title, required this.subtitle});
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: tStyle(size: 13.5, weight: FontWeight.w700),
                    textAlign: TextAlign.right),
                const SizedBox(height: 2),
                Text(subtitle, style: tStyle(size: 11.5, color: C.muted), textAlign: TextAlign.right),
              ],
            ),
          ),
          const SizedBox(width: 10),
          IconChip(icon: icon, size: 34, iconSize: 16),
        ],
      ),
    );
  }
}
