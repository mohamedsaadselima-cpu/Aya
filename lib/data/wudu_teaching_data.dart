import '../models/teaching_model.dart';

/// Stage 2 of the teaching path: الوضوء.
///
/// Every card carries the page of al-Fiqh al-Muyassar it comes from, in the
/// same source line shape the fiqh sections use. The eight movements are our
/// own step-by-step wording laid on top of the book's six obligatory parts,
/// each labelled فرض or سنة or شرط so a beginner can see which is which.
class WuduTeachingData {
  WuduTeachingData._();

  static const TeachingStage stage = TeachingStage(
    id: 'wudu',
    labelAr: 'المرحلة ٢',
    labelEn: 'Stage 2',
    titleAr: 'الوضوء',
    titleEn: 'Wudu',
    introAr:
        'الوضوء شرط لصحة الصلاة، وفرائضه ستة كما عدّها الفقه الميسر (ص ١٨-١٩). '
        'اقرأ أولاً شروطه وفرائضه وسننه ونواقضه، ثم امشِ على ثماني حركات بالترتيب، '
        'كل حركة بمصدرها.',
    introEn:
        'Wudu is a condition of the prayer, and its obligatory parts are six as '
        'al-Fiqh al-Muyassar counts them (pp. 38-39). Read its conditions, its '
        'obligatory parts, its Sunnahs and what breaks it first, then walk the '
        'eight movements in order, each with its source.',
    readHeadingAr: 'أولاً: ما يُعرف قبل أن تبدأ',
    readHeadingEn: 'First: what to know before you start',
    stepHeadingAr: 'ثانياً: الوضوء خطوة بخطوة',
    stepHeadingEn: 'Second: wudu, step by step',
    cards: <TeachingCard>[
      TeachingCard(
        titleAr: 'شروطه الثمانية',
        titleEn: 'Its eight conditions',
        bodyAr:
            'ثمانية عدّها الفقه الميسر (ص ١٨). ومنها أمر يغفل عنه كثيرون: إزالة '
            'ما يمنع وصول الماء إلى البشرة، كطلاء الأظافر. والنية شرط، ولا يشرع '
            'التلفظ بها.',
        bodyEn:
            'Al-Fiqh al-Muyassar counts eight (p. 38). One of them is often '
            'missed: removing anything that stops water reaching the skin, such '
            'as nail polish. The intention is a condition, and saying it out '
            'loud is not prescribed.',
        bulletsAr: <String>[
          'الإسلام والعقل والتمييز.',
          'النية، ولا يشرع التلفظ بها لعدم ثبوته عن النبي ﷺ.',
          'الماء الطهور، فلا يصح الوضوء بالنجس.',
          'إزالة ما يمنع وصول الماء إلى البشرة، كالطلاء والشمع.',
          'الاستجمار أو الاستنجاء عند وجود سببهما.',
          'الموالاة: أن يكون غسل العضو عقب الذي قبله بلا تأخير.',
          'الترتيب: الوجه، فاليدان، فالرأس، فالرجلان.',
          'غسل جميع الأعضاء الواجب غسلها.',
        ],
        bulletsEn: <String>[
          'Islam, reason and discernment.',
          'The intention, which is not said out loud because nothing establishes that from the Prophet ﷺ.',
          'Pure water; wudu is not valid with impure water.',
          'Removing anything that stops water reaching the skin, such as polish or wax.',
          'Cleaning oneself with stones or water when either is due.',
          'Continuity: washing each part straight after the one before it, without a pause.',
          'Order: the face, then the arms, then the head, then the feet.',
          'Washing every part that must be washed.',
        ],
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, p. 38.',
      ),
      TeachingCard(
        titleAr: 'فرائضه الستة',
        titleEn: 'Its six obligatory parts',
        bodyAr:
            'الفروض هي الأعضاء التي لا يصح الوضوء بترك شيء منها، وهي ستة. '
            'والمضمضة والاستنشاق داخلتان في فريضة الوجه، لأن الفم والأنف من الوجه.',
        bodyEn:
            'The obligatory parts are the limbs without which the wudu is not '
            'valid, and they are six. Rinsing the mouth and sniffing water fall '
            'inside the face, because the mouth and the nose are part of it.',
        bulletsAr: <String>[
          'غسل الوجه بكامله، ومنه المضمضة والاستنشاق.',
          'غسل اليدين إلى المرفقين.',
          'مسح الرأس كله مع الأذنين، فلا يُجزئ بعضه دون بعض.',
          'غسل الرجلين إلى الكعبين.',
          'الترتيب.',
          'الموالاة.',
        ],
        bulletsEn: <String>[
          'Washing the whole face, which includes rinsing the mouth and sniffing water.',
          'Washing the arms to the elbows.',
          'Wiping the whole head together with the ears; part of it does not do.',
          'Washing the feet to the ankles.',
          'Order.',
          'Continuity.',
        ],
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨-١٩.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 38-39.',
      ),
      TeachingCard(
        titleAr: 'سننه الثمانية',
        titleEn: 'Its eight Sunnahs',
        bodyAr:
            'سنن يُؤجر فاعلها ولا حرج على تاركها، والوضوء صحيح بدونها. والواجب في '
            'الغسل مرة واحدة، والثلاث سنة.',
        bodyEn:
            'Sunnahs that are rewarded when done and carry no blame when left; '
            'the wudu is valid without them. Washing once is what is required, '
            'and three times is the Sunnah.',
        bulletsAr: <String>[
          'التسمية في أوله.',
          'السواك.',
          'غسل الكفين ثلاثاً في أول الوضوء.',
          'المبالغة في المضمضة والاستنشاق لغير الصائم.',
          'الدلك وتخليل اللحية الكثيفة بالماء.',
          'تقديم اليمنى على اليسرى في اليدين والرجلين.',
          'تثليث الغسل في الوجه واليدين والرجلين.',
          'الذكر الوارد بعد الوضوء.',
        ],
        bulletsEn: <String>[
          'Saying the name of Allah at the start.',
          'Using the siwak.',
          'Washing the hands three times at the beginning.',
          'Doing the mouth and nose thoroughly, for one who is not fasting.',
          'Rubbing the limbs and running wet fingers through a thick beard.',
          'Starting with the right hand and foot before the left.',
          'Washing the face, arms and feet three times.',
          'The words reported after the wudu.',
        ],
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٩-٢٠.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 39-40.',
      ),
      TeachingCard(
        titleAr: 'نواقضه الستة',
        titleEn: 'Its six invalidators',
        bodyAr:
            'ستة يبطل بها الوضوء، فلا تصح الصلاة بعدها حتى تتوضأ. والنوم اليسير '
            'لا ينقض، والذي ينقض هو المستغرق الذي لا يبقى معه إدراك.',
        bodyEn:
            'Six things break the wudu, and no prayer is valid after them until '
            'you perform it again. Light dozing does not break it; what breaks '
            'it is deep sleep in which awareness is gone.',
        bulletsAr: <String>[
          'الخارج من السبيلين، قليلاً كان أو كثيراً.',
          'خروج النجاسة من بقية البدن، فإن فحش وكثر فالأولى أن يتوضأ منه.',
          'زوال العقل أو تغطيته بإغماء أو نوم مستغرق.',
          'مس الفرج بلا حائل.',
          'أكل لحم الإبل.',
          'الردة عن الإسلام.',
        ],
        bulletsEn: <String>[
          'Anything leaving the two passages, whether little or much.',
          'Impurity leaving the rest of the body; if it is copious, wiping it and repeating the wudu is the safer course.',
          'Loss of reason, or its covering by fainting or deep sleep.',
          'Touching the private part without a barrier.',
          'Eating camel meat.',
          'Apostasy from Islam.',
        ],
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٢١-٢٢.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 41-42.',
      ),
      TeachingCard(
        titleAr: 'المسح على الخفين والجوربين',
        titleEn: 'Wiping over the khuffs and socks',
        bodyAr:
            'مسح الخف أو الجورب بدل غسل الرجلين رخصة ثابتة، ومدتها للمقيم يوم '
            'وليلة، وللمسافر ثلاثة أيام بلياليها. وهذا الباب مشروح كاملاً في '
            'موضوع المسح على الخفين داخل التطبيق.',
        bodyEn:
            'Wiping over the khuff or the sock instead of washing the feet is an '
            'established concession: a day and a night for the resident, and '
            'three days and nights for the traveller. The app topic on wiping '
            'over the khuffs sets the whole chapter out.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٢٤-٢٧.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 44-47.',
      ),
      TeachingCard(
        number: 1,
        kindAr: 'شرط',
        kindEn: 'condition',
        titleAr: 'النية',
        titleEn: 'The intention',
        bodyAr:
            'انوِ بقلبك الطهارة للصلاة، ولا يشرع التلفظ بها لعدم ثبوته عن النبي ﷺ. '
            'والنية شرط في صحة الوضوء.',
        bodyEn:
            'Intend in your heart purification for the prayer. Saying it out '
            'loud is not prescribed, because nothing establishes that from the '
            'Prophet ﷺ. The intention is a condition of a valid wudu.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, p. 38.',
      ),
      TeachingCard(
        number: 2,
        kindAr: 'سنة',
        kindEn: 'Sunnah',
        titleAr: 'غسل الكفين ثلاثاً',
        titleEn: 'Washing the hands three times',
        bodyAr:
            'اغسل كفيك ثلاثاً في أول الوضوء قبل أن تدخلهما في الإناء، وهي سنة '
            'لفعله ﷺ.',
        bodyEn:
            'Wash your hands three times at the start, before putting them into '
            'the vessel. It is a Sunnah because he ﷺ did it.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٩.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, p. 39.',
      ),
      TeachingCard(
        number: 3,
        kindAr: 'فرض',
        kindEn: 'obligatory',
        titleAr: 'المضمضة والاستنشاق',
        titleEn: 'Rinsing the mouth and sniffing water',
        bodyAr:
            'مضمض: أدِر الماء في فمك ثم أخرجه. واستنشق: اجذب الماء إلى أنفك ثم '
            'استنثر. وهما داخلان في فريضة الوجه، لأن الفم والأنف من الوجه. ويستحب '
            'المبالغة فيهما لغير الصائم.',
        bodyEn:
            'Rinse: move water round your mouth and spit it out. Sniff: draw '
            'water into the nose and blow it out. Both fall inside the face, '
            'because the mouth and nose are part of it, and doing them '
            'thoroughly is a Sunnah for one who is not fasting.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨، ٤٠.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 38, 40.',
      ),
      TeachingCard(
        number: 4,
        kindAr: 'فرض',
        kindEn: 'obligatory',
        titleAr: 'غسل الوجه',
        titleEn: 'Washing the face',
        bodyAr:
            'اغسل وجهك كاملاً مرة واحدة، والثلاث سنة لفعله ﷺ. والمضمضة '
            'والاستنشاق داخلتان في هذه الفريضة.',
        bodyEn:
            'Wash your whole face once; three times is the Sunnah because he ﷺ '
            'did it. Rinsing the mouth and sniffing water fall inside this '
            'obligation.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨، ٤٠.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 38, 40.',
      ),
      TeachingCard(
        number: 5,
        kindAr: 'فرض',
        kindEn: 'obligatory',
        titleAr: 'غسل اليدين إلى المرفقين',
        titleEn: 'Washing the arms to the elbows',
        bodyAr:
            'اغسل يديك إلى المرفقين، وابدأ باليمنى ثم اليسرى، وتقديم اليمنى سنة.',
        bodyEn:
            'Wash your arms to the elbows, starting with the right and then the '
            'left; beginning on the right is a Sunnah.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨، ٤٠.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 38, 40.',
      ),
      TeachingCard(
        number: 6,
        kindAr: 'فرض',
        kindEn: 'obligatory',
        titleAr: 'مسح الرأس مع الأذنين',
        titleEn: 'Wiping the head with the ears',
        bodyAr:
            'امسح رأسك كله، والأذنان من الرأس، فلا يُجزئ مسح بعض الرأس دون بعضه.',
        bodyEn:
            'Wipe your whole head. The ears are part of the head, and wiping '
            'part of the head without the rest does not do.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, p. 38.',
      ),
      TeachingCard(
        number: 7,
        kindAr: 'فرض',
        kindEn: 'obligatory',
        titleAr: 'غسل الرجلين إلى الكعبين',
        titleEn: 'Washing the feet to the ankles',
        bodyAr:
            'اغسل رجليك إلى الكعبين، وابدأ باليمنى. وتأكد أن الماء عمّ القدم، '
            'فالموضع الذي لم يصبه الماء يوجب إعادة الوضوء.',
        bodyEn:
            'Wash your feet to the ankles, starting with the right. Make sure '
            'the water reaches the whole foot: a spot the water missed means '
            'the wudu is repeated.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٩.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, p. 39.',
      ),
      TeachingCard(
        number: 8,
        kindAr: 'سنة',
        kindEn: 'Sunnah',
        titleAr: 'الذكر بعد الوضوء',
        titleEn: 'The words after wudu',
        bodyAr:
            'قل بعد الفراغ: أشهد أن لا إله إلا الله وحده لا شريك له، وأشهد أن '
            'محمداً عبده ورسوله. ومن قالها بعد أن يُسبغ وضوءه فُتحت له أبواب '
            'الجنة الثمانية.',
        bodyEn:
            'When you finish, say: I bear witness that there is no god but '
            'Allah alone, with no partner, and that Muhammad is His servant and '
            'messenger. Whoever says it after a complete wudu has the eight '
            'gates of Paradise opened to him.',
        sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٢٠.',
        sourceEn: 'Source: Al-Fiqh Al-Muyassar, p. 40.',
      ),
    ],
  );
}
