import 'package:flutter_test/flutter_test.dart';
import 'package:cropsight/app.dart';

void main() {
  testWidgets('CropSight app starts', (WidgetTester tester) async {
    await tester.pumpWidget(const CropSightApp());
    expect(find.text('CropSight'), findsOneWidget);
  });
}
