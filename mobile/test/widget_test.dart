import 'package:flutter_test/flutter_test.dart';
import 'package:environmental_sound_classifier/main.dart';

void main() {
  testWidgets('application builds', (tester) async {
    await tester.pumpWidget(const EnvironmentalSoundClassifierApp());
    expect(find.text('Environmental Sound Classifier'), findsOneWidget);
  });
}
