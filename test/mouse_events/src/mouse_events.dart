import 'dart:math' show Random;
import 'dart:js_interop';
import 'package:web/web.dart' as web;
import 'package:old_school/old_school.dart';

void main() {
  final rand = Random(),
      container =
          web.document.getElementById('mouse_events')! as web.HTMLElement,
      display =
          web.document.getElementById('mouse_events_data')! as web.HTMLElement;
  void showInfo(Terminal t, MouseData d) =>
      display.innerHTML = d.toString().replaceAll('\n', '<br>').toJS;

  final t = Terminal(
    rows: 5,
    columns: 5,
    container: container,
    whenMouseEntersTerminal: (t, d) {
      display.children.add(
          (web.document.createElement('p') as web.HTMLParagraphElement)
            ..innerHTML = 'Enter!'.toJS);

      showInfo(t, d);
    },
    whenMouseIsClicked: (t, d) {
      display.children.add(
          (web.document.createElement('p') as web.HTMLParagraphElement)
            ..innerHTML = 'Click!'.toJS);
      showInfo(t, d);
    },
    whenMouseIsMoved: (t, d) {
      display.children.add(
          (web.document.createElement('p') as web.HTMLParagraphElement)
            ..innerHTML = 'Move!'.toJS);
      showInfo(t, d);
    },
    whenMouseLeavesTerminal: (t, d) {
      display.children.add(
          (web.document.createElement('p') as web.HTMLParagraphElement)
            ..innerHTML = 'Exit!'.toJS);
      showInfo(t, d);
    },
    scrolls: false,
    pixelWidth: 5,
    pixelHeight: 5,
  );
  for (var r = 0; r < 5; r++) {
    for (var c = 0; c < 5; c++) {
      t
        ..setCharacter(
          row: r,
          column: c,
          character: String.fromCharCode(32 + rand.nextInt(50)),
        )
        ..setColor(
            row: r,
            column: c,
            color: [
              'red',
              'lime',
              'yellow',
              'skyblue',
              'lightgray',
              'purple',
              'orange',
              'white'
            ][rand.nextInt(8)]);
    }
  }
}
