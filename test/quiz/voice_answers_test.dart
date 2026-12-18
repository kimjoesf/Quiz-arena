import 'package:flutter_test/flutter_test.dart';
import 'package:quiz_arena/domain/voice_parser.dart';

void main() {
  test('labels, ordinals and exact visible option text', () {
    const options = ['Mars', 'Venus', 'Jupiter', 'Saturn'];
    expect(VoiceParser.matchAnswer('A', options), 0);
    expect(VoiceParser.matchAnswer('option B.', options), 1);
    expect(VoiceParser.matchAnswer('the third answer', options), 2);
    expect(VoiceParser.matchAnswer('SATURN', options), 3);
    expect(VoiceParser.matchAnswer('option C', options, hidden: {2}), isNull);
    expect(VoiceParser.matchAnswer('maybe Mars or Venus', options), isNull);
    expect(VoiceParser.matchAnswer('A', ['x', 'A', 'y', 'z']), isNull);
  });
}
