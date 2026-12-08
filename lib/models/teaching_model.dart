/// A card in a teaching stage.
///
/// [number] is set on the step-by-step cards only: those are performed in
/// order, so they carry a badge and a kind (فرض / سنة / شرط). The cards that
/// come before them are read rather than performed and have no number.
class TeachingCard {
  final String titleAr;
  final String titleEn;
  final String bodyAr;
  final String bodyEn;
  final List<String> bulletsAr;
  final List<String> bulletsEn;

  /// The source line at the foot of the card, in the same shape the fiqh
  /// sections use: «المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٣٨».
  final String sourceAr;
  final String sourceEn;

  final int? number;
  final String kindAr;
  final String kindEn;

  const TeachingCard({
    required this.titleAr,
    required this.titleEn,
    this.bodyAr = '',
    this.bodyEn = '',
    this.bulletsAr = const <String>[],
    this.bulletsEn = const <String>[],
    this.sourceAr = '',
    this.sourceEn = '',
    this.number,
    this.kindAr = '',
    this.kindEn = '',
  });

  bool get isStep => number != null;

  String getTitle(bool isArabic) => isArabic ? titleAr : titleEn;
  String getBody(bool isArabic) => isArabic ? bodyAr : bodyEn;
  List<String> getBullets(bool isArabic) => isArabic ? bulletsAr : bulletsEn;
  String getSource(bool isArabic) => isArabic ? sourceAr : sourceEn;
  String getKind(bool isArabic) => isArabic ? kindAr : kindEn;
}

/// One stage of the teaching path.
///
/// Only stage 2, الوضوء, is built. Stages 1 (الطهارة), 3 (كيفية الصلاة) and
/// 4 (مبطلات الصلاة) are planned and not started.
class TeachingStage {
  final String id;
  final String labelAr;
  final String labelEn;
  final String titleAr;
  final String titleEn;
  final String introAr;
  final String introEn;
  final String readHeadingAr;
  final String readHeadingEn;
  final String stepHeadingAr;
  final String stepHeadingEn;
  final List<TeachingCard> cards;

  const TeachingStage({
    required this.id,
    required this.labelAr,
    required this.labelEn,
    required this.titleAr,
    required this.titleEn,
    required this.introAr,
    required this.introEn,
    required this.readHeadingAr,
    required this.readHeadingEn,
    required this.stepHeadingAr,
    required this.stepHeadingEn,
    required this.cards,
  });

  String getLabel(bool isArabic) => isArabic ? labelAr : labelEn;
  String getTitle(bool isArabic) => isArabic ? titleAr : titleEn;
  String getIntro(bool isArabic) => isArabic ? introAr : introEn;
  String getReadHeading(bool isArabic) =>
      isArabic ? readHeadingAr : readHeadingEn;
  String getStepHeading(bool isArabic) =>
      isArabic ? stepHeadingAr : stepHeadingEn;

  List<TeachingCard> get readCards =>
      cards.where((card) => !card.isStep).toList(growable: false);

  List<TeachingCard> get stepCards =>
      cards.where((card) => card.isStep).toList(growable: false);
}
