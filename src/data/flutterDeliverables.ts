import pubspecRaw from '../../flutter_findit/pubspec.yaml?raw';
import userModelRaw from '../../flutter_findit/lib/models/user_model.dart?raw';
import itemModelRaw from '../../flutter_findit/lib/models/item_model.dart?raw';
import authServiceRaw from '../../flutter_findit/lib/services/auth_service.dart?raw';
import databaseServiceRaw from '../../flutter_findit/lib/services/database_service.dart?raw';
import storageServiceRaw from '../../flutter_findit/lib/services/storage_service.dart?raw';
import loginScreenRaw from '../../flutter_findit/lib/screens/login_screen.dart?raw';
import registerScreenRaw from '../../flutter_findit/lib/screens/register_screen.dart?raw';
import homeScreenRaw from '../../flutter_findit/lib/screens/home_screen.dart?raw';
import reportItemScreenRaw from '../../flutter_findit/lib/screens/report_item_screen.dart?raw';
import itemDetailScreenRaw from '../../flutter_findit/lib/screens/item_detail_screen.dart?raw';
import myReportsScreenRaw from '../../flutter_findit/lib/screens/my_reports_screen.dart?raw';
import mainDartRaw from '../../flutter_findit/lib/main.dart?raw';
import firestoreRulesRaw from '../../firestore.rules?raw';
import firebaseBlueprintRaw from '../../firebase-blueprint.json?raw';

export interface DeliverableFile {
  id: string;
  path: string;
  title: string;
  layer: string;
  language: string;
  description: string;
  content: string;
}

export const FLUTTER_DELIVERABLES: DeliverableFile[] = [
  {
    id: 'pubspec',
    path: 'pubspec.yaml',
    title: 'pubspec.yaml',
    layer: '1. Configuration',
    language: 'yaml',
    description:
      'Flutter 3.x / Dart 3 dependencies including firebase_core, firebase_auth, cloud_firestore, firebase_storage, provider, and image_picker.',
    content: pubspecRaw,
  },
  {
    id: 'user_model',
    path: 'lib/models/user_model.dart',
    title: 'user_model.dart',
    layer: '2. Firestore Data Models',
    language: 'dart',
    description:
      'UserModel representing the `users` collection with strict `toMap()`, `fromFirestore()`, and `copyWith()` serialization.',
    content: userModelRaw,
  },
  {
    id: 'item_model',
    path: 'lib/models/item_model.dart',
    title: 'item_model.dart',
    layer: '2. Firestore Data Models',
    language: 'dart',
    description:
      'ItemModel, ItemType, ItemStatus, and ItemCategories representing the `items` collection with `toMap()`, `fromFirestore()`, and `copyWith()`.',
    content: itemModelRaw,
  },
  {
    id: 'auth_service',
    path: 'lib/services/auth_service.dart',
    title: 'auth_service.dart',
    layer: '3. Service Layer',
    language: 'dart',
    description:
      'AuthService ChangeNotifier handling campus email (.edu) validation, sign-in, sign-up with Firestore profile creation, sign-out, and authStateChanges stream.',
    content: authServiceRaw,
  },
  {
    id: 'database_service',
    path: 'lib/services/database_service.dart',
    title: 'database_service.dart',
    layer: '3. Service Layer',
    language: 'dart',
    description:
      'DatabaseService providing real-time Firestore streams, type/category/search query filtering, report creation, lifecycle status transitions, and report deletion.',
    content: databaseServiceRaw,
  },
  {
    id: 'storage_service',
    path: 'lib/services/storage_service.dart',
    title: 'storage_service.dart',
    layer: '3. Service Layer',
    language: 'dart',
    description:
      'StorageService supporting cross-platform image uploads (`kIsWeb` byte arrays via `putData` and Mobile File streams via `putFile`) returning Firebase Storage download URLs.',
    content: storageServiceRaw,
  },
  {
    id: 'login_screen',
    path: 'lib/screens/login_screen.dart',
    title: 'login_screen.dart',
    layer: '4. UI Layer',
    language: 'dart',
    description:
      'Material 3 LoginScreen with campus .edu email validation, password visibility toggle, and Firebase Auth error handling.',
    content: loginScreenRaw,
  },
  {
    id: 'register_screen',
    path: 'lib/screens/register_screen.dart',
    title: 'register_screen.dart',
    layer: '4. UI Layer',
    language: 'dart',
    description:
      'Material 3 RegisterScreen collecting Full Name, Campus Email (.edu), Student/Staff ID, Department, and Password.',
    content: registerScreenRaw,
  },
  {
    id: 'home_screen',
    path: 'lib/screens/home_screen.dart',
    title: 'home_screen.dart',
    layer: '4. UI Layer',
    language: 'dart',
    description:
      'Responsive HomeScreen featuring real-time Firestore StreamBuilder, All/Lost/Found SegmentedButton, live search bar, category filter chips, and status indicators.',
    content: homeScreenRaw,
  },
  {
    id: 'report_item_screen',
    path: 'lib/screens/report_item_screen.dart',
    title: 'report_item_screen.dart',
    layer: '4. UI Layer',
    language: 'dart',
    description:
      'ReportItemScreen supporting both creation and editing, with "I Lost Something" / "I Found Something" segmented control, date/time pickers, and image_picker preview.',
    content: reportItemScreenRaw,
  },
  {
    id: 'item_detail_screen',
    path: 'lib/screens/item_detail_screen.dart',
    title: 'item_detail_screen.dart',
    layer: '4. UI Layer',
    language: 'dart',
    description:
      'ItemDetailScreen with interactive full-screen photo viewer (`InteractiveViewer`) and Contact/Coordination outreach card (`url_launcher`).',
    content: itemDetailScreenRaw,
  },
  {
    id: 'my_reports_screen',
    path: 'lib/screens/my_reports_screen.dart',
    title: 'my_reports_screen.dart',
    layer: '4. UI Layer',
    language: 'dart',
    description:
      'MyReportsScreen dashboard for logged-in users with lifecycle status transition modal (Lost -> Found -> Claimed -> Returned), editing, and deletion.',
    content: myReportsScreenRaw,
  },
  {
    id: 'main_dart',
    path: 'lib/main.dart',
    title: 'main.dart',
    layer: '5. App Entry Point',
    language: 'dart',
    description:
      'Application entry point initializing Firebase, injecting MultiProvider services, and routing via AuthStateRouter.',
    content: mainDartRaw,
  },
  {
    id: 'firestore_rules',
    path: 'firestore.rules',
    title: 'firestore.rules',
    layer: '6. Security & Blueprint',
    language: 'javascript',
    description:
      'Zero-trust Firestore security rules allowing public campus item reads while enforcing strict ownership and schema validation on report creation, status transitions, edits, and deletions.',
    content: firestoreRulesRaw,
  },
  {
    id: 'firebase_blueprint',
    path: 'firebase-blueprint.json',
    title: 'firebase-blueprint.json',
    layer: '6. Security & Blueprint',
    language: 'json',
    description:
      'Complete Firestore schema blueprint for `users` and `items` collections ready for Antigravity / Firebase deployment.',
    content: firebaseBlueprintRaw,
  },
];
