import 'package:ai_video_editor/main.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  testWidgets('FrameFlow Studio renders hero and tabs', (WidgetTester tester) async {
    await tester.pumpWidget(const FrameFlowApp());
    await tester.pump();

    expect(find.text('FrameFlow'), findsOneWidget);
    expect(find.text('Create'), findsAtLeastNWidgets(1));
    expect(find.text('Captions'), findsOneWidget);
    expect(find.text('Effects'), findsOneWidget);
    expect(find.text('Generate'), findsOneWidget);
    expect(find.text('Upload Sample Video'), findsOneWidget);
  });
}
