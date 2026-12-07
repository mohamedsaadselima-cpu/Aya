import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../util/ar.dart';
import '../widgets/shell.dart';
import 'status.dart';

class ConfirmScreen extends StatefulWidget {
  const ConfirmScreen({super.key, required this.draft});
  final Draft draft;

  @override
  State<ConfirmScreen> createState() => _ConfirmScreenState();
}

class _ConfirmScreenState extends State<ConfirmScreen> {
  Booking? _booking;
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_started) return;
    _started = true;
    final repo = RepoScope.of(context);
    final draft = widget.draft;
    repo
        .create(
          service: draft.service,
          day: draft.day ?? DateTime.now(),
          slot: draft.slot ?? 540,
          notes: draft.notes,
          photos: draft.photos.toList(),
        )
        .then((b) {
      if (mounted) setState(() => _booking = b);
    });
  }

  void _home() => Navigator.of(context).popUntil((r) => r.isFirst);

  @override
  Widget build(BuildContext context) {
    final b = _booking;
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: b == null
            ? const Center(child: CircularProgressIndicator(color: C.gold))
            : Column(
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
                              GestureDetector(
                                onTap: _home,
                                child: Container(
                                  width: 32,
                                  height: 32,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: C.goldSoft, width: 1),
                                  ),
                                  child: const Icon(Icons.close, size: 16, color: C.muted),
                                ),
                              ),
                              Text('الخطوة ٣ من ٣ · تم',
                                  style: tStyle(size: 12, color: C.muted)),
                            ],
                          ),
                          const SizedBox(height: 12),
                          Center(
                            child: Container(
                              width: 68,
                              height: 68,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(color: C.gold, width: 1),
                              ),
                              child: const Icon(Icons.check, size: 32, color: C.gold),
                            ),
                          ),
                          const SizedBox(height: 14),
                          Text('تم الحجز',
                              style: tTitle, textAlign: TextAlign.center),
                          const SizedBox(height: 4),
                          Text('رقم الحجز',
                              style: tStyle(size: 12, color: C.muted),
                              textAlign: TextAlign.center),
                          const SizedBox(height: 2),
                          Text(
                            arNum(b.number),
                            style: tStyle(size: 40, weight: FontWeight.w800, spacing: 2),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 18),
                          Surface(
                            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
                            child: Column(
                              children: [
                                _DetailRow(label: 'الخدمة', value: b.service.title, bold: true),
                                const Hairline(),
                                _DetailRow(
                                  label: 'الميعاد',
                                  value: '${arDate(b.day)} ${arTime(b.slot)}',
                                ),
                                const Hairline(),
                                _DetailRow(
                                  label: 'الفرع',
                                  value: 'الزقازيق · الشرقية',
                                  bold: true,
                                ),
                                const Hairline(),
                                _DetailRow(
                                  label: 'السعر التقديري',
                                  value: '${arNum(b.price)} ج.م',
                                  prefix: 'بعد المعاينة',
                                  bold: true,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 12),
                          Surface(
                            radius: R.r19,
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    'هنبعتلك التأكيد ورقم الحجز على واتساب على الرقم اللي سجلته، '
                                    'وقبل الميعاد بيوم هيفضل تذكير.',
                                    style: tStyle(size: 12.5, color: C.muted, height: 1.7),
                                    textAlign: TextAlign.right,
                                  ),
                                ),
                                const SizedBox(width: 12),
                                Container(
                                  width: 34,
                                  height: 34,
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    border: Border.all(color: C.goldSoft, width: 1),
                                  ),
                                  child: const Icon(Icons.chat_bubble_outline,
                                      size: 16, color: C.gold),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Row(
                            children: [
                              Text('الخطوات الجاية',
                                  style: tStyle(size: 12, color: C.muted)),
                              const SizedBox(width: 10),
                              const Expanded(child: Hairline()),
                            ],
                          ),
                          const SizedBox(height: 8),
                          const _NextStep(
                            index: 1,
                            title: 'هنجهز مكان العربية',
                            subtitle: 'بنأكدلك الميعاد قبلها بيوم على واتساب',
                          ),
                          const Hairline(),
                          const _NextStep(
                            index: 2,
                            title: 'تعتزلنا العربية',
                            subtitle: 'الزقازيق · الشرقية',
                          ),
                          const Hairline(),
                          const _NextStep(
                            index: 3,
                            title: 'تستلمها وتدفع',
                            subtitle: 'الكاش أو الفيزا في المحل، مفيش عربون',
                          ),
                          const SizedBox(height: 10),
                        ],
                      ),
                    ),
                  ),
                  BottomCta(
                    extra: Center(
                      child: TextButton(
                        onPressed: _home,
                        child: Text('رجوع للرئيسية',
                            style: tStyle(size: 13, color: C.muted)),
                      ),
                    ),
                    child: GoldButton(
                      label: 'تابع حالة الحجز',
                      onTap: () => Navigator.of(context).push(
                        MaterialPageRoute<void>(builder: (_) => StatusScreen(booking: b)),
                      ),
                    ),
                  ),
                ],
              ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({
    required this.label,
    required this.value,
    this.prefix,
    this.bold = false,
  });
  final String label;
  final String value;
  final String? prefix;
  final bool bold;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: [
          Expanded(
            child: RichText(
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              text: TextSpan(
                children: [
                  if (prefix != null)
                    TextSpan(text: '$prefix ', style: tStyle(size: 12, color: C.muted)),
                  TextSpan(
                    text: value,
                    style: tStyle(
                      size: bold ? 15 : 13.5,
                      weight: bold ? FontWeight.w700 : FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(width: 10),
          Text(label, style: tStyle(size: 12, color: C.muted)),
        ],
      ),
    );
  }
}

class _NextStep extends StatelessWidget {
  const _NextStep({required this.index, required this.title, required this.subtitle});
  final int index;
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
                    style: tStyle(size: 14, weight: FontWeight.w700),
                    textAlign: TextAlign.right),
                const SizedBox(height: 2),
                Text(subtitle, style: tStyle(size: 11.5, color: C.muted), textAlign: TextAlign.right),
              ],
            ),
          ),
          const SizedBox(width: 10),
          Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: C.goldSoft, width: 1),
            ),
            child: Center(
              child: Text(arNum(index),
                  style: tStyle(size: 12, color: C.muted, weight: FontWeight.w700)),
            ),
          ),
        ],
      ),
    );
  }
}
