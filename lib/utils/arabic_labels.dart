/// The app is Arabic only. A few places still carry a prayer name as the
/// English word the storage and the home widget use as a key, so the label
/// they draw comes from here rather than from a language switch.
const Map<String, String> _prayerNamesAr = <String, String>{
  'fajr': 'الفجر',
  'sunrise': 'الشروق',
  'dhuhr': 'الظهر',
  'asr': 'العصر',
  'maghrib': 'المغرب',
  'isha': 'العشاء',
  'sunset': 'الغروب',
};

/// The Arabic label for a prayer name stored as its English key. A name this
/// list does not know is returned unchanged rather than dropped.
String arabicPrayerName(String name) =>
    _prayerNamesAr[name.toLowerCase()] ?? name;
