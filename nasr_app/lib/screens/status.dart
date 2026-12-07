import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util/ar.dart';
import '../widgets/car.dart';
import '../widgets/shell.dart';

class StatusScreen extends StatelessWidget {
  const StatusScreen({super.key, required this.booking});
  final Booking booking;

  @override
  Widget build(BuildContext context) {
    final b = booking;
    final started = b.slot + 100;
    final ready = b.slot + b.service.workHours * 60;

    final step1 = b.status == BStatus.pending ? _StepState.upcoming : _StepState.done;
    final step2 = switch (b.status) {
      BStatus.pending => _StepState.upcoming,
      BStatus.working => _StepState.current,
      BStatus.delivered => _StepState.done,
    };
    final step3 = b.status == BStatus.delivered ? _StepState.done : _StepState.upcoming;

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
                        Text('رقم ${arNum(b.number)}',
                            style: tStyle(size: 12, color: C.muted)),
                        Text('حالة الحجز', style: tScreen),
                      ],
                    ),
                    const SizedBox(height: 8),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        '${b.service.title} · ${arDate(b.day)} · الزقازيق',
                        style: tStyle(size: 12.5, color: C.muted),
                      ),
                    ),
                    if (b.status == BStatus.pending) ...[
                      const SizedBox(height: 10),
                      Align(
                        alignment: Alignment.centerRight,
                        child: Pill(label: statusLabel(b.status), color: C.gold),
                      ),
                    ],
                    const SizedBox(height: 16),
                    Surface(
                      radius: R.r26,
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 18),
                      child: _ProgressTrack(
                        steps: [
                          _ProgressStep('مستلم', arTime(b.slot), step1),
                          _ProgressStep('تحت الشغل', arTime(started), step2),
                          _ProgressStep('جاهز', arTime(ready), step3),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Surface(
                      radius: R.r26,
                      padding: const EdgeInsets.all(16),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text('وقت الاستلام المتوقع',
                                    style: tStyle(size: 12, color: C.muted),
                                    textAlign: TextAlign.right),
                                const SizedBox(height: 4),
                                Text(arTime(ready),
                                    style: tStyle(size: 30, weight: FontWeight.w800)),
                                const SizedBox(height: 4),
                                Text('النهاردة · الزقازيق · الشرقية',
                                    style: tStyle(size: 11.5, color: C.muted),
                                    textAlign: TextAlign.right),
                              ],
                            ),
                          ),
                          const SizedBox(width: 10),
                          const CarThumb(size: 74, radius: R.r17),
                        ],
                      ),
                    ),
                    const SizedBox(height: 14),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        const Icon(Icons.chat_bubble_outline, size: 15, color: C.muted),
                        const SizedBox(width: 6),
                        Flexible(
                          child: Text(
                            'بنبعتلك رسالة على واتساب أول ما العربية تكون جاهزة.',
                            style: tStyle(size: 12, color: C.muted),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Surface(
                      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                      child: Column(
                        children: [
                          _AmountRow(
                            label: 'المبلغ التقديري',
                            value: '${arNum(b.price)} ج.م',
                            bold: true,
                          ),
                          const Hairline(),
                          _AmountRow(
                            label: 'الدفع',
                            value: 'في المحل كاش أو فيزا',
                            bold: true,
                            mutedTail: 'الدفع',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 22),
                    Row(
                      children: [
                        Text('سجل العربية', style: tStyle(size: 12, color: C.muted)),
                        const SizedBox(width: 10),
                        const Expanded(child: Hairline()),
                      ],
                    ),
                    const SizedBox(height: 6),
                    _LogRow(
                      time: arTime(b.slot),
                      title: 'استلمنا العربية',
                      subtitle: b.sample ? 'العداد ${arNum(82400)} كم' : 'العداد مش مسجل',
                    ),
                    const Hairline(),
                    _LogRow(
                      time: arTime(started),
                      title: 'بدأنا الشغل',
                      subtitle: 'غسيل وتنشيف، وبعدها ${b.service.title}',
                    ),
                    const Hairline(),
                    _LogRow(
                      time: arTime(ready),
                      title: 'التسليم المتوقع',
                      subtitle: 'هيعتكلك واتساب أول ما تخلص',
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            BottomCta(
              child: OutlineButton2(
                label: 'كلّم المحل',
                icon: Icons.chat_bubble_outline,
                onTap: () => openShopContact(context),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

enum _StepState { done, current, upcoming }

class _ProgressStep {
  const _ProgressStep(this.label, this.time, this.state);
  final String label;
  final String time;
  final _StepState state;
}

class _ProgressTrack extends StatelessWidget {
  const _ProgressTrack({required this.steps});
  final List<_ProgressStep> steps;

  @override
  Widget build(BuildContext context) {
    final nodes = <Widget>[];
    for (var i = 0; i < steps.length; i++) {
      nodes.add(Expanded(child: _Node(step: steps[i])));
      if (i < steps.length - 1) {
        final done = steps[i].state == _StepState.done;
        nodes.add(
          Container(
            width: 46,
            height: 1,
            margin: const EdgeInsets.only(bottom: 34),
            color: done ? C.gold : C.goldSoft,
          ),
        );
      }
    }
    return Row(crossAxisAlignment: CrossAxisAlignment.start, children: nodes);
  }
}

class _Node extends StatelessWidget {
  const _Node({required this.step});
  final _ProgressStep step;

  @override
  Widget build(BuildContext context) {
    Widget dot;
    switch (step.state) {
      case _StepState.done:
        dot = Container(
          width: 28,
          height: 28,
          decoration: const BoxDecoration(shape: BoxShape.circle, color: C.gold),
          child: const Icon(Icons.check, size: 15, color: C.onGold),
        );
      case _StepState.current:
        dot = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: C.gold, width: 1),
          ),
          child: Center(
            child: Container(
              width: 8,
              height: 8,
              decoration: const BoxDecoration(shape: BoxShape.circle, color: C.gold),
            ),
          ),
        );
      case _StepState.upcoming:
        dot = Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            border: Border.all(color: C.goldSoft, width: 1),
            color: const Color(0x14FFFFFF),
          ),
        );
    }

    return Column(
      children: [
        dot,
        const SizedBox(height: 8),
        Text(
          step.label,
          style: tStyle(
            size: 12,
            weight: step.state == _StepState.upcoming ? FontWeight.w400 : FontWeight.w700,
            color: step.state == _StepState.upcoming ? C.muted : C.text,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 2),
        Text(step.time,
            style: tStyle(size: 10.5, color: C.muted), textAlign: TextAlign.center),
      ],
    );
  }
}

class _AmountRow extends StatelessWidget {
  const _AmountRow({
    required this.label,
    required this.value,
    this.bold = false,
    this.mutedTail,
  });
  final String label;
  final String value;
  final bool bold;
  final String? mutedTail;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 14),
      child: Row(
        children: [
          Expanded(
            child: Text(
              value,
              style: tStyle(size: bold ? 15 : 13.5, weight: bold ? FontWeight.w700 : FontWeight.w400),
              textAlign: TextAlign.right,
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: tStyle(size: 12, color: C.muted)),
        ],
      ),
    );
  }
}

class _LogRow extends StatelessWidget {
  const _LogRow({required this.time, required this.title, required this.subtitle});
  final String time;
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
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(R.r12),
              border: Border.all(color: C.goldSoft, width: 1),
            ),
            child: Text(time, style: tStyle(size: 11.5, color: C.text)),
          ),
        ],
      ),
    );
  }
}
