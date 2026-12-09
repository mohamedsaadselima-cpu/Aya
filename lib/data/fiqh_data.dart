import '../models/fiqh_model.dart';

class FiqhData {
  static const List<FiqhCategory> categories = [
    FiqhCategory(
      id: 'taharah',
      titleAr: 'الطهارة',
      titleEn: 'Purification',
      descriptionAr: 'أحكام الوضوء، الغسل، التيمم، والمسح على الخفين',
      descriptionEn: 'Rulings of Wudu, Ghusl, Tayammum, and wiping over socks',
      iconName: 'water_drop',
    ),
    FiqhCategory(
      id: 'salah',
      titleAr: 'الصلاة',
      titleEn: 'Prayer (Salah)',
      descriptionAr: 'شروط الصلاة، أركانها، واجباتها، سجود السهو، وصلاة المسافر والجنازة',
      descriptionEn: 'Conditions, pillars, obligations, Sujood as-Sahw, traveler and funeral prayer',
      iconName: 'mosque',
    ),
    FiqhCategory(
      id: 'sawm',
      titleAr: 'الصيام',
      titleEn: 'Fasting (Sawm)',
      descriptionAr: 'مفطرات الصيام، الأعذار المبيحة للفطر، وصيام التطوع',
      descriptionEn: 'Nullifiers of fast, valid exemptions, and voluntary fasting',
      iconName: 'nights_stay',
    ),
    FiqhCategory(
      id: 'zakah',
      titleAr: 'الزكاة والصدقات',
      titleEn: 'Zakah & Charity',
      descriptionAr: 'نصاب الذهب والفضة، زكاة المال، زكاة الفطر، ومصارف الزكاة',
      descriptionEn: 'Nisab thresholds, cash and gold Zakah, Zakat al-Fitr, and recipients',
      iconName: 'volunteer_activism',
    ),
    FiqhCategory(
      id: 'hajj',
      titleAr: 'الحج والعمرة',
      titleEn: 'Hajj & Umrah',
      descriptionAr: 'صفة العمرة، أركان الحج وواجباته، ومحظورات الإحرام',
      descriptionEn: 'Step-by-step Umrah, pillars and duties of Hajj, and Ihram prohibitions',
      iconName: 'explore',
    ),
  ];

