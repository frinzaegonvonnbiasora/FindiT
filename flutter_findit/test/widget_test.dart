import 'package:find_it/data/notifiers.dart';
import 'package:find_it/models/item_model.dart';
import 'package:find_it/models/user_model.dart';
import 'package:find_it/screens/item_detail_screen.dart';
import 'package:find_it/services/auth_service.dart';
import 'package:find_it/services/database_service.dart';
import 'package:find_it/views/pages/profile_page.dart';
import 'package:find_it/widgets/campus_item_image.dart';
import 'package:find_it/widgets/custom_card_widget.dart';
import 'package:find_it/widgets/nav_bar_widget.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';

class _TestAuthService extends AuthService {
  UserModel _profile = UserModel(
    uid: 'uid_test_123456',
    fullName: 'Maya Lin',
    email: 'maya.lin@campus.edu',
    studentOrStaffId: 'STU-2026-001',
    department: 'Computer Science',
    contactPhone: '+63 917 555 0100',
    messengerHandle: '@maya.lin',
    discordHandle: 'mayalin#0420',
    createdAt: DateTime(2026, 11, 22),
  );

  @override
  UserModel? get currentUserProfile => _profile;

  @override
  Future<void> updateUserProfile({
    required String fullName,
    required String studentOrStaffId,
    required String department,
    String contactPhone = '',
    String messengerHandle = '',
    String discordHandle = '',
  }) async {
    _profile = _profile.copyWith(
      fullName: fullName,
      studentOrStaffId: studentOrStaffId,
      department: department,
      contactPhone: contactPhone,
      messengerHandle: messengerHandle,
      discordHandle: discordHandle,
    );
    notifyListeners();
  }
}

