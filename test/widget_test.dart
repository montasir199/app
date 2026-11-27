import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:kalima/main.dart';

void main() {
  testWidgets('loads the Arabic lesson catalogue', (tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const KalimaApp());
    await tester.pumpAndSettle();

    expect(find.text('تقدّمك في التعلّم'), findsOneWidget);
    expect(find.text('المستوى A1 · مبتدئ'), findsOneWidget);
    expect(find.text('التحيات والتعارف'), findsOneWidget);
  });
}
