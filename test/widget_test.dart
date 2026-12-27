import 'package:ai_video_editor/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FrameFlow Studio renders projects, creation modes, and tabs',
      (WidgetTester tester) async {
    await tester.pumpWidget(const FrameFlowApp());
    await tester.pump();

    expect(find.text('First Reel'), findsOneWidget);
    expect(find.text('Sample'), findsOneWidget);
    expect(find.text('Images'), findsOneWidget);
    expect(find.text('Prompt'), findsOneWidget);
    expect(find.text('Create'), findsAtLeastNWidgets(1));
    expect(find.text('Captions'), findsOneWidget);
    expect(find.text('Effects'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Upload Sample Video'), findsOneWidget);

    // Switch to Images mode
    await tester.tap(find.text('Images'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('Pick Photos to Animate'), findsOneWidget);

    // Switch to Prompt-only mode
    await tester.tap(find.text('Prompt'));
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('DESCRIBE YOUR VIDEO'), findsOneWidget);
  });
}