void main() {
  // Valid 1x1 transparent PNG encoded as base64
  const samplePngBase64 =
      'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAQAAAC1HAwCAAAAC0lEQVR42mNkYAAAAAYAAjCB0C8AAAAASUVORK5CYII=';

  testWidgets('CampusItemImage renders fallback when imageUrl is empty',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CampusItemImage(
            imageUrl: '',
            fallback: Text('NO_IMAGE_FALLBACK'),
          ),
        ),
      ),
    );

    expect(find.text('NO_IMAGE_FALLBACK'), findsOneWidget);
    expect(find.byType(Image), findsNothing);
  });

  testWidgets('CampusItemImage renders Image.memory for base64 Data URIs',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CampusItemImage(
            imageUrl: 'data:image/png;base64,$samplePngBase64',
            fallback: Text('NO_IMAGE_FALLBACK'),
          ),
        ),
      ),
    );

    expect(find.byType(Image), findsOneWidget);
    expect(find.text('NO_IMAGE_FALLBACK'), findsNothing);
  });

  testWidgets('CampusItemImage renders fallback for invalid Data URI',
      (WidgetTester tester) async {
    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          body: CampusItemImage(
            imageUrl: 'data:image/png;base64,!!!invalid!!!',
            fallback: Text('NO_IMAGE_FALLBACK'),
          ),
        ),
      ),
    );

    expect(find.text('NO_IMAGE_FALLBACK'), findsOneWidget);
  });

  testWidgets('ItemDetailScreen Reach Out opens multi-channel Reach Out sheet',
      (WidgetTester tester) async {
    final now = DateTime(2026, 11, 22, 12, 0);
    final item = ItemModel(
      id: 'itm_test_1',
      title: 'Space Black MacBook Pro',
      description: 'Found near Main Campus lounge.',
      type: ItemType.found,
      category: ItemCategories.electronics,
      location: 'Main Campus',
      dateLostOrFound: now,
      imageUrl: '',
      contactInfo: 'alex@university.edu',
      reportedByUserId: 'usr_1',
      reporterName: 'Alex Rivera',
      status: ItemStatus.found,
      createdAt: now,
      updatedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: ItemDetailScreen(item: item),
      ),
    );

    await tester.ensureVisible(find.text('Reach Out'));
    await tester.tap(find.text('Reach Out'));
    await tester.pumpAndSettle();

    expect(find.text('Gmail'), findsOneWidget);
    expect(find.text('Messenger'), findsOneWidget);
    expect(find.text('Contact No.'), findsOneWidget);
    expect(find.text('Discord'), findsOneWidget);
    expect(find.text('Share Link (Open Site / App)'), findsNothing);
    expect(find.text('Copy Link'), findsNothing);
    expect(find.text('Copy Full Invite'), findsNothing);
    expect(find.text('No phone number provided by poster'), findsOneWidget);
    expect(find.text('Open Messenger'), findsOneWidget);
    expect(find.text('Message on Messenger'), findsOneWidget);
    expect(find.text('Open Discord'), findsOneWidget);
    expect(find.text('Email Poster'), findsOneWidget);
    expect(find.text('Copy Contact Info'), findsOneWidget);
  });

  test('ItemStatus lifecycle transition rules enforce guardrails', () {
    expect(ItemStatus.initialStatusFor(ItemType.lost), ItemStatus.lost);
    expect(ItemStatus.initialStatusFor(ItemType.found), ItemStatus.found);

    // Standard progression from LOST
    expect(
      ItemStatus.lost
          .evaluateTransitionTo(ItemStatus.found, reportType: ItemType.lost)
          .isAllowed,
      isTrue,
    );
    expect(
      ItemStatus.found
          .evaluateTransitionTo(ItemStatus.claimed, reportType: ItemType.found)
          .isAllowed,
      isTrue,
    );
    expect(
      ItemStatus.claimed
          .evaluateTransitionTo(ItemStatus.returned, reportType: ItemType.found)
          .isAllowed,
      isTrue,
    );

    // Allowed step-back from CLAIMED -> FOUND
    expect(
      ItemStatus.claimed
          .evaluateTransitionTo(ItemStatus.found, reportType: ItemType.lost)
          .isAllowed,
      isTrue,
    );

    // Blocked direct reset CLAIMED -> LOST
    expect(
      ItemStatus.claimed
          .evaluateTransitionTo(ItemStatus.lost, reportType: ItemType.lost)
          .isBlocked,
      isTrue,
    );

    // FOUND -> LOST blocked for Found reports, confirmation required for Lost reports
    expect(
      ItemStatus.found
          .evaluateTransitionTo(ItemStatus.lost, reportType: ItemType.found)
          .isBlocked,
      isTrue,
    );
    expect(
      ItemStatus.found
          .evaluateTransitionTo(ItemStatus.lost, reportType: ItemType.lost)
          .isRequiresConfirmation,
      isTrue,
    );

    // RETURNED protects against accidental resets without explicit reopen
    expect(
      ItemStatus.returned
          .evaluateTransitionTo(ItemStatus.claimed, reportType: ItemType.lost)
          .isRequiresConfirmation,
      isTrue,
    );
    expect(
      ItemStatus.returned
          .evaluateTransitionTo(ItemStatus.lost, reportType: ItemType.found)
          .isBlocked,
      isTrue,
    );
  });

  test('DatabaseService updateItemStatus & updateItemDetails enforce lifecycle guards',
      () async {
    // Production DatabaseService starts clean with zero hardcoded demo seeds
    expect(DatabaseService().currentItemsOrNull, isEmpty);

    final now = DateTime(2026, 11, 22, 12, 0);
    final db = DatabaseService(
      seedItems: [
        ItemModel(
          id: 'itm_macbook_pro_101',
          title: 'MacBook Pro 14"',
          description: 'Lost near lobby',
          type: ItemType.lost,
          category: ItemCategories.electronics,
          location: 'Main Campus',
          dateLostOrFound: now,
          imageUrl: '',
          contactInfo: 'owner@campus.edu',
          reportedByUserId: 'usr_1',
          reporterName: 'Owner One',
          status: ItemStatus.lost,
          createdAt: now,
          updatedAt: now,
        ),
        ItemModel(
          id: 'itm_car_keys_103',
          title: 'Dorm Keys',
          description: 'Found at security desk',
          type: ItemType.found,
          category: ItemCategories.keys,
          location: 'Main Campus',
          dateLostOrFound: now,
          imageUrl: '',
          contactInfo: 'finder@campus.edu',
          reportedByUserId: 'usr_2',
          reporterName: 'Finder Two',
          status: ItemStatus.claimed,
          createdAt: now,
          updatedAt: now,
        ),
        ItemModel(
          id: 'itm_hydroflask_105',
          title: 'Water Bottle',
          description: 'Returned water bottle',
          type: ItemType.lost,
          category: ItemCategories.others,
          location: 'E Building',
          dateLostOrFound: now,
          imageUrl: '',
          contactInfo: 'owner@campus.edu',
          reportedByUserId: 'usr_1',
          reporterName: 'Owner One',
          status: ItemStatus.returned,
          createdAt: now,
          updatedAt: now,
        ),
      ],
    );

    // Sample itm_car_keys_103 starts as CLAIMED (type: found)
    await expectLater(
      db.updateItemStatus(
        itemId: 'itm_car_keys_103',
        newStatus: ItemStatus.lost,
      ),
      throwsStateError,
    );

    // Step back CLAIMED -> FOUND succeeds
    await db.updateItemStatus(
      itemId: 'itm_car_keys_103',
      newStatus: ItemStatus.found,
    );
    final steppedBack =
        db.currentItemsOrNull!.firstWhere((i) => i.id == 'itm_car_keys_103');
    expect(steppedBack.status, ItemStatus.found);

    // Sample itm_hydroflask_105 starts as RETURNED; unconfirmed reopen or edit throws
    await expectLater(
      db.updateItemStatus(
        itemId: 'itm_hydroflask_105',
        newStatus: ItemStatus.claimed,
      ),
      throwsStateError,
    );
    final returnedItem =
        db.currentItemsOrNull!.firstWhere((i) => i.id == 'itm_hydroflask_105');
    await expectLater(
      db.updateItemDetails(returnedItem.copyWith(title: 'Changed Title')),
      throwsStateError,
    );

    // Explicit forceReopen succeeds
    await db.updateItemStatus(
      itemId: 'itm_hydroflask_105',
      newStatus: ItemStatus.claimed,
      forceReopen: true,
    );
    final reopened =
        db.currentItemsOrNull!.firstWhere((i) => i.id == 'itm_hydroflask_105');
    expect(reopened.status, ItemStatus.claimed);
    expect(reopened.claimedAt, isNotNull);

    // Automated domain actions: markItemFound -> initiateItemClaim -> confirmItemReturned -> reopenReport
    await db.markItemFound('itm_macbook_pro_101');
    expect(
      db.getItemById('itm_macbook_pro_101')!.status,
      ItemStatus.found,
    );
    await db.initiateItemClaim('itm_macbook_pro_101');
    expect(
      db.getItemById('itm_macbook_pro_101')!.status,
      ItemStatus.claimed,
    );
    await db.releaseClaimToFound('itm_macbook_pro_101');
    expect(
      db.getItemById('itm_macbook_pro_101')!.status,
      ItemStatus.found,
    );
    await db.confirmItemReturned('itm_macbook_pro_101');
    expect(
      db.getItemById('itm_macbook_pro_101')!.status,
      ItemStatus.returned,
    );
    await db.reopenReport('itm_macbook_pro_101');
    expect(
      db.getItemById('itm_macbook_pro_101')!.status,
      ItemStatus.claimed,
    );
  });

  testWidgets(
      'ItemDetailScreen & CustomCardWidget render without overflow on 360px mobile width',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final now = DateTime(2026, 11, 22, 14, 0);
    final item = ItemModel(
      id: 'itm_mobile_1',
      title: 'Infinix Hot 40 Pro Black Smartphone with Cracked Protector',
      description: 'Found near Main Campus Security Desk.',
      type: ItemType.found,
      category: ItemCategories.electronics,
      location: 'Main Campus · Central Security Desk',
      dateLostOrFound: now,
      imageUrl: '',
      contactInfo: 'student@campus.edu',
      reportedByUserId: 'usr_1',
      reporterName: 'Alex Rivera',
      status: ItemStatus.claimed,
      createdAt: now,
      updatedAt: now,
      foundAt: now,
      claimedAt: now,
    );

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: CustomCardWidget(
            item: item,
            onTap: () {},
          ),
        ),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('View Details'), findsOneWidget);

    await tester.pumpWidget(
      MaterialApp(
        home: ItemDetailScreen(item: item),
      ),
    );
    expect(tester.takeException(), isNull);
    expect(find.text('Found Nov 22'), findsOneWidget);
    expect(find.text('Claimed Nov 22'), findsOneWidget);
    expect(find.text('Recovery & Handover Coordination'), findsOneWidget);
  });

  testWidgets('NavBarWidget switches selectedPageNotifier across all 4 mobile tabs',
      (WidgetTester tester) async {
    selectedPageNotifier.value = 0;
    addTearDown(() => selectedPageNotifier.value = 0);

    await tester.pumpWidget(
      const MaterialApp(
        home: Scaffold(
          bottomNavigationBar: NavBarWidget(),
        ),
      ),
    );

    expect(find.text('Feed'), findsOneWidget);
    expect(find.text('Report'), findsOneWidget);
    expect(find.text('Activity'), findsOneWidget);
    expect(find.text('Campus'), findsOneWidget);

    await tester.tap(find.text('Activity'));
    await tester.pump();
    expect(selectedPageNotifier.value, 2);

    await tester.tap(find.text('Report'));
    await tester.pump();
    expect(selectedPageNotifier.value, 1);

    await tester.tap(find.text('Campus'));
    await tester.pump();
    expect(selectedPageNotifier.value, 3);

    await tester.tap(find.text('Feed'));
    await tester.pump();
    expect(selectedPageNotifier.value, 0);
  });

  testWidgets(
      'ProfilePage supports optional reach-out fields, tap-to-copy IDs, validation, and 360px layout',
      (WidgetTester tester) async {
    await tester.binding.setSurfaceSize(const Size(360, 780));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    final testAuth = _TestAuthService();
    final db = DatabaseService();

    final serialized = testAuth.currentUserProfile!.toMap();
    final restored = UserModel.fromMap(serialized);
    expect(restored.contactPhone, '+63 917 555 0100');
    expect(restored.messengerHandle, '@maya.lin');
    expect(restored.discordHandle, 'mayalin#0420');

    await tester.pumpWidget(
      MultiProvider(
        providers: [
          ChangeNotifierProvider<AuthService>.value(value: testAuth),
          Provider<DatabaseService>.value(value: db),
        ],
        child: const MaterialApp(
          home: ProfilePage(),
        ),
      ),
    );
    await tester.pump();
    expect(tester.takeException(), isNull);

    // Tap-to-copy Student/Staff ID
    await tester.tap(find.text('ID: STU-2026-001'));
    await tester.pumpAndSettle();
    expect(find.text('Student / Staff ID copied: STU-2026-001'), findsOneWidget);

    // Tap-to-copy UID
    await tester.tap(find.text('UID: uid_test_123456'));
    await tester.pumpAndSettle();
    expect(find.text('Account UID copied to clipboard.'), findsOneWidget);

    // Clear SnackBar so it doesn't obscure buttons at the bottom during scroll/tap checks
    ScaffoldMessenger.of(tester.element(find.byType(Scaffold))).clearSnackBars();
    await tester.pumpAndSettle();

    // Empty Full Name fails validation
    final fullNameField = find.byType(TextFormField).first;
    await tester.ensureVisible(fullNameField);
    await tester.pumpAndSettle();
    await tester.enterText(fullNameField, '');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    final updateButton = find.byType(FilledButton);
    await tester.ensureVisible(updateButton);
    await tester.pumpAndSettle();
    await tester.tap(updateButton);
    await tester.pump();
    expect(find.text('Please enter your full name.'), findsOneWidget);

    // Restore Full Name & update optional Discord handle
    await tester.ensureVisible(fullNameField);
    await tester.pumpAndSettle();
    await tester.enterText(fullNameField, 'Maya Lin-Cruz');
    final discordField = find.widgetWithText(TextFormField, 'mayalin#0420');
    await tester.ensureVisible(discordField);
    await tester.pumpAndSettle();
    await tester.enterText(discordField, 'mayac#1234');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pumpAndSettle();

    await tester.ensureVisible(updateButton);
    await tester.pumpAndSettle();
    await tester.tap(updateButton);
    await tester.pumpAndSettle();

    expect(testAuth.currentUserProfile!.fullName, 'Maya Lin-Cruz');
    expect(testAuth.currentUserProfile!.discordHandle, 'mayac#1234');
    expect(
      find.text('Campus profile updated successfully in Cloud Firestore.'),
      findsOneWidget,
    );
  });
}
