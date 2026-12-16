import 'package:flutter_test/flutter_test.dart';
import 'package:environmental_sound_classifier/main.dart';

void main() {
  testWidgets('SONORA displays its home screen', (tester) async {
    await tester.pumpWidget(const SonoraApp());

    expect(find.text('sonora.'), findsOneWidget);
    expect(find.text('Every sound\ntells a story.'), findsOneWidget);
    expect(find.text('Start listening'), findsOneWidget);
  });
}
