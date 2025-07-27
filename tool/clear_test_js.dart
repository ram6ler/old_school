import 'dart:io';

Future<void> main() async {
  for (final test in [
    'circles',
    'hello',
    'lines',
    'mouse_events',
    'multiple',
    'pixel_modes',
    'screen',
    'smile',
    'sprites',
    'terminal',
  ]) {
    print('Clearing $test...');
    for (final end in [
      'js',
      'js.deps',
      'js.map',
    ]) {
      final file = File('test/$test/js/$test.$end');
      if (await file.exists()) file.delete();
    }
  }
}