  static const List<FiqhTopic> topics = [
    // ==========================================
    // 1. TAHARAH (PURIFICATION)
    // ==========================================
    FiqhTopic(
      id: 'wudu_rulings',
      categoryId: 'taharah',
      titleAr: 'صفة الوضوء وأركانه وسننه',
      titleEn: 'Method, Pillars, and Sunan of Wudu',
      summaryAr: 'شرح عملي مفصل لكيفية الوضوء الصحيحة مع بيان فروضه وسننه وما ينقضه',
      summaryEn: 'Comprehensive practical guide to valid Wudu, its obligatory pillars, sunan, and nullifiers',
      readTimeMinutes: 5,
      keywords: ['وضوء', 'طهور', 'فروض', 'سنن', 'نواقض', 'wudu', 'ablution', 'pillars', 'nullifiers'],
      sections: [
        FiqhSection(
          titleAr: 'أركان (فروض) الوضوء الستة',
          titleEn: 'The Six Obligatory Pillars of Wudu',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨-١٩.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 18-19.',
          contentAr: 'هذا ترتيب الشافعية والحنابلة، وهم يعدّون النية شرطاً والترتيب والموالاة ركنين، وأما الحنفية ففروض الوضوء عندهم أربعة: الوجه واليدان والرأس والرجلان، والنية والترتيب والموالاة سنن عندهم. وإذا تُرك واحد من الأركان بطل الوضوء وجبت إعادته:',
          contentEn: 'This is the Shafi\'i and Hanbali arrangement, in which the intention is a condition and order and continuity are pillars. The Hanafis count four obligatory acts only (face, arms, head, feet); intention, order and continuity are sunnah with them. Omitting any pillar invalidates the Wudu:',
          bulletPointsAr: [
            'غسل الوجه كاملاً: ومنه المضمضة والاستنشاق، وحده من منابت شعر الرأس إلى أسفل اللحية طولاً، ومن الأذن إلى الأذن عرضاً.',
            'غسل اليدين مع المرفقين: والبدء من أطراف الأصابع حتى يشمل المرفق كاملاً.',
            'مسح الرأس كله: ومنه الأذنان، بأن يبل يديه ويمر بهما من مقدم الرأس إلى قفاه ثم يردهما إلى الموضع الذي بدأ منه.',
            'غسل الرجلين مع الكعبين: والكعبان هما العظمان الناتئان عند مفصل الساق والقدم.',
            'الترتيب: غسل الأعضاء على ترتيب الآية: الوجه، ثم اليدان، ثم الرأس، ثم الرجلان.',
            'الموالاة: أن يكون غسل العضو عقب الذي قبله مباشرة بدون تأخير.',
          ],
          bulletPointsEn: [
            'Washing the entire face: Including rinsing the mouth (Madmadah) and sniffing water into the nose (Istinshaq), from forehead hairline to chin and ear to ear.',
            'Washing both arms including elbows: Starting from fingertips up to and including the elbows.',
            'Wiping the entire head: Including the ears, with wet hands from forehead to nape and returning.',
            'Washing both feet including ankles: Ensuring the protruding ankle bones are fully covered.',
            'Order (Tartib): washing the limbs in the order of the verse: face, then arms, then head, then feet.',
            'Continuity (Muwalat): washing each limb immediately after the one before it, without delay.',
          ],
        ),
        FiqhSection(
          titleAr: 'سنن ومستحبات الوضوء',
          titleEn: 'Sunan and Recommended Acts of Wudu',
          contentAr: 'أفعال يُثاب فاعلها ولا يبطل الوضوء بتركها، اقتداءً بسنة النبي ﷺ:',
          contentEn: 'Recommended acts following the Prophet ﷺ that increase reward but do not invalidate Wudu if omitted:',
          bulletPointsAr: [
            'التسمية في أوله: قول «بسم الله».',
            'استعمال السواك عند المضمضة.',
            'غسل الكفين ثلاثاً في أول الوضوء قبل إدخالهما الإناء.',
            'المبالغة في المضمضة والاستنشاق لغير الصائم.',
            'تخليل اللحية الكثيفة بالماء وتخليل أصابع اليدين والرجلين.',
            'تقديم الميامن على المياسر (البدء باليمين).',
            'الغسل ثلاثاً ثلاثاً (والواجب مرة واحدة تعم العضو).',
            'الدعاء بعد الفراغ منه: «أشهد أن لا إله إلا الله وحده لا شريك له وأشهد أن محمداً عبده ورسوله، اللهم اجعلني من التوابين واجعلني من المتطهرين».',
          ],
          bulletPointsEn: [
            'Saying "Bismillah" at the beginning.',
            'Using the Siwak (tooth-stick) during mouth rinsing.',
            'Washing hands up to wrists 3 times at the beginning.',
            'Exaggerating in rinsing mouth and nose (unless fasting).',
            'Combing through a thick beard with wet fingers and running water between fingers and toes.',
            'Starting with the right side before the left.',
            'Washing each limb three times (one complete wash is obligatory; three is optimal sunnah).',
            'Supplication after finishing: "Ashhadu alla ilaha illallah wahdahu la sharika lah..."',
          ],
        ),
        FiqhSection(
          titleAr: 'نواقض الوضوء',
          titleEn: 'Nullifiers of Wudu',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٢١-٢٢.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 21-22.',
          contentAr: 'الأمور التي إذا حدثت بعد الطهارة بطل الوضوء ووجب تجديده للصلاة، وهي ستة على ترتيب الحنابلة:',
          contentEn: 'Actions or events that invalidate Wudu and require repeating ablution before prayer. These six are the Hanbali arrangement:',
          bulletPointsAr: [
            'الخارج من السبيلين: بول، غائط، ريح، مذي، أو ودي.',
            'خروج النجاسة من بقية البدن: فإن كان بولاً أو غائطاً نقض مطلقاً، وإن كان غيرهما كالدم والقيء فإن كثر فالأولى أن يتوضأ منه، وإن قل فلا ينقض.',
            'زوال العقل أو تغطيته: بنوم مستغرق عميق لا يشعر فيه النائم بنفسه، أو بإغماء أو سكر أو جنون (أما النوم اليسير فلا ينقض).',
            'أكل لحم الإبل (الجزور): لثبوت الحديث الصحيح في الأمر بالوضوء منه.',
            'مس فرج الآدمي بلا حائل: لقول النبي ﷺ: «من مسّ فرجه فليتوضأ».',
            'الردة عن الإسلام: لقوله تعالى: ﴿وَمَنْ يَكْفُرْ بِالْإِيمَانِ فَقَدْ حَبِطَ عَمَلُهُ﴾، وكل ما أوجب الغسل أوجب الوضوء غير الموت.',
          ],
          bulletPointsEn: [
            'Anything emitted from the two paths: Urine, stool, passing gas, Madhy (pre-seminal fluid), or Wady.',
            'Impurity leaving elsewhere on the body: urine or stool breaks it in any case; blood, vomit and the like call for renewing wudu when copious, and a small amount does not break it.',
            'Loss or coverage of consciousness: Deep sleep where one loses awareness of passing wind, fainting, intoxication, or anaesthesia (light dozing does not break wudu).',
            'Eating camel meat: Due to the explicit authentic command of the Prophet ﷺ.',
            'Touching a person\'s private parts without a barrier: the Prophet ﷺ said, «Whoever touches his private part, let him perform wudu».',
            'Apostasy from Islam: the verse says whoever rejects faith, his work has come to nothing; and whatever obliges a full bath obliges wudu too, except death.',
          ],
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'quran',
          textAr: 'يَا أَيُّهَا الَّذِينَ آمَنُوا إِذَا قُمْتُمْ إِلَى الصَّلَاةِ فَاغْسِلُوا وُجُوهَكُمْ وَأَيْدِيَكُمْ إِلَى الْمَرَافِقِ وَامْسَحُوا بِرُءُوسِكُمْ وَأَرْجُلَكُمْ إِلَى الْكَعْبَيْنِ',
          textEn: 'O you who believe! When you rise to prayer, wash your faces and your hands to the elbows, wipe your heads, and wash your feet to the ankles. (Al-Ma\'idah: 6)',
          reference: 'سورة المائدة: 6',
        ),
        FiqhEvidence(
          type: 'hadith',
          textAr: '«لا تُقْبَلُ صَلاةُ مَن أَحْدَثَ حتى يَتَوَضَّأَ»',
          textEn: '"The prayer of none of you will be accepted if he relieves himself, until he performs ablution."',
          reference: 'صحيح البخاري ومسلم',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'هل خروج الدم من الجرح ينقض الوضوء؟',
          questionEn: 'Does bleeding from a wound invalidate Wudu?',
          answerAr: 'الدم والقيح ونحوهما من الخارج من غير السبيلين: إن كان يسيراً فلا ينقض الوضوء بالاتفاق، وإن كان كثيراً فاحشاً فالأولى أن يتوضأ منه عملاً بالأحوط.',
          answerEn: 'Blood, pus and the like from elsewhere than the two passages: a small amount does not break Wudu by agreement, and when it is copious, renewing Wudu is the better course, taking the safer way.',
        ),
        FiqhFaq(
          questionAr: 'شككت هل أحدثت أم لا بعد الوضوء، فماذا أفعل؟',
          questionEn: 'What if I doubt whether I passed wind or broke Wudu?',
          answerAr: 'اليقين لا يزول بالشك؛ فإذا كنت متيقناً من الطهارة وشككت في الحدث فأنت طاهر، عملاً بحديث النبي ﷺ: «لا ينصرف حتى يسمع صوتاً أو يجد ريحاً».',
          answerEn: 'Certainty is not overruled by doubt. If you were certain of being pure, remain on that certainty unless you hear a sound or detect an odor.',
        ),
      ],
    ),

    FiqhTopic(
      id: 'wiping_socks',
      categoryId: 'taharah',
      titleAr: 'المسح على الخفين والجوربين',
      titleEn: 'Wiping Over Socks and Leather Footwear',
      summaryAr: 'شروط المسح، مدته للمقيم والمسافر، وكيفيته الصحيحة وما يبطله',
      summaryEn: 'Rules, conditions, duration limits for residents and travelers, and nullifiers of wiping over socks',
      readTimeMinutes: 4,
      keywords: ['مسح', 'خفين', 'جوربين', 'شراب', 'طهارة', 'wiping', 'socks', 'khuff', 'duration'],
      sections: [
        FiqhSection(
          titleAr: 'شروط صحة المسح',
          titleEn: 'Conditions for Valid Wiping',
          contentAr: 'يجوز المسح على الخفين (الجلد) والجوربين (القماش والقطن الساتر) بالشروط الآتية:',
          contentEn: 'Wiping over leather slippers (Khuffayn) or thick modern socks (Jawrabayn) is permissible with these criteria:',
          bulletPointsAr: [
            'أن يُلبسا على طهارة مائية كاملة: أي بعد إتمام وضوء كامل غُسلت فيه القدمان.',
            'أن يكونا طاهرين خاليين من النجاسة.',
            'أن يكونا ساترين لمحل الفرض (يغطيان الكعبين والقدم كاملاً).',
            'أن يكون المسح في الحدث الأصغر خاصة (أما في الجنابة وموجبات الغسل فلا يجزئ المسح بل يجب نزعهما وغسل القدمين).',
          ],
          bulletPointsEn: [
            'Putting them on after completing a full water ablution where feet were washed.',
            'The socks/footwear must be clean and free of filth.',
            'They must cover the obligatory area (covering the entire foot up to and including ankles).',
            'Wiping applies only to minor ritual impurity (Hadath Asghar); major impurity (Janabah/Ghusl) requires removing them.',
          ],
        ),
        FiqhSection(
          titleAr: 'مدة المسح',
          titleEn: 'Duration of Wiping',
          contentAr: 'في ابتداء المدة خلاف بين المذاهب: فمذهب الشافعية والحنابلة أن المدة تبتدئ من أول حدث بعد اللبس، وهو الذي في كتاب الفقه الميسر المرفق ص ٢٥-٢٦، ومذهب الحنفية أنها تبتدئ من أول مسحة بعد الحدث. فمن كان على مذهب الشافعية أو الحنابلة حسب المدة من وقت حدثه لا من وقت مسحه:',
          contentEn: 'The schools differ on where the count starts: the Shafi\'is and Hanbalis count from the first time you break wudu after putting them on (this is what the bundled Fiqh al-Muyassar says, p. 46), and the Hanafis count from the first wipe after that. If you follow the Shafi\'i or Hanbali school, count from the hadath, not from the wipe:',
          bulletPointsAr: [
            'للمقيم: يوم وليلة.',
            'للمسافر: ثلاثة أيام بلياليهن.',
            'إذا مسح وهو مقيم ثم سافر أتم مسح مسافر، وإذا مسح مسافراً ثم أقام أتم مسح مقيم إن بقي من مدته شيء.',
          ],
          bulletPointsEn: [
            'For a resident: one day and one night.',
            'For a traveler: three days and their nights.',
            'If a person wipes while resident then travels, he continues as a traveler; if he wiped as a traveler then settles, he completes the resident period if any of it remains.',
          ],
        ),
        FiqhSection(
          titleAr: 'كيفية المسح ومبطلاته',
          titleEn: 'How to Wipe and Its Nullifiers',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٢٥-٢٦.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 46.',
          contentAr: 'السنة أن يمسح أعلى الخف أو الجورب فقط ببل يديه بالماء وإمرارهما على ظاهر القدم من أطراف الأصابع إلى الساق:',
          contentEn: 'The sunnah is to wipe only the upper surface of the foot by running moist hands over the top of the sock:',
          bulletPointsAr: [
            'يمسح ظاهر (أعلى) الخف أو الجورب ولا يمسح أسفله ولا عقبه لقول علي رضي الله عنه: «لو كان الدين بالرأي لكان أسفل الخف أولى بالمسح من أعلاه».',
            'مبطلات المسح: انقضاء المدة، ونزع الخفين أو أحدهما، أو حدوث ما يوجب الغسل الأكبر.',
          ],
          bulletPointsEn: [
            'Wipe only the top surface, not underneath or behind the heel.',
            'Ali (RA) said: "If religion were based on opinion, the bottom of the footwear would be more worthy of wiping than the top, but I saw the Prophet ﷺ wipe over the top of his footwear."',
            'Nullifiers: expiry of the duration, taking off one or both socks, or occurrence of major ritual impurity (Janabah).',
          ],
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'hadith',
          textAr: '«جَعَلَ رَسولُ اللهِ ﷺ ثَلَاثَةَ أَيَّامٍ وَلَيَالِيَهُنَّ لِلْمُسَافِرِ، وَيَوْماً وَلَيْلَةً لِلْمُقِيمِ»',
          textEn: '"The Messenger of Allah ﷺ fixed the period of three days and nights for the traveler and one day and night for the resident (to wipe over footwear)."',
          reference: 'صحيح مسلم عن علي بن أبي طالب',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'لو خلعت الجورب بعد أن مسحت عليه وأنا على طهارة، هل يبطل وضوئي؟',
          questionEn: 'If I remove my socks after wiping while still in a state of purity, is my Wudu broken?',
          answerAr: 'خلع الخف أو الجورب يبطل المسح لا الوضوء، ونزع أحدهما كنزعهما في قول أكثر أهل العلم. فإذا خلعته بعد المسح فاغسل قدميك، ولا تمسح عليه مجدداً حتى تتوضأ وضوءاً كاملاً.',
          answerEn: 'Taking off the khuff or the sock voids the wiping, not the Wudu itself, and removing one of them is like removing both in the view of most scholars. Once you take it off after wiping, wash your feet; you may not wipe over it again until you make a complete wudu.',
        ),
      ],
    ),

    FiqhTopic(
      id: 'ghusl_rulings',
      categoryId: 'taharah',
      titleAr: 'أحكام الغسل وموجباته وكيفيته',
      titleEn: 'Rulings and Method of Ritual Bath (Ghusl)',
      summaryAr: 'الأسباب الموجبة للغسل، الغسل المجزئ والغسل الكامل، وأحكام الطهارة الكبرى',
      summaryEn: 'Causes requiring Ghusl, the sufficient minimal method vs complete sunnah method',
      readTimeMinutes: 4,
      keywords: ['غسل', 'جنابة', 'حيض', 'نفاس', 'طهارة كبرى', 'ghusl', 'janabah', 'purification'],
      sections: [
        FiqhSection(
          titleAr: 'موجبات الغسل (متى يجب الغسل؟)',
          titleEn: 'Causes Requiring Ghusl',
          contentAr: 'يجب الغسل الأكبر في الحالات التالية:',
          contentEn: 'Full ritual bath is obligatory upon the occurrence of:',
          bulletPointsAr: [
            'خروج المني بلذة في يقظة أو احتلام في نوم.',
            'الجماع والتقاء الختانين وإن لم يحصل إنزال لقوله ﷺ: «إذا جلس بين شعبها الأربع ثم جهدها فقد وجب الغسل».',
            'انقطاع دم الحيض والنفاس عند المرأة.',
            'دخول الكافر في الإسلام.',
            'الموت (تغسيل الميت المسلم فرض كفاية إلا الشهيد في المعركة).',
          ],
          bulletPointsEn: [
            'Emission of sexual fluid (Mani) with desire in waking or through a wet dream.',
            'Marital intercourse regardless of whether ejaculation occurred.',
            'Cessation of menstrual bleeding (Hayd) or post-natal bleeding (Nifas).',
            'Entering Islam for a new Muslim.',
            'Death (washing a deceased Muslim is a communal duty, except a martyr slain in battle).',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٢٨-٢٩.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 28-29.',
        ),
        FiqhSection(
          titleAr: 'كيفية الغسل: المجزئ والكامل',
          titleEn: 'How to Perform Ghusl: Minimal vs. Complete',
          contentAr: 'للغسل كيفيتان: كيفية مجزئة وكيفية كاملة مستحبة:',
          contentEn: 'Ghusl has two recognized forms: minimal (sufficient) and complete (sunnah):',
          bulletPointsAr: [
            'الغسل المجزئ (الواجب): النية، ثم تعميم البدن كله بالماء مرة واحدة مع المضمضة والاستنشاق وتخليل أصول الشعر حتى يصل الماء للبشرة.',
            'الغسل الكامل (المستحب): النية، غسل اليدين ثلاثاً، غسل الفرج وإزالة الأذى، الوضوء كاملاً كوضوء الصلاة، صب الماء على الرأس ثلاثاً مع تخليل أصول الشعر، ثم إفاضة الماء على سائر الجسد بالبدء بالشق الأيمن ثم الأيسر ودلك ما استطاع من بدنه.',
          ],
          bulletPointsEn: [
            'Sufficient (Minimal): Sincere intention, followed by washing the entire body once with water including mouth, nose, and wetting the roots of hair.',
            'Complete (Sunnah): Intention, washing hands 3 times, washing private parts, performing complete Wudu, pouring water 3 times over head rubbing hair roots, then washing entire body starting with right side then left.',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٢٩-٣١.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 29-31.',
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'quran',
          textAr: 'وَإِنْ كُنْتُمْ جُنُبًا فَاطَّهَّرُوا',
          textEn: 'And if you are in a state of janabah, then purify yourselves. (Al-Ma\'idah: 6)',
          reference: 'سورة المائدة: 6',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'هل يغني الغسل عن الوضوء إذا نوى الطهارتين؟',
          questionEn: 'Does Ghusl suffice for Wudu without performing ablution separately?',
          answerAr: 'نعم، الغسل من الجنابة يرفع الحدثين الأصغر والأكبر إذا نوى ذلك، ولا يشترط إعادة الوضوء بعده إلا إذا أحدث بناقض كالبول أو الريح أثناء أو بعد الغسل.',
          answerEn: 'Yes, Ghusl for major impurity lifts both major and minor impurities simultaneously if intended, provided one did not pass gas or urine during or after.',
        ),
      ],
    ),

    // ==========================================
    // 2. SALAH (PRAYER)
    // ==========================================
    FiqhTopic(
      id: 'salah_pillars',
      categoryId: 'salah',
      titleAr: 'شروط الصلاة وأركانها وواجباتها',
      titleEn: 'Conditions, Pillars, and Duties of Prayer',
      summaryAr: 'الفروق الدقيقة بين الشروط والأركان والواجبات، وما يسقط بالسهو وما يبطل الصلاة',
      summaryEn: 'Crucial distinctions between prayer conditions, pillars, and obligations, and how forgetfulness affects each',
      readTimeMinutes: 6,
      keywords: ['صلاة', 'أركان', 'واجبات', 'شروط', 'سجود السهو', 'salah', 'pillars', 'conditions', 'obligations'],
      sections: [
        FiqhSection(
          titleAr: 'شروط صحة الصلاة الـ 9',
          titleEn: 'The 9 Conditions of Valid Prayer',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٤٨-٥١.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 48-51.',
          contentAr: 'الشرط هو ما يجب تقديمه قبل الصلاة ويستمر معها، وبدونه لا تصح. وهذه التسعة ترتيب الحنابلة:',
          contentEn: 'Pre-requisites that must be fulfilled before entering prayer and maintained throughout. These nine are the Hanbali arrangement:',
          bulletPointsAr: [
            'الإسلام: فلا تصح من كافر.',
            'العقل: فلا تصح من مجنون؛ لعدم تكليفه.',
            'البلوغ: فلا تجب على الصبي حتى يبلغ، ويؤمر بها لسبع، ويُضرب عليها لعشر.',
            'دخول الوقت للصلاة المؤقتة: لقوله تعالى: ﴿إِنَّ الصَّلَاةَ كَانَتْ عَلَى الْمُؤْمِنِينَ كِتَابًا مَوْقُوتًا﴾.',
            'الطهارة من الحدثين مع القدرة (الأصغر بالوضوء والأكبر بالغسل).',
            'ستر العورة مع القدرة بشيء لا يصف البشرة (عورة الرجل من السرة إلى الركبة، والمرأة الحرة كلها عورة في الصلاة إلا وجهها وكفيها).',
            'اجتناب النجاسة في البدن والثوب ومكان الصلاة مع القدرة.',
            'استقبال القبلة مع القدرة (الكعبة المشرفة).',
            'النية: ومحلها القلب دون التلفظ بها، ولا تسقط بحال.',
          ],
          bulletPointsEn: [
            'Islam: it is not valid from a disbeliever.',
            'Reason: it is not valid from one who is insane, since he is not accountable.',
            'Puberty: it is not obligatory on a child until he reaches it; he is ordered to pray at seven and disciplined over it at ten.',
            'Entrance of the time for a prayer that has a fixed time.',
            'Purity from both minor and major ritual impurity, when able.',
            'Covering the Awrah with something non-transparent, when able (men: navel to knees; women: the whole body except face and hands).',
            'Avoiding impurity on the body, the clothes and the place of prayer, when able.',
            'Facing the Qiblah, when able.',
            'Intention in the heart, without pronouncing it; it is never waived.',
          ],
        ),
        FiqhSection(
          titleAr: 'أركان الصلاة الـ 14 (لا تسقط عمداً ولا سهواً)',
          titleEn: 'The 14 Pillars of Prayer (Never Waived)',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٥٢-٥٤.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 52-54.',
          contentAr: 'الركن جزء من الصلاة لا يسقط عمداً ولا سهواً ولا جهلاً؛ فإن تُرِك لم تصح الصلاة حتى يُؤتى به وبما بعده، ولا يقوم سجود السهو مقامه. وهذا العدد ترتيب الحنابلة، وأما الحنفية فالأركان عندهم ستة: القيام، وتكبيرة الإحرام، والقراءة، والركوع، والسجود، والقعدة الأخيرة:',
          contentEn: 'Core structural pillars that cannot be skipped, whether intentionally or by mistake. If one is missed the prayer is not valid until it and what follows it are performed; Sujood as-Sahw never stands in for a pillar. The count of fourteen is the Hanbali arrangement; the Hanafis count six.',
          bulletPointsAr: [
            'القيام في الفرض للقادر عليه.',
            'تكبيرة الإحرام (قول: الله أكبر في البداية).',
            'قراءة سورة الفاتحة في كل ركعة.',
            'الركوع، والرفع والاعتدال منه قائماً.',
            'السجود على الأعضاء السبعة (الجبهة مع الأنف، الكفان، الركبتان، وأطراف أصابع القدمين).',
            'الرفع من السجود والجلوس بين السجدتين.',
            'الطمأنينة في جميع الأركان.',
            'التشهد الأخير، والجلوس له.',
            'الصلاة على النبي ﷺ في التشهد الأخير.',
            'التسليم، والترتيب بين الأركان.',
          ],
          bulletPointsEn: [
            'Standing during obligatory prayers for those able.',
            'Takbirat al-Ihram (the opening "Allahu Akbar").',
            'Recitation of Surah Al-Fatihah in every rak\'ah.',
            'Ruku\' (bowing) and straightening upright from it.',
            'Sujood (prostration) upon 7 limbs (forehead with nose, two palms, two knees, and toes).',
            'Sitting upright between the two prostrations.',
            'Tranquillity (Tum\'anīnah) in all positions.',
            'The final Tashahhud and sitting for it.',
            'Sending blessings upon the Prophet ﷺ in the final Tashahhud.',
            'The Tasleem (salam) and maintaining proper sequence.',
          ],
        ),
        FiqhSection(
          titleAr: 'واجبات الصلاة الـ 8 (تُجبر بسجود السهو)',
          titleEn: 'The 8 Obligations of Prayer (Compensated by Sujood as-Sahw)',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٥٤-٥٥.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 54-55.',
          contentAr: 'الواجب ما يُثاب فاعله، وإذا تُرِك عمداً بطلت الصلاة، وإذا تُرِك سهواً أجزأ عنه سجود السهو:',
          contentEn: 'Acts required in prayer; intentional omission invalidates prayer, but accidental omission is compensated by Sujood as-Sahw:',
          bulletPointsAr: [
            'جميع التكبيرات غير تكبيرة الإحرام (تكبيرات الانتقال).',
            'قول: «سمع الله لمن حمده» للإمام والمنفرد عند الرفع من الركوع.',
            'قول: «ربنا ولك الحمد» للمأموم، ويسن للإمام والمنفرد الجمع بينهما وبين «سمع الله لمن حمده».',
            'قول: «سبحان ربي العظيم» مرة في الركوع (والزيادة إلى ثلاث سنة).',
            'قول: «سبحان ربي الأعلى» مرة في السجود.',
            'قول: «رب اغفر لي» بين السجدتين.',
            'التشهد الأول في الصلاة الثلاثية والرباعية.',
            'الجلوس للتشهد الأول.',
          ],
          bulletPointsEn: [
            'All transition Takbeers other than the opening Takbir.',
            'Saying "Sami\'a Allahu liman hamidah" when rising from Ruku\' (for imam and solo).',
            'Saying "Rabbana wa laka al-hamd": obligatory for the one following the imam, and a sunnah for the imam and the one praying alone to say it together with "Sami\'a Allahu liman hamidah".',
            'Saying "Subhana Rabbiya al-Azeem" once in Ruku\' (thrice is sunnah).',
            'Saying "Subhana Rabbiya al-A\'la" once in Sujood.',
            'Saying "Rabb ighfir li" between the two prostrations.',
            'The first Tashahhud in 3- and 4-rak\'ah prayers.',
            'Sitting for the first Tashahhud.',
          ],
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'hadith',
          textAr: '«صَلُّوا كما رَأَيْتُمُونِي أُصَلِّي»',
          textEn: '"Pray as you have seen me praying."',
          reference: 'صحيح البخاري عن مالك بن الحويرث',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'نسيت التشهد الأول وقمت للركعة الثالثة، ماذا أفعل؟',
          questionEn: 'I forgot the first Tashahhud and stood up for the 3rd rak\'ah. What should I do?',
          answerAr: 'إذا استتممت قائماً فلا ترجع، وتابع صلاتك واسجد سجدتي السهو قبل السلام؛ لأن النبي ﷺ نسي التشهد الأول وقام فلما قضى صلاته سجد سجدتين قبل أن يسلم.',
          answerEn: 'If you have stood up completely, do not sit back down. Continue your prayer and perform two prostrations of forgetfulness BEFORE the Tasleem.',
        ),
      ],
    ),

    FiqhTopic(
      id: 'sujood_sahw_guide',
      categoryId: 'salah',
      titleAr: 'دليل سجود السهو الشامل',
      titleEn: 'Comprehensive Guide to Sujood as-Sahw',
      summaryAr: 'أسبابه الثلاثة: الزيادة والنقص والشك، ومتى يسجد المصلي قبل السلام ومتى بعده',
      summaryEn: 'The three causes: Addition, Omission, and Doubt, and whether to prostrate before or after salam',
      readTimeMinutes: 5,
      keywords: ['سجود السهو', 'نسيان الصلاة', 'زيادة', 'نقصان', 'شك', 'sujood sahw', 'forgetfulness', 'doubt'],
      sections: [
        FiqhSection(
          titleAr: 'الحالات التي يسجد فيها قبل السلام',
          titleEn: 'Cases for Prostrating BEFORE the Salam',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٧٠-٧١.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 70-71.',
          contentAr: 'يُسجد سجدتا السهو قبل التسليم في حالتين رئيستين. والأحاديث وردت في الموضعين، وقال بعض المحققين: المصلي مخيَّر إن شاء سجد قبل السلام أو بعده، وقال الزهري: كان آخر الأمرين السجود قبل السلام.',
          contentEn: 'Prostrate twice before the final Tasleem in two primary cases. The reports came in both places: some investigators hold that the worshipper may prostrate before or after the salam, and al-Zuhri said the last of the two practices was before it.',
          bulletPointsAr: [
            'عند النقص: إذا ترك المصلي واجباً من واجبات الصلاة سهواً (مثل نسيان التشهد الأول، أو نسيان تسبيح الركوع أو السجود).',
            'عند الشك مع عدم الترجيح: إذا تردد المصلي هل صلى ثلاثاً أم أربعاً ولم يترجح عنده شيء، فإنه يبني على اليقين وهو الأقل (يعتبرها ثلاثاً ويأتي برابعة) ثم يسجد سجدتين قبل السلام.',
          ],
          bulletPointsEn: [
            'In case of Omission (Naqs): When an obligation is omitted accidentally (such as missing the first Tashahhud or transition tasbeeh).',
            'In case of Doubt without preference (Shakk): When uncertain whether one prayed 3 or 4 rak\'ahs with no prevailing conviction, build on certainty (the lower number, i.e., 3), complete the 4th, and prostrate before salam.',
          ],
        ),
        FiqhSection(
          titleAr: 'الحالات التي يسجد فيها بعد السلام',
          titleEn: 'Cases for Prostrating AFTER the Salam',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٧٠-٧١.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 70-71.',
          contentAr: 'يُسجد سجدتا السهو بعد التسليم ثم يُسلّم مرة ثانية في هذه الحالات:',
          contentEn: 'Prostrate twice after the final Tasleem, then make tasleem again, in these cases:',
          bulletPointsAr: [
            'عند الزيادة: إذا زاد ركوعاً أو سجوداً أو ركعة كاملة سهواً وتذكر بعد الفراغ منها، سجد سجدتين ثم سلَّم؛ وفي حديث ابن مسعود أن النبي ﷺ صلى خمساً ثم سجد سجدتين ثم سلَّم.',
            'عند الشك مع الترجيح والتحري: إذا شك المصلي وترجح عنده أحد الأمرين بغالب ظنه، بنى على ما ترجح وأتم صلاته وسلم، ثم سجد سجدتين بعد السلام وسلّم.',
            'إذا سلّم المصلي قبل إتمام صلاته ناسياً ثم تذكر بعد قليل: فإنه يُكمل ما بقي عليه ويسلّم، ثم يسجد سجدتين بعد السلام ويسلّم ثانية.',
          ],
          bulletPointsEn: [
            'In case of Addition (Ziyadah): If an extra bowing, prostration, or full rak\'ah was added accidentally and remembered after finishing it, he prostrates twice and then gives the salam, as in Ibn Mas\'ud\'s report of the Prophet praying five.',
            'In case of Doubt with a strong prevailing conviction: Build on the prevailing likelihood, complete prayer, make salam, then prostrate twice after salam and make salam again.',
            'If one made salam prematurely by mistake then remembered quickly: Complete the remaining rak\'ahs, make salam, then prostrate twice and make salam again.',
          ],
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'hadith',
          textAr: '«إِذَا شَكَّ أَحَدُكُمْ في صَلَاتِهِ، فَلَمْ يَدْرِ كَمْ صَلَّى ثَلَاثاً أَمْ أَرْبَعاً؟ فَلْيَطْرَحِ الشَّكَّ وَلْيَبْنِ علَى ما اسْتَيْقَنَ، ثُمَّ يَسْجُدُ سَجْدَتَيْنِ قَبْلَ أَنْ يُسَلِّمَ»',
          textEn: '"If any of you is in doubt during prayer and does not know whether he prayed three or four rak\'ahs, let him discard doubt and build upon what is certain, then prostrate twice before the salam."',
          reference: 'صحيح مسلم عن أبي سعيد الخدري',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'ماذا أقول في سجود السهو؟',
          questionEn: 'What do I recite during Sujood as-Sahw?',
          answerAr: 'يُقال فيه ما يُقال في سجود الصلاة المعتاد: «سبحان ربي الأعلى» ثلاثاً، ويدعو بما تيسر، ويكبّر عند الهويّ وعند الرفع.',
          answerEn: 'Recite exactly what is recited in standard prostration: "Subhana Rabbiya al-A\'la" three times, saying Takbeer when descending and rising.',
        ),
      ],
    ),

    FiqhTopic(
      id: 'traveler_prayer',
      categoryId: 'salah',
      titleAr: 'رخصة صلاة المسافر: القصر والجمع',
      titleEn: "Traveler's Prayer: Shortening and Combining",
      summaryAr: 'مسافة السفر، الصلوات التي تقصر، شروط الجمع بين الصلاتين، وأحكام الإقامة',
      summaryEn: 'Travel distance limits, which prayers are shortened, combining conditions, and stay durations',
      readTimeMinutes: 4,
      keywords: ['سفر', 'قصر', 'جمع', 'مسافر', 'رخصة', 'travel', 'qasr', 'jam', 'shortening', 'combining'],
      sections: [
        FiqhSection(
          titleAr: 'قصر الصلاة الرباعية',
          titleEn: 'Shortening Four-Rak\'ah Prayers (Qasr)',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ٨٩.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 89.',
          contentAr: 'قصر الصلاة سنة مؤكدة للمسافر في الصلاة الرباعية فقط:',
          contentEn: 'Shortening four-rak\'ah prayers to two rak\'ahs is an emphasized sunnah for the traveler:',
          bulletPointsAr: [
            'الصلوات التي تُقصر: الظهر، والعصر، والعشاء (تُصلى ركعتين بدلاً من أربع).',
            'الصلوات التي لا تُقصر إجماعاً: صلاة الفجر (ركعتان) وصلاة المغرب (ثلاث ركعات).',
            'مسافة القصر: ستة عشر فرسخاً تقريباً، وهي أربعة بُرد، وبالأميال ثمانية وأربعون ميلاً، وهو ما يقارب ثمانين كيلومتراً.',
            'يبدأ القصر بمجرد مغادرة حدود مدينته ومفارقة بنيانها، ولا يقصر وهو بعد في بيته.',
          ],
          bulletPointsEn: [
            'Prayers that are shortened: Dhuhr, Asr, and Isha (prayed as 2 rak\'ahs instead of 4).',
            'Prayers never shortened: Fajr (always 2) and Maghrib (always 3).',
            'Distance threshold: about sixteen farsakh, which is four barid, or forty-eight miles, close to eighty kilometres.',
            'Qasr begins only once you depart your town/city boundaries, not while still at home.',
          ],
        ),
        FiqhSection(
          titleAr: 'الجمع بين الصلاتين: تقديماً وتأخيراً',
          titleEn: 'Combining Prayers: Forward (Taqdim) or Delayed (Ta\'khir)',
          contentAr: 'يجوز للمسافر الجمع بين الظهر والعصر، وبين المغرب والعشاء في وقت إحداهما:',
          contentEn: 'Travelers may combine Dhuhr with Asr, and Maghrib with Isha, at the time of either prayer:',
          bulletPointsAr: [
            'جمع تقديم: صلاة الظهر والعصر معاً في وقت الظهر، أو صلاة المغرب والعشاء معاً في وقت المغرب.',
            'جمع تأخير: تأخير الظهر ليصليه مع العصر في وقت العصر، أو تأخير المغرب ليصليه مع العشاء في وقت العشاء.',
            'لا يجوز جمع الفجر مع غيره، ولا جمع العصر مع المغرب.',
            'يصلي كل صلاة بأذان وإقامتين (يقيم للأولى ثم يسلم ويقيم للثانية دون فاصل طويل).',
          ],
          bulletPointsEn: [
            'Jam\' Taqdim (Early): Praying Dhuhr + Asr during Dhuhr time, or Maghrib + Isha during Maghrib time.',
            'Jam\' Ta\'khir (Delayed): Delaying Dhuhr to pray with Asr in Asr time, or Maghrib with Isha in Isha time.',
            'Fajr is never combined with any prayer, and Asr is never combined with Maghrib.',
            'Perform each prayer separately with one Adhan and two separate Iqamahs without long delay between them.',
          ],
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'quran',
          textAr: 'وَإِذَا ضَرَبْتُمْ فِي الْأَرْضِ فَلَيْسَ عَلَيْكُمْ جُنَاحٌ أَنْ تَقْصُرُوا مِنَ الصَّلَاةِ',
          textEn: 'And when you travel throughout the land, there is no blame upon you for shortening the prayer. (An-Nisa: 101)',
          reference: 'سورة النساء: 101',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'إذا صليت مسافراً خلف إمام مقيم، هل أقصر؟',
          questionEn: 'If I am a traveler praying behind a resident imam, do I shorten?',
          answerAr: 'لا، إذا صلى المسافر مأموماً خلف إمام مقيم وجب عليه متابعته وإتمام أربع ركعات لقول ابن عباس رضي الله عنهما: «تلك سُنَّة أبي القاسم ﷺ».',
          answerEn: 'No. If a traveler prays behind a resident imam, he must follow the imam and pray the full four rak\'ahs; Ibn Abbas said of it, «That is the sunnah of Abu al-Qasim ﷺ».',
        ),
      ],
    ),

    FiqhTopic(
      id: 'janazah_guide',
      categoryId: 'salah',
      titleAr: 'صفة صلاة الجنازة وأدعيتها',
      titleEn: 'Funeral Prayer (Salat al-Janazah) & Supplications',
      summaryAr:
          'الترتيب الصحيح للتكبيرات الأربع، وما يقال في كل تكبيرة، والأدعية الثابتة، وموضع السلام',
      summaryEn:
          'The order of the four takbirs, what is said in each, the established duas, and where the taslim falls',
      readTimeMinutes: 5,
      keywords: ['جنازة', 'صلاة الجنازة', 'تكبيرات', 'دعاء الميت', 'janazah', 'funeral', 'takbeer'],
      sections: [
        FiqhSection(
          titleAr: 'كيفية صلاة الجنازة خطوة بخطوة',
          titleEn: 'Step-by-Step Method of Janazah Prayer',
          contentAr:
              'صلاة الجنازة فرض كفاية، تصلى قائماً، وليس فيها ركوع ولا سجود: أربع تكبيرات يفصل بينها بذكر، ثم تسليمة واحدة. والأربع ثابتة في حديث جابر أن النبي ﷺ صلى على النجاشي «فَكَبَّرَ أَرْبَعًا» (Al-Bukhari 1334)، وفي حديث أبي هريرة مثله (Muslim 951). وترتيب الذكر بين التكبيرات من حديث أبي أمامة: «السُّنَّةُ فِي الصَّلَاةِ عَلَى الْجَنَازَةِ أَنْ يَقْرَأَ فِي التَّكْبِيرَةِ الْأُولَى بِأُمِّ الْقُرْآنِ مُخَافَتَةً ثُمَّ يُكَبِّرَ ثَلَاثًا وَالتَّسْلِيمُ عِنْدَ الْآخِرَةِ» (An-Nasa\'i 1989، صححه دار السلام).',
          contentEn:
              'Salat al-Janazah is a communal obligation, prayed standing, with no bowing or prostration: four takbirs with a remembrance between them, then one taslim. The four are established by Jabir\'s report that the Prophet ﷺ prayed over the Negus and «said four takbirs» (Al-Bukhari 1334), and by Abu Hurayra\'s report of the same (Muslim 951). The order of what is said between them comes from Abu Umama: «The sunnah in the funeral prayer is to recite Umm al-Quran quietly in the first takbir, then say three takbirs, and the taslim at the last» (An-Nasa\'i 1989, graded Sahih by Darussalam).',
          bulletPointsAr: [
            'التكبيرة الأولى: تكبيرة الإحرام، ثم الفاتحة سراً. وقرأها ابن عباس على جنازة وقال: «لِيَعْلَمُوا أَنَّهَا سُنَّةٌ» (Al-Bukhari 1335).',
            'التكبيرة الثانية: ثم الصلاة على النبي ﷺ بالصلاة الإبراهيمية (Al-Bukhari 3370؛ Muslim 406). وموضعها بعد الثانية هو عمل المذاهب الأربعة، وليس فيه حديث صحيح صريح يحدد موضعها.',
            'التكبيرة الثالثة: ثم الدعاء للميت، وهو موضع الدعاء في الصلاة (Muslim 963، باب الدعاء للميت في الصلاة).',
            'التكبيرة الرابعة: ثم سكتة قصيرة يدعى فيها للميت وللمسلمين، ثم تسليمة واحدة عن اليمين (An-Nasa\'i 1989). والسكتة بعد الرابعة رواها ابن ماجه 1503 وفي إسنادها ضعف، فهي مستحبة عند كثير من أهل العلم وليست واجبة.',
          ],
          bulletPointsEn: [
            '1st takbir: the opening takbir, then al-Fatiha quietly. Ibn Abbas recited it over a funeral and said: «so that they know it is a sunnah» (Al-Bukhari 1335).',
            '2nd takbir: the Ibrahimiyya blessings on the Prophet (Al-Bukhari 3370; Muslim 406). Placing them after the second is the practice of the four schools; no explicit sahih hadith fixes that place.',
            '3rd takbir: the dua for the deceased, which is where the supplication belongs in this prayer (Muslim 963, the chapter on supplicating for the deceased in the prayer).',
            '4th takbir: a short pause with dua for the deceased and for the Muslims, then one taslim to the right (An-Nasa\'i 1989). The pause after the fourth is reported in Ibn Majah 1503 with a weak chain, so it is recommended with many scholars and not obligatory.',
          ],
        ),
        FiqhSection(
          titleAr: 'أدعية الجنازة المأثورة',
          titleEn: 'Established Supplications for the Deceased',
          contentAr:
              'ومن أجمع ما رواه الصحابة من دعائه ﷺ في التكبيرة الثالثة، وهو الذي حفظه عوف بن مالك:',
          contentEn:
              'One of the fullest supplications the Companions preserved from the Prophet ﷺ for the third takbir, as Auf b. Malik heard it:',
          bulletPointsAr: [
            '«اللَّهُمَّ اغْفِرْ لَهُ وَارْحَمْهُ، وَعَافِهِ وَاعْفُ عَنْهُ، وَأَكْرِمْ نُزُلَهُ، وَوَسِّعْ مُدْخَلَهُ، وَاغْسِلْهُ بِالْمَاءِ وَالثَّلْجِ وَالْبَرَدِ، وَنَقِّهِ مِنَ الْخَطَايَا كَمَا نَقَّيْتَ الثَّوْبَ الْأَبْيَضَ مِنَ الدَّنَسِ، وَأَبْدِلْهُ دَارًا خَيْرًا مِنْ دَارِهِ، وَأَهْلًا خَيْرًا مِنْ أَهْلِهِ، وَأَدْخِلْهُ الْجَنَّةَ، وَأَعِذْهُ مِنْ عَذَابِ الْقَبْرِ وَمِنْ عَذَابِ النَّارِ» (Muslim 963).',
            'وإذا كان الميت أنثى فالضمير مؤنث: «اغفر لها وارحمها وعافها واعف عنها...» وإلى آخر الدعاء نفسه، وهو دعاء واحد يغيّر فيه الضمير فقط (Muslim 963).',
            'ومن الثابت أيضاً: «اللَّهُمَّ اغْفِرْ لِحَيِّنَا وَمَيِّتِنَا، وَشَاهِدِنَا وَغَائِبِنَا، وَصَغِيرِنَا وَكَبِيرِنَا، وَذَكَرِنَا وَأُنْثَانَا» (Abu Dawud 3201، صححه الألباني؛ At-Tirmidhi 1024، صححه دار السلام).',
          ],
          bulletPointsEn: [
            '«O Allah, forgive him and have mercy on him, grant him peace and pardon him, honour his place and make his resting place wide; wash him with water, snow and hail; cleanse him of faults as a white garment is cleansed of dirt; give him a home better than his home and a family better than his family; admit him to the Garden and protect him from the torment of the grave and the torment of the Fire» (Muslim 963).',
            'For a woman the pronouns are feminine: «forgive her, have mercy on her, grant her peace and pardon her...» through the same dua (Muslim 963).',
            'Also established: «O Allah, forgive our living and our dead, those present and those absent, our young and our old, our males and our females» (Abu Dawud 3201, graded Sahih by al-Albani; At-Tirmidhi 1024, graded Sahih by Darussalam).',
          ],
        ),
        FiqhSection(
          titleAr: 'إذا كان الميت طفلاً',
          titleEn: 'If the Deceased Is a Child',
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١١٥-١١٦.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 115-116.',
          contentAr:
              'إذا مات طفل لم يبلغ: يُدعى له بالعصمة من عذاب القبر وبالشفاعة لوالديه، ويُقال: «اللهم اجعله سلفاً لوالديه، وفرطاً، وأجراً». وأثبت ما ورد في ذلك أثر أبي هريرة رضي الله عنه.',
          contentEn:
              'When a small child dies, the dua asks protection from the torment of the grave and intercession for his parents, and one says: «O Allah, make him a forerunner for his parents, a treasure kept for them, and a reward». The most firmly established text on this is the report from Abu Hurayra.',
          bulletPointsAr: [
            'أثر أبي هريرة رضي الله عنه: سمع سعيد بن المسيب يقول: «صَلَّيْتُ وَرَاءَ أَبِي هُرَيْرَةَ عَلَى صَبِيٍّ لَمْ يَعْمَلْ خَطِيئَةً قَطُّ، فَسَمِعْتُهُ يَقُولُ: اللَّهُمَّ أَعِذْهُ مِنْ عَذَابِ الْقَبْرِ» (الموطأ، كتاب الجنائز؛ وعبد الرزاق في المصنف 6814؛ والبيهقي في السنن الكبرى 6875). وهو موقوف على أبي هريرة، لا مرفوع إلى النبي ﷺ، وصحح إسناده شعيب الأرناؤوط في تخريج شرح السنة 5/357.',
            'ويزاد له: «اللهم اجعله فرطاً وذخراً لوالديه، وشفيعاً مجاباً، اللهم ثقل به موازينهما وأعظم به أجورهما، وألحقه بصالح المؤمنين، واجعله في كفالة إبراهيم، وقه برحمتك عذاب الجحيم» — ذكرها الفقهاء، ومنهم ابن قدامة في المغني 3/416، وهي صيغة جمعوها من معاني عدة آثار، وليست حديثاً مرفوعاً، فلا تنسب إلى النبي ﷺ.',
            'والصلاة على الطفل كالصلاة على غيره في التكبيرات الأربع، ويجوز أن يدعى له بالدعاء العام: «اللهم اغفر لحينا وميتنا، وشاهدنا وغائبنا، وصغيرنا وكبيرنا» (Abu Dawud 3201، صححه الألباني).',
          ],
          bulletPointsEn: [
            'The report from Abu Hurayra: Sa\'id b. al-Musayyab said, «I prayed behind Abu Hurayra over a child who had never committed a sin, and I heard him say: O Allah, protect him from the torment of the grave» (al-Muwatta, Book of Funerals; Abd al-Razzaq, al-Musannaf 6814; al-Bayhaqi, al-Sunan al-Kubra 6875). It is mawquf on Abu Hurayra, not raised to the Prophet ﷺ; Shu\'ayb al-Arna\'ut graded its chain sahih in Takhrij Sharh al-Sunna 5/357.',
            'Jurists added to it: «O Allah, make him a forerunner and a treasure for his parents, an answered intercessor; make him weigh heavily in their scales and magnify their reward; join him to the righteous believers; place him in the care of Ibrahim; save him by Your mercy from the torment of Hell» — mentioned by jurists including Ibn Qudamah, al-Mughni 3/416. It is a wording they assembled from the meanings of several reports, not a hadith from the Prophet ﷺ, so it is not attributed to him.',
            'The prayer over a child is like the prayer over anyone else in its four takbirs, and the general dua may be said for him: «O Allah, forgive our living and our dead, those present and those absent, our young and our old» (Abu Dawud 3201, graded Sahih by al-Albani).',
          ],
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'hadith',
          textAr: '«مَن صَلَّى علَى جَنَازَةٍ فَلَهُ قِيرَاطٌ، وَمَن تَبِعَهَا حتَّى تُدْفَنَ كانَ له قِيرَاطَانِ، أصْغَرُهُما مِثْلُ أُحُدٍ»',
          textEn: '"Whoever offers the funeral prayer receives one Qirat of reward, and whoever follows it until burial receives two Qirats, the smaller of which is like Mount Uhud."',
          reference: 'صحيح البخاري ومسلم',
        ),
        FiqhEvidence(
          type: 'hadith',
          textAr: '«أَنَّ النَّبِيَّ ﷺ صَلَّى عَلَى أَصْحَمَةَ النَّجَاشِيِّ فَكَبَّرَ أَرْبَعًا»',
          textEn: '"The Prophet ﷺ prayed over As-hama the Negus and said four takbirs."',
          reference: 'Al-Bukhari 1334؛ Muslim 951',
        ),
        FiqhEvidence(
          type: 'hadith',
          textAr: '«السُّنَّةُ فِي الصَّلَاةِ عَلَى الْجَنَازَةِ أَنْ يَقْرَأَ فِي التَّكْبِيرَةِ الْأُولَى بِأُمِّ الْقُرْآنِ مُخَافَتَةً ثُمَّ يُكَبِّرَ ثَلَاثًا وَالتَّسْلِيمُ عِنْدَ الْآخِرَةِ»',
          textEn: '"The sunnah in the funeral prayer is to recite Umm al-Quran quietly in the first takbir, then say three takbirs, and the taslim at the last."',
          reference: "An-Nasa'i 1989 (Sahih - Darussalam)",
        ),
      ],
      faqs: [],
    ),

    // ==========================================
    // 3. SAWM (FASTING)
    // ==========================================
    FiqhTopic(
      id: 'fasting_nullifiers',
      categoryId: 'sawm',
      titleAr: 'مفطرات الصيام المعاصرة وما لا يفسد الصوم',
      titleEn: 'Fasting Nullifiers & Contemporary Medical Issues',
      summaryAr: 'بيان المفطرات الحقيقية وحكم بخاخ الربو، قطرة العين والأذن، التحاليل والحقن',
      summaryEn: 'Core nullifiers, asthma inhalers, eye/ear drops, injections, blood tests, and tooth extraction',
      readTimeMinutes: 5,
      keywords: ['صيام', 'مفطرات', 'رمضان', 'بخاخ', 'حقن', 'قطرة', 'fasting', 'nullifiers', 'medical'],
      sections: [
        FiqhSection(
          titleAr: 'مفطرات الصيام المتفق عليها',
          titleEn: 'Agreed-Upon Nullifiers of Fasting',
          contentAr: 'يفسد الصوم إذا فعل المسلم أياً منها عالماً عامداً ذاكراً لصومه:',
          contentEn: 'The fast is invalidated if committed knowingly, intentionally, and remembering one\'s fast:',
          bulletPointsAr: [
            'الأكل والشرب عمداً (أما من أكل أو شرب ناسياً فصومه صحيح ويتم صومه لقوله ﷺ: «فإنما أطعمه الله وسقاه»).',
            'الجماع عمداً في نهار رمضان: وهو أعظم المفطرات إثماً ويوجب القضاء والكفارة المغلظة (عتق رقبة، فإن لم يجد فصيام شهرين متتابعين، فإن لم يستطع فإطعام 60 مسكيناً).',
            'إنزال المني عمداً بمباشرة أو استمناء.',
            'القيء عمداً (الاستقاءة)، أما من غلبه القيء دون قصد فلا شيء عليه.',
            'خروج دم الحيض أو النفاس عند المرأة.',
            'ما كان في معنى الأكل والشرب: كالإبر المغذية والمحاليل الوريدية التي تقوم مقام الطعام.',
          ],
          bulletPointsEn: [
            'Eating or drinking intentionally (eating/drinking forgetfully does NOT break fast).',
            'Marital intimacy during daylight hours: Requires making up the day and severe expiation (Kaffarah: fasting 2 consecutive months).',
            'Intentional ejaculation through contact.',
            'Vomiting intentionally (vomiting involuntarily does not break the fast).',
            'Onset of menstruation or post-natal bleeding.',
            'Nutritional intravenous drips providing nourishment substitute for food.',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٥٤-١٥٨.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 154-158.',
        ),
        FiqhSection(
          titleAr: 'المسائل الطبية المعاصرة التي لا تفطر',
          titleEn: 'Contemporary Medical Items that Do NOT Break Fast',
          contentAr: 'قرر مجمع الفقه الإسلامي الدولي أن الأمور الآتية لا تفسد الصوم لأنها ليست أكلاً ولا شرباً، كل منها بقراره:',
          contentEn: 'The International Islamic Fiqh Academy resolved that the following do NOT break the fast (neither food nor drink), each by its own resolution:',
          bulletPointsAr: [
            'قطرة العين، وقطرة الأذن، وغسول الأذن (ما لم يبتلع ما قد ينفذ للحلق) — قرار المجمع رقم 93 (10/1) لسنة 1997م.',
            'الحقن العلاجية العضلية أو الجلدية غير المغذية (مثل حقن الأنسولين وحقن البنسلين) — قرار رقم 93 (10/1) لسنة 1997م.',
            'استعمال معجون وفرشاة الأسنان والسواك مع الحذر من ابتلاع شيء — قرار رقم 93 (10/1) لسنة 1997م.',
            'بخاخ الربو المستعمل عن طريق الفم للتنفس — قرار رقم 219 (23/3) لسنة 2018م، وأما البخاخة الرئوية (النيبيولايزر) والكبسولات البودرة فمفطرة.',
            'سحب عينات الدم للتحليل المخبري — قرار رقم 219 (23/3) لسنة 2018م.',
            'حبة تحت اللسان التي تؤخذ لعلاج الذبحة الصدرية إذا تجنب ابتلاع ما تحلل منها.',
            'خلع الضرس وتنظيف الأسنان ما لم يبتلع دماً أو ماءً — قرار رقم 93 (10/1) لسنة 1997م، وهو في نص القرار: «حفر السن، أو قلع الضرس، أو تنظيف الأسنان».',
          ],
          bulletPointsEn: [
            'Eye drops, ear drops and ear wash (provided nothing reaches the throat and is swallowed) - Resolution 93 (10/1), 1997.',
            'Non-nutritive medical injections (intramuscular, subcutaneous, e.g. insulin) - Resolution 93 (10/1), 1997.',
            'Toothbrush, toothpaste, and Siwak (provided nothing is swallowed) - Resolution 93 (10/1), 1997.',
            'The metered-dose asthma inhaler used through the mouth - Resolution 219 (23/3), 2018. A nebulizer or dry-powder capsule does break the fast.',
            'Taking blood samples for lab tests - Resolution 219 (23/3), 2018.',
            'Nitroglycerin tablets dissolved under tongue for angina.',
            'Dental extraction and tooth cleaning without swallowing fluid - Resolution 93 (10/1), 1997 («drilling a tooth, extracting a tooth, cleaning the teeth»).',
          ],
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'hadith',
          textAr: '«مَن نَسِيَ وَهو صَائِمٌ، فأكَلَ أوْ شَرِبَ، فَلْيُتِمَّ صَوْمَهُ، فإنَّما أَطْعَمَهُ اللَّهُ وَسَقَاهُ»',
          textEn: '"Whoever forgets while fasting and eats or drinks, let him complete his fast, for Allah has fed him and given him drink."',
          reference: 'صحيح البخاري ومسلم عن أبي هريرة',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'ما حكم بلع الريق أو البلغم أثناء الصيام؟',
          questionEn: 'Does swallowing saliva or phlegm break the fast?',
          answerAr: 'بلع الريق المعتاد جائز إجماعاً ولا يفطر. أما البلغم فالأولى مجّه وبصقه متى وصل إلى الفم، لكن إن نزل دون قصد فلا يفسد الصوم.',
          answerEn: 'Swallowing normal saliva does not break the fast by scholarly consensus. Phlegm reaching the mouth should be spat out, but unintentional swallowing does not void fast.',
        ),
      ],
    ),

    // ==========================================
    // 4. ZAKAH & CHARITY
    // ==========================================
    FiqhTopic(
      id: 'zakah_guide',
      categoryId: 'zakah',
      titleAr: 'دليل الزكاة الشامل: النصاب والمقدار والمصارف',
      titleEn: 'Comprehensive Zakah Guide: Nisab, Rates, and Recipients',
      summaryAr: 'شروط وجوب الزكاة، نصاب الذهب والفضة والعملات النقدية، ومصارف الزكاة الثمانية',
      summaryEn: 'Conditions of obligation, gold & silver Nisab, cash calculations, and the 8 eligible recipient categories',
      readTimeMinutes: 5,
      keywords: ['زكاة', 'نصاب', 'ذهب', 'فضة', 'مصارف الزكاة', 'zakah', 'nisab', 'charity', 'wealth'],
      sections: [
        FiqhSection(
          titleAr: 'شروط وجوب زكاة المال',
          titleEn: 'Conditions for Obligatory Zakah',
          contentAr: 'تجب الزكاة في أموال المسلم إذا توافرت الشروط التالية:',
          contentEn: 'Zakah is mandatory upon a Muslim\'s wealth when the following conditions are met:',
          bulletPointsAr: [
            'بلوغ النصاب: وهو الحد الأدنى للمال الذي تجب فيه الزكاة.',
            'حولان الحول: مرور سنة قمرية كاملة (354 يوماً) على بقاء المال بالغاً النصاب.',
            'الملك التام: أن يكون المال مستقراً ومملوكاً لصاحبه يملك التصرف فيه.',
            'الفضل عن الحاجات الأصلية: كالطعام والملبس والمسكن والمركب وسداد الديون الحالة.',
          ],
          bulletPointsEn: [
            'Reaching Nisab: The minimum threshold of net wealth.',
            'Passage of one lunar year (Hawl / 354 days) while holding Nisab.',
            'Complete and unrestricted ownership of the asset.',
            'Surplus above essential living needs (housing, vehicle, basic sustenance, immediate debts).',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٢١-١٢٦.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 121-126.',
        ),
        FiqhSection(
          titleAr: 'نصاب الذهب والفضة والأموال النقدية ومقدار الزكاة',
          titleEn: 'Nisab of Gold, Silver, Cash & Zakah Rate',
          contentAr: 'المقدار الواجب إخراجه هو ربع العشر (2.5%):',
          contentEn: 'The obligatory rate to pay out is 2.5% (one fortieth):',
          bulletPointsAr: [
            'نصاب الذهب عيار 24: 85 غراماً من الذهب الخالص، وهو قول الجمهور.',
            'نصاب الذهب عيار 21: دار الإفتاء المصرية تقول 85 غراماً من عيار 21 (فتوى 11717 لسنة 1984 وفتوى 11653 لسنة 2007)، وقول الجمهور 97.14 غراماً من عيار 21، وهي 85 غراماً من عيار 24 معادلةً إلى عيار 21 (فتوى دار الإفتاء 21692 في 11 أغسطس 2024). والأرقام بالغرامات منشورة في صندوق الزكاة الإماراتي (zakatfund.gov.ae).',
            'ونصاب الفضة: 595 غراماً من الفضة الخالصة، ونصه في الكتاب: «خمس أواق»، ونصاب الذهب فيه: «عشرون مثقالاً من الذهب».',
            'نصاب الأوراق والعملات النقدية: يُقدّر بقيمة 85 غراماً من الذهب (أو 595 غراماً فضة)، فإذا ملك المسلم مبلغاً نقدياً يعادل قيمة هذا النصاب وحال عليه الحول وجبت فيه الزكاة بنسبة 2.5%.',
            'زكاة عروض التجارة: تقوّم البضائع المعروضة للبيع في نهاية الحول بقيمتها الحالية، وتضاف إلى السيولة النقدية وتخرج الزكاة بنسبة 2.5%.',
          ],
          bulletPointsEn: [
            'Gold Nisab at 24k: 85 grams of pure gold (the jumhur position).',
            'Gold Nisab at 21k: Dar al-Ifta al-Misriyyah gives 85 grams of 21k (fatwa 11717 of 1984 and 11653 of 2007); the jumhur position is 97.14 grams of 21k, the same 85 grams of 24k restated at 21k (Dar al-Ifta fatwa 21692, 11 August 2024). The gram figures are those published by the UAE Zakat Fund (zakatfund.gov.ae).',
            'Silver Nisab: 595 grams of pure silver. The book states it as «five awaq», and the gold Nisab as «twenty mithqals of gold».',
            'Cash & Currency Nisab: Equivalent value of 85g gold; if cash holdings reach or exceed this for one lunar year, 2.5% is due.',
            'Trade Merchandise: Goods for sale evaluated at current retail value at end of year, combined with cash, and 2.5% paid.',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٢٧-١٢٩.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 127-129.',
        ),
        FiqhSection(
          titleAr: 'مصارف الزكاة الثمانية',
          titleEn: 'The Eight Eligible Categories of Recipients',
          contentAr: 'حددهم الله تعالى حصرًا في سورة التوبة: ﴿إِنَّمَا الصَّدَقَاتُ لِلْفُقَرَاءِ وَالْمَسَاكِينِ...﴾:',
          contentEn: 'Explicitly restricted by Allah in Surah At-Tawbah (9:60):',
          bulletPointsAr: [
            'الفقراء: الذين لا يجدون شيئاً أو يجدون أقل من نصف كفايتهم.',
            'المساكين: الذين يجدون نصف كفايتهم أو أكثر ولكن لا تكفيهم.',
            'العاملون عليها: الجباة والموزعون للزكاة بتكليف رسمي.',
            'المؤلفة قلوبهم: الداخلون في الإسلام حديثاً لتثبيتهم أو من يُرجى إسلامه أو كف شره.',
            'في الرقاب: إعانة المكاتبين لفك رقابهم أو تحرير الأسرى المسلمين.',
            'الغارمون: المدينون العاجزون عن سداد ديونهم في غير معصية.',
            'في سبيل الله: الغزاة المجاهدون في سبيله، وهو قول المذاهب الأربعة؛ ولا يصح عندهم دفع الزكاة إلى جهة أو مشروع دعوي، لأن الزكاة تشترط تمليكها لآدمي معين.',
            'ابن السبيل: المسافر المنقطع عن بلده ونفد ماله.',
          ],
          bulletPointsEn: [
            'The Poor (Al-Fuqara): Those having no wealth or less than half basic sufficiency.',
            'The Needy (Al-Masakin): Those finding half or more of sufficiency, but still falling short.',
            'Zakah Administrators: Official collectors and distributors.',
            'Those with inclined hearts: New Muslims to strengthen them or to attract to Islam.',
            'Freeing captives/slaves.',
            'Debt-ridden (Al-Gharimun): Those unable to pay off legitimate debts.',
            'In the cause of Allah: those fighting in His path, as all four schools hold. The schools require the Zakah to be handed to an eligible person as his own property, so paying it to an organisation or a da\'wah project does not discharge it.',
            'Stranded travelers (Ibn As-Sabil) whose funds have run out.',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٤٤-١٤٧.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 144-147.',
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'quran',
          textAr: 'إِنَّمَا الصَّدَقَاتُ لِلْفُقَرَاءِ وَالْمَسَاكِينِ وَالْعَامِلِينَ عَلَيْهَا وَالْمُؤَلَّفَةِ قُلُوبُهُمْ وَفِي الرِّقَابِ وَالْغَارِمِينَ وَفِي سَبِيلِ اللَّهِ وَابْنِ السَّبِيلِ ۖ فَرِيضَةً مِّنَ اللَّهِ',
          textEn: 'Zakah expenditures are only for the poor and for the needy and for those employed to collect it and for bringing hearts together and for freeing captives and for those in debt and for the cause of Allah and for the traveler. (At-Tawbah: 60)',
          reference: 'سورة التوبة: 60',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'هل يجوز إعطاء الزكاة للوالدين أو الأبناء؟',
          questionEn: 'Can Zakah be given to parents or children?',
          answerAr: 'لا يجوز دفع الزكاة للأصول (كالوالدين والأجداد) ولا للفروع (كالأولاد والأحفاد) إذا كانت نفقتهم واجبة عليك، وتدفع لهم من مالك الخاص لا من الزكاة.',
          answerEn: 'No, Zakah cannot be given to direct ascendants (parents, grandparents) or direct descendants (children, grandchildren) whom you are obliged to support.',
        ),
      ],
    ),

    // ==========================================
    // 5. HAJJ & UMRAH
    // ==========================================
    FiqhTopic(
      id: 'umrah_guide',
      categoryId: 'hajj',
      titleAr: 'صفة العمرة خطوة بخطوة',
      titleEn: 'Step-by-Step Practical Guide to Umrah',
      summaryAr: 'أركان العمرة الثلاثة: الإحرام، الطواف، والسعي، مع التحلل وسنن كل ركن',
      summaryEn: 'The three pillars of Umrah: Ihram, Tawaf around the Kaaba, Sa\'i between Safa and Marwa, and exit',
      readTimeMinutes: 5,
      keywords: ['عمرة', 'إحرام', 'طواف', 'سعي', 'حلق', 'كعبة', 'umrah', 'tawaf', 'ihram', 'sai'],
      sections: [
        FiqhSection(
          titleAr: 'أركان العمرة الثلاثة',
          titleEn: 'The Three Pillars of Umrah',
          contentAr: 'تتكون العمرة من ثلاثة أركان لا تصح إلا بها، وواجب واحد للتحلل:',
          contentEn: 'Umrah comprises three essential pillars and one completion duty:',
          bulletPointsAr: [
            '1. الإحرام: وهو نية الدخول في النسك من الميقات المحدد شرعاً مع التلبية: «لبيك اللهم عمرة».',
            '2. الطواف بالبيت: سبعة أشواط كاملة حول الكعبة المشرفة بدءاً من الحجر الأسود وانتهاءً به.',
            '3. السعي بين الصفا والمروة: سبعة أشواط تبدأ بالصفا وتنتهي بالمروة.',
            'واجب التحلل: الحلق أو التقصير (الحلق أفضل للرجال، والمرأة تقص من أطراف شعرها قدر أنملة).',
          ],
          bulletPointsEn: [
            '1. Ihram: Intention to enter sacred state at designated Miqat chanting Talbiyah: "Labbayk Allahumma Umrah".',
            '2. Tawaf: Seven full circuits around the Ka\'bah starting and ending at the Black Stone.',
            '3. Sa\'i: Seven laps between Mount Safa and Mount Marwa, starting at Safa and ending at Marwa.',
            'Completion Duty: Shaving head (Halq) or trimming hair (Taqsir) for men; women cut a fingertip length from hair ends.',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٨٤-١٨٧.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 184-187.',
        ),
        FiqhSection(
          titleAr: 'محظورات الإحرام',
          titleEn: 'Prohibitions of Ihram',
          contentAr: 'ما يحرم على المحرم فعله بعد نية الإحرام:',
          contentEn: 'Actions forbidden after entering the state of Ihram:',
          bulletPointsAr: [
            'حلق شعر الرأس أو قصه أو إزالة شعر البدن.',
            'تقليم الأظافر.',
            'استعمال الطيب والعطور في البدن أو الثياب.',
            'تغطية الرأس بملاصق للرجل (كالعمامة أو الطاقية).',
            'لبس المخيط والمحيط للرجل (كالثوب والقميص والسراويل، ويجوز الإزار والرداء والنعلين وحزام النقود).',
            'عقد النكاح أو خطبة النساء أو الجماع ومقدماته.',
            'قتل صيد البر أو صيده.',
            'لبس النقاب والقفازين للمرأة (وتسدل على وجهها إذا مر بها الرجال الأجانب).',
          ],
          bulletPointsEn: [
            'Shaving, cutting, or removing body hair.',
            'Clipping fingernails or toenails.',
            'Applying scent, perfume, or scented soaps.',
            'Covering the head with form-fitting headwear for men (hats, turbans).',
            'Wearing tailored stitched clothing for men (shirts, trousers; unstitched waist-wrapper and upper sheet are worn).',
            'Contracting marriage or sexual intimacy.',
            'Hunting land game.',
            'Wearing face veils (Niqab) or gloves for women (lowering head-covering over face around non-mahrams is permitted).',
          ],
          sourceAr: 'المصدر: الفقه الميسر في ضوء الكتاب والسنة، ص ١٧٩-١٨٣.',
          sourceEn: 'Source: Al-Fiqh Al-Muyassar, pp. 179-183.',
        ),
      ],
      evidences: [
        FiqhEvidence(
          type: 'hadith',
          textAr: '«العُمْرَةُ إلى العُمْرَةِ كَفَّارَةٌ لِما بيْنَهُمَا، والحَجُّ المَبْرُورُ ليسَ له جَزَاءٌ إلَّا الجَنَّةُ»',
          textEn: '"An Umrah to an Umrah is an expiation for whatever was committed between them, and the accepted Hajj has no reward other than Paradise."',
          reference: 'صحيح البخاري ومسلم عن أبي هريرة',
        ),
      ],
      faqs: [
        FiqhFaq(
          questionAr: 'ماذا يقال بين الركن اليماني والحجر الأسود؟',
          questionEn: 'What is recited between the Yemeni Corner and the Black Stone during Tawaf?',
          answerAr: 'يستحب أن يقول: «رَبَّنَا آتِنَا فِي الدُّنْيَا حَسَنَةً وَفِي الآخِرَةِ حَسَنَةً وَقِنَا عَذَابَ النَّارِ».',
          answerEn: 'It is recommended to recite: "Rabbana atina fid-dunya hasanatan wa fil-akhirati hasanatan wa qina \'adhaban-nar" (2:201).',
        ),
      ],
    ),
  ];

  static FiqhCategory getCategory(String categoryId) {
    return categories.firstWhere(
      (c) => c.id == categoryId,
      orElse: () => categories.first,
    );
  }

  static List<FiqhTopic> getTopicsByCategory(String categoryId) {
    return topics.where((t) => t.categoryId == categoryId).toList();
  }

  static List<FiqhTopic> searchTopics(String query, bool isArabic) {
    if (query.trim().isEmpty) return topics;
    final q = query.trim().toLowerCase();
    return topics.where((topic) {
      final titleMatch = topic.getTitle(isArabic).toLowerCase().contains(q);
      final summaryMatch = topic.getSummary(isArabic).toLowerCase().contains(q);
      final keywordMatch = topic.keywords.any((k) => k.toLowerCase().contains(q));
      final sectionMatch = topic.sections.any((s) =>
          s.getTitle(isArabic).toLowerCase().contains(q) ||
          s.getContent(isArabic).toLowerCase().contains(q) ||
          s.getBulletPoints(isArabic).any((b) => b.toLowerCase().contains(q)));
      final faqMatch = topic.faqs.any((f) =>
          f.getQuestion(isArabic).toLowerCase().contains(q) ||
          f.getAnswer(isArabic).toLowerCase().contains(q));
      return titleMatch || summaryMatch || keywordMatch || sectionMatch || faqMatch;
    }).toList();
  }
}
