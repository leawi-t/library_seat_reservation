// Runs the main-story flows on a real device or emulator:
//   flutter test integration_test
// The flows live in test/flows so `flutter test` also runs them headless.
// Seats, auth, camera, books and AI are fakes; nothing leaves the device.
import 'package:integration_test/integration_test.dart';

import '../test/flows/main_stories_flow_test.dart' as main_stories;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  main_stories.main();
}
