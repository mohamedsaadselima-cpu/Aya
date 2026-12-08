import 'package:flutter_test/flutter_test.dart';

import 'package:aya_app/services/api_service.dart';

void main() {
  setUp(ApiService.debugResetBundledTafsirCache);
  tearDown(ApiService.debugResetBundledTafsirCache);

  test('the bundled tafsir cache stays inside its budget after three editions',
      () {
    // The sizes are the real ones: the decoded JSON string of each bundled
    // edition, in characters.
    ApiService.debugPutBundledTafsir('en.ibnkathir', 8600000);
    ApiService.debugPutBundledTafsir('ar.saddi', 1500000);
    ApiService.debugPutBundledTafsir('ar.jalalayn', 1000000);

    expect(ApiService.bundledTafsirCacheChars,
        lessThanOrEqualTo(ApiService.bundledTafsirCacheBudget),
        reason: 'the decoded editions must never exceed the budget');
    expect(ApiService.bundledTafsirCacheEditions, lessThanOrEqualTo(2),
        reason: 'the three bundled editions total more than the budget, so a '
            'count of three is what the budget exists to prevent');
  });

  test('one large edition is kept and the next large one evicts it', () {
    ApiService.debugPutBundledTafsir('en.ibnkathir', 8600000);
    expect(ApiService.bundledTafsirCacheEditions, 1);
    ApiService.debugPutBundledTafsir('en.ibnkathir', 8600000);
    expect(ApiService.bundledTafsirCacheEditions, 1,
        reason: 'the same edition twice is still one entry');
    expect(ApiService.bundledTafsirCacheChars,
        lessThanOrEqualTo(ApiService.bundledTafsirCacheBudget));
  });

  test('an edition bigger than the whole budget is not cached', () {
    ApiService.debugPutBundledTafsir('huge', ApiService.bundledTafsirCacheBudget + 1);
    expect(ApiService.bundledTafsirCacheEditions, 0);
    expect(ApiService.bundledTafsirCacheChars, 0);
  });
}
