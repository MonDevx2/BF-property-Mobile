import 'package:bfproperty/core/l10n/app_localizations.dart';
import 'package:bfproperty/models/property_model.dart';
import 'package:bfproperty/models/user_model.dart';
import 'package:bfproperty/widgets/review_status_notice.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';

Widget _notice(Map<String, dynamic> json) => MaterialApp(
      locale: const Locale('th'),
      supportedLocales: const [Locale('en'), Locale('th'), Locale('zh')],
      localizationsDelegates: const [
        AppLocalizations.delegate,
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      home: Scaffold(body: ReviewStatusNotice(property: PropertyModel.fromJson(json))),
    );

void main() {
  test('a listing from an older API counts as live', () {
    final listing = PropertyModel.fromJson(const {'id': 'p1'});
    expect(listing.isPendingReview, isFalse);
    expect(listing.needsChanges, isFalse);
  });

  test('copyWith keeps the review result', () {
    final listing = PropertyModel.fromJson(
      const {'id': 'p1', 'review_status': 'rejected', 'review_note': 'เพิ่มรูปหน้าบ้าน'},
    ).copyWith(status: 2);
    expect(listing.needsChanges, isTrue);
    expect(listing.reviewNote, 'เพิ่มรูปหน้าบ้าน');
  });

  test('only agents, agency owners and admins get agent tools', () {
    bool isAgent(String role) => UserModel.fromJson({'id': 'u1', 'role': role}).isAgent;
    expect(['agent', 'agency_owner', 'admin'].every(isAgent), isTrue);
    expect(['user', 'moderator'].any(isAgent), isFalse);
  });

  testWidgets('the owner sees what to fix on a listing that was sent back', (tester) async {
    await tester.pumpWidget(
      _notice({'id': 'p1', 'review_status': 'rejected', 'review_note': 'เพิ่มรูปหน้าบ้าน'}),
    );
    await tester.pumpAndSettle();
    expect(find.text('ต้องแก้ไข'), findsOneWidget);
    expect(find.text('สิ่งที่ต้องแก้: เพิ่มรูปหน้าบ้าน'), findsOneWidget);
  });

  testWidgets('a listing waiting for review says so and a live one shows nothing', (tester) async {
    await tester.pumpWidget(_notice({'id': 'p1', 'review_status': 'pending'}));
    await tester.pumpAndSettle();
    expect(find.text('รอตรวจสอบ'), findsOneWidget);

    await tester.pumpWidget(_notice({'id': 'p1', 'review_status': 'approved'}));
    await tester.pumpAndSettle();
    expect(find.byType(Text), findsNothing);
  });
}
