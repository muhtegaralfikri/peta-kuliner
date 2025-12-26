import 'package:flutter_test/flutter_test.dart';

import 'package:frontend/main.dart';

void main() {
  testWidgets('App loads correctly', (WidgetTester tester) async {
    await tester.pumpWidget(const PetaKulinerApp());

    expect(find.text('Peta Kuliner'), findsOneWidget);
  });
}
