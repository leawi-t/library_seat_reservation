// Runs the main-story flows on a real device or emulator:
//   flutter test integration_test
// The flows live in test/flows so `flutter test` also runs them headless.
// These UI flows use fakes. firebase_emulator_test.dart covers real Auth,
// Firestore and security rules.
import 'package:integration_test/integration_test.dart';

import '../test/flows/main_stories_flow_test.dart' as main_stories;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  main_stories.main();
}
