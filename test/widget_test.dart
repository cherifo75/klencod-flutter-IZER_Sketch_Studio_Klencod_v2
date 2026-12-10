import 'package:flutter_test/flutter_test.dart';
import 'package:izer_sketch_studio/main.dart';

void main() {
  testWidgets('sketch studio renders title and tools', (tester) async {
    await tester.pumpWidget(const IzerSketchApp());
    expect(find.text('IZER Sketch Studio'), findsOneWidget);
    expect(find.text('قلم'), findsOneWidget);
    expect(find.text('ممحاة'), findsOneWidget);
    expect(find.text('حفظ'), findsOneWidget);
  });
}
