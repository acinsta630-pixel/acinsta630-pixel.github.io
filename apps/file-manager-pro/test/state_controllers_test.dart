import 'package:file_manager_pro/state/providers.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('BookmarksController', () {
    late ProviderContainer container;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      container = ProviderContainer(overrides: [
        sharedPrefsProvider.overrideWithValue(prefs),
      ]);
    });

    tearDown(() => container.dispose());

    test('add, toggle and remove update state and prefs', () async {
      final controller = container.read(bookmarksProvider.notifier);
      final prefs = container.read(sharedPrefsProvider);

      await controller.add('/home');
      expect(container.read(bookmarksProvider), contains('/home'));
      expect(prefs.getStringList('bookmarks'), contains('/home'));

      await controller.add('/home');
      expect(container.read(bookmarksProvider), ['/home']);

      await controller.toggle('/data');
      expect(
          container.read(bookmarksProvider), containsAll(['/home', '/data']));

      await controller.remove('/home');
      expect(container.read(bookmarksProvider), ['/data']);
    });
  });

  group('SelectionController', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() => container.dispose());

    test('toggle adds and removes', () {
      final controller = container.read(selectionProvider(0).notifier);
      controller.toggle('/a');
      expect(controller.isSelected('/a'), isTrue);
      expect(container.read(selectionProvider(0)), {'/a'});
      controller.toggle('/a');
      expect(controller.isSelected('/a'), isFalse);
    });

    test('selectAll and clear', () {
      final controller = container.read(selectionProvider(0).notifier);
      controller.selectAll(['/a', '/b']);
      expect(container.read(selectionProvider(0)), {'/a', '/b'});
      controller.clear();
      expect(container.read(selectionProvider(0)), isEmpty);
    });
  });
}
