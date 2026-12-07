import 'package:flutter/material.dart';

import '../models.dart';
import '../theme.dart';
import '../widgets/car.dart';
import 'times.dart';

class PhotosScreen extends StatefulWidget {
  const PhotosScreen({super.key, required this.draft});
  final Draft draft;

  @override
  State<PhotosScreen> createState() => _PhotosScreenState();
}

class _PhotosScreenState extends State<PhotosScreen> {
  late final TextEditingController _notes =
      TextEditingController(text: widget.draft.notes);

  @override
  void dispose() {
    _notes.dispose();
    super.dispose();
  }

  void _next() {
    widget.draft.notes = _notes.text.trim();
    Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => TimesScreen(draft: widget.draft)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final photos = widget.draft.photos;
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
                        Text('الخطوة ٢ من ٣', style: tStyle(size: 12, color: C.muted)),
                        Text('صور العربية', style: tScreen),
                      ],
                    ),
                    const SizedBox(height: 12),
                    const StepBar(current: 2),
                    const SizedBox(height: 14),
                    Align(
                      alignment: Alignment.centerRight,
                      child: Text(
                        'صور العربية من تلات زوايا: الجنبين، وقريب من مكان الخدش.',
                        style: tBody.copyWith(color: C.muted),
                        textAlign: TextAlign.right,
                      ),
                    ),
                    const SizedBox(height: 16),
                    AspectRatio(
                      aspectRatio: 1.85,
                      child: _PhotoSlot(
                        label: 'الجنب الشمال',
                        added: photos.contains('left'),
                        onTap: () => setState(() => _toggle(photos, 'left')),
                      ),
                    ),
                    const SizedBox(height: 10),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Expanded(
                          child: AspectRatio(
                            aspectRatio: 0.62,
                            child: _PhotoSlot(
                              label: 'الجنب اليمين',
                              added: photos.contains('right'),
                              zoom: 1.6,
                              onTap: () => setState(() => _toggle(photos, 'right')),
                            ),
                          ),
                        ),
                        const SizedBox(width: 10),
                        Expanded(
                          child: AspectRatio(
                            aspectRatio: 0.62,
                            child: _PhotoSlot(
                              label: 'قريب من الخدش',
                              added: photos.contains('close'),
                              zoom: 1.6,
                              onTap: () => setState(() => _toggle(photos, 'close')),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Surface(
                      radius: R.r19,
                      padding: const EdgeInsets.fromLTRB(14, 12, 14, 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Align(
                            alignment: Alignment.centerRight,
                            child: Text('ملاحظات (اختياري)',
                                style: tStyle(size: 11.5, color: C.muted)),
                          ),
                          TextField(
                            controller: _notes,
                            textAlign: TextAlign.right,
                            textDirection: TextDirection.rtl,
                            maxLines: 2,
                            minLines: 1,
                            style: tStyle(size: 13.5, height: 1.6),
                            cursorColor: C.gold,
                            decoration: InputDecoration(
                              isDense: true,
                              border: InputBorder.none,
                              contentPadding: const EdgeInsets.only(top: 6),
                              hintText: 'اكتب ملاحظتك للمحل',
                              hintStyle: tStyle(size: 13.5, color: C.dim),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Padding(
                          padding: EdgeInsets.only(top: 2),
                          child: Icon(Icons.info_outline, size: 15, color: C.muted),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Text(
                            'الصور بتوصل للمحل على طول، وبنرد عليك بالسعر قبل ما تجيلنا.',
                            style: tStyle(size: 12, color: C.muted, height: 1.5),
                            textAlign: TextAlign.right,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 8),
                  ],
                ),
              ),
            ),
            BottomCta(child: GoldButton(label: 'التالي', onTap: _next)),
          ],
        ),
      ),
    );
  }

  void _toggle(Set<String> photos, String key) {
    if (photos.contains(key)) {
      photos.remove(key);
    } else {
      photos.add(key);
    }
  }
}

class _PhotoSlot extends StatelessWidget {
  const _PhotoSlot({
    required this.label,
    required this.added,
    required this.onTap,
    this.zoom = 1.0,
  });
  final String label;
  final bool added;
  final VoidCallback onTap;
  final double zoom;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        clipBehavior: Clip.antiAlias,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(R.r19),
          border: Border.all(color: C.goldSoft, width: 1),
          gradient: const LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [Color(0xFF0B2718), Color(0xFF06170F)],
          ),
        ),
        child: Stack(
          children: [
            Positioned.fill(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 16),
                child: CarArt(zoom: zoom),
              ),
            ),
            Positioned(
              top: 10,
              right: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(
                  color: const Color(0xCC04150F),
                  borderRadius: BorderRadius.circular(R.r12),
                  border: Border.all(color: C.goldSoft, width: 1),
                ),
                child: Text(label, style: tStyle(size: 11.5, weight: FontWeight.w700)),
              ),
            ),
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                width: 30,
                height: 30,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: added ? C.gold : const Color(0xCC04150F),
                  border: Border.all(color: added ? C.gold : C.goldSoft, width: 1),
                ),
                child: Icon(
                  added ? Icons.check : Icons.photo_camera_outlined,
                  size: 16,
                  color: added ? C.onGold : C.muted,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
