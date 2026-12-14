import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:badminton_club_manager/main.dart';

void main() {
  testWidgets('BadmintonClubApp renders home page', (WidgetTester tester) async {
    SharedPreferences.setMockInitialValues({});
    await tester.pumpWidget(const BadmintonClubApp());
    await tester.pump();

    expect(find.text('Badminton Club Manager'), findsOneWidget);
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
