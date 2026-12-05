import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:uniscout_app/main.dart';

http.Client _createFakeBackendClient() {
  final sampleBootstrap = {
    'ok': true,
    'connected': true,
    'database': 'uniscout_db',
    'accounts': [
      {
        'account_id': 'ACC-1001',
        'email': 'admin@uniscout.edu.my',
        'role': 'admin',
        'account_status': 'A',
      },
      {
        'account_id': 'ACC-1004',
        'email': '083370@putra.unisza.edu.my',
        'role': 'participant',
        'account_status': 'A',
        'participant_id': 'PRT-1001',
        'participant_code': '083370',
        'participant_name': 'Muhammad Adam Haris bin Jusoh',
        'faculty': 'Faculty of Informatics and Computing',
        'program': 'Bachelor of Computer Science (Software Development)',
        'academic_year': 3,
      },
    ],
    'participants': [
      {
        'participant_id': 'PRT-1001',
        'account_id': 'ACC-1004',
        'participant_code': '083370',
        'full_name': 'Muhammad Adam Haris bin Jusoh',
        'faculty': 'Faculty of Informatics and Computing',
        'program': 'Bachelor of Computer Science (Software Development)',
        'academic_year': 3,
        'phone_no': '012-3456789',
      },
    ],
    'organizations': [
      {
        'organization_id': 'ORG-1002',
        'org_name': 'Computer Science Society (CSS)',
        'org_type': 'Club',
        'description': 'Student tech club',
        'contact_email': 'css@uniscout.edu.my',
        'verification_status': 'A',
      },
    ],
    'organizers': [
      {
        'organizer_id': 'OGN-1001',
        'account_id': 'ACC-1002',
        'organization_id': 'ORG-1002',
        'full_name': 'Ts. Dr. Nurul Hidayah',
        'org_name': 'Computer Science Society (CSS)',
        'verification_status': 'A',
      },
    ],
    'categories': [
      {'category_id': 'CAT-1001', 'category_name': 'Workshop'},
    ],
    'events': [
      {
        'event_id': 'EVT-2026-001',
        'organizer_id': 'OGN-1001',
        'category_id': 'CAT-1001',
        'category_name': 'Workshop',
        'organizer_name': 'Ts. Dr. Nurul Hidayah',
        'org_name': 'Computer Science Society (CSS)',
        'title': 'Full-Stack Web Engineering Workshop',
        'description': 'Hands-on web engineering workshop.',
        'event_mode': 'Physical',
        'location': 'Software Lab 3',
        'start_datetime': '2026-11-15 09:00:00',
        'end_datetime': '2026-11-15 17:00:00',
        'reg_deadline': '2026-11-12 23:59:59',
        'capacity': 50,
        'registered_count': 1,
        'eligibility_criteria': 'All students',
        'event_status': 'A',
      },
    ],
    'registrations': [
      {
        'registration_id': 'REG-2026-0001',
        'participant_id': 'PRT-1001',
        'event_id': 'EVT-2026-001',
        'reg_datetime': '2026-10-15 14:20:00',
        'reg_status': 'R',
        'event_title': 'Full-Stack Web Engineering Workshop',
        'start_datetime': '2026-11-15 09:00:00',
        'location': 'Software Lab 3',
        'event_mode': 'Physical',
        'category_name': 'Workshop',
        'participant_name': 'Muhammad Adam Haris bin Jusoh',
        'participant_code': '083370',
      },
    ],
    'bookmarks': [],
    'interests': [
      {
        'interest_id': 'INT-1001',
        'participant_id': 'PRT-1001',
        'category_id': 'CAT-1001',
        'category_name': 'Workshop',
        'interest_tag': 'Web Development',
      },
    ],
    'skills': [
      {
        'skill_id': 'SKL-1001',
        'participant_id': 'PRT-1001',
        'skill_name': 'Flutter & Dart',
        'proficiency_level': 'Advanced',
      },
    ],
    'notifications': [],
  };

  return MockClient((request) async {
    final action = request.url.queryParameters['action'];
    if (action == 'health') {
      return http.Response(
        jsonEncode({'ok': true, 'connected': true, 'database': 'uniscout_db'}),
        200,
      );
    }
    if (action == 'login') {
      final body = jsonDecode(request.body) as Map<String, dynamic>;
      if (body['email'] == '083370@putra.unisza.edu.my' &&
          body['password'] == 'Password@123') {
        return http.Response(
          jsonEncode({
            'ok': true,
            'user': (sampleBootstrap['accounts'] as List)[1],
          }),
          200,
        );
      }
      if (body['email'] == 'admin@uniscout.edu.my' &&
          body['password'] == 'Password@123') {
        return http.Response(
          jsonEncode({
            'ok': true,
            'user': (sampleBootstrap['accounts'] as List)[0],
          }),
          200,
        );
      }
      return http.Response(
        jsonEncode({'ok': false, 'message': 'Invalid email or password.'}),
        401,
      );
    }
    if (action == 'bootstrap') {
      return http.Response(jsonEncode(sampleBootstrap), 200);
    }
    return http.Response(jsonEncode({'ok': false, 'message': 'Unknown'}), 404);
  });
}

void main() {
  testWidgets('Auth screen has no demo mode and signs in against live API',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      UniScoutApp(httpClient: _createFakeBackendClient()),
    );
    await tester.pumpAndSettle();

    // Verify demo & manual server settings UI are completely removed
    expect(find.text('UniScout'), findsOneWidget);
    expect(find.text('Server Settings'), findsNothing);
    expect(find.text('Demo Mode'), findsNothing);
    expect(find.text('Quick Demo Login'), findsNothing);
    expect(find.text('Participant (Adam)'), findsNothing);

    // Sign in with real credentials
    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), '083370@putra.unisza.edu.my');
    await tester.enterText(textFields.at(1), 'Password@123');
    await tester.tap(find.text('SIGN IN'));
    await tester.pumpAndSettle();

    // Verify Participant navigation shell loads with live data
    expect(find.text('Explore'), findsOneWidget);
    expect(find.text('Events'), findsOneWidget);
    expect(find.text('Map'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Full-Stack Web Engineering Workshop'), findsOneWidget);

    // Navigate to Profile tab and verify live skills & interests
    await tester.tap(find.text('Profile'));
    await tester.pumpAndSettle();
    expect(find.text('Verified Skills'), findsOneWidget);
    expect(find.text('Interest'), findsOneWidget);
    expect(find.text('Flutter & Dart [Advanced]'), findsOneWidget);
  });

  testWidgets('Admin sign in shows Approvals, Analytics, Management, Profile',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      UniScoutApp(httpClient: _createFakeBackendClient()),
    );
    await tester.pumpAndSettle();

    final textFields = find.byType(TextField);
    await tester.enterText(textFields.at(0), 'admin@uniscout.edu.my');
    await tester.enterText(textFields.at(1), 'Password@123');
    await tester.tap(find.text('SIGN IN'));
    await tester.pumpAndSettle();

    expect(find.text('Approvals'), findsOneWidget);
    expect(find.text('Analytics'), findsOneWidget);
    expect(find.text('Management'), findsOneWidget);
    expect(find.text('Profile'), findsOneWidget);
    expect(find.text('Role: Participant'), findsNothing);
  });
}
