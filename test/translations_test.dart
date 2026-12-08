import 'package:as_foundation_app/data/translations_ui.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('plain texts and texts with numbers, dates and parts are translated', () {
    expect(uiWord('ta', 'Home'), 'முகப்பு');
    expect(uiWord('kn', '12 members'), '12 ಸದಸ್ಯರು');
    expect(uiWord('ml', 'Day 3 of 28'), 'ദിവസം 3 / 28');
    expect(uiWord('ta', 'Monday, 7 December'), 'திங்கள், 7 டிசம்பர்');
    expect(uiWord('ta', '4 weeks  ·  Beginner'), '4 வாரங்கள்  ·  தொடக்க நிலை');
    expect(uiWord('ta', 'Good morning Priya'), 'காலை வணக்கம் Priya');
  });

  test('English and unknown texts are left alone', () {
    expect(uiWord('en', 'Home'), isNull);
    expect(uiWord('ta', 'see you at the park'), isNull);
    expect(uiWord('ta', 'many members'), isNull);
  });
}
