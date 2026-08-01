import 'package:flutter_test/flutter_test.dart';
import 'package:eco_audit/main.dart';

void main() {
  testWidgets('App compiles and loads successfully', (WidgetTester tester) async {
    // Basic compilation check
    await tester.pumpWidget(const EcoAuditApp());
    expect(find.byType(EcoAuditApp), findsOneWidget);
  });
}
