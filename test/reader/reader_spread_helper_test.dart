import 'package:flutter_test/flutter_test.dart';
import 'package:projeto_leitor/app/theme/reading_themes.dart';
import 'package:projeto_leitor/features/reader/domain/reader_color_filter.dart';

void main() {
  test('computes single and double page spread counts and page pairs', () {
    expect(
      ReaderSpreadHelper.spreadCount(totalPages: 5, isDoublePage: false),
      equals(5),
    );
    expect(
      ReaderSpreadHelper.spreadCount(totalPages: 5, isDoublePage: true),
      equals(3),
    );

    expect(
      ReaderSpreadHelper.pagesForSpread(
        spreadIndex: 0,
        totalPages: 5,
        isDoublePage: true,
      ),
      equals([1, 2]),
    );
    expect(
      ReaderSpreadHelper.pagesForSpread(
        spreadIndex: 2,
        totalPages: 5,
        isDoublePage: true,
      ),
      equals([5]),
    );

    expect(
      ReaderSpreadHelper.spreadIndexForPage(
        pageNumber: 4,
        totalPages: 5,
        isDoublePage: true,
      ),
      equals(1),
    );
  });

  test('provides color filters and labels for all reading profiles', () {
    for (final profile in ReadingColorProfile.values) {
      expect(ReaderColorFilter.labelFor(profile), isNotEmpty);
      expect(ReaderColorFilter.forProfile(profile), isNotNull);
    }
  });
}
