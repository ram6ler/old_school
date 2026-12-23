[![pub package](https://img.shields.io/pub/v/old_school.svg)](https://pub.dev/packages/old_school)
[![license](https://img.shields.io/github/license/ram6ler/old_school)](LICENSE)

Welcome to *Old School*, for when you just have to have an old school terminal embedded in your html document.

## Using Old School

Add the package to your project:

```
dart pub add old_school
```

Then import the library:

```dart
import 'package:old_school/old_school.dart';
```

## The Terminal

We can create an instance of `Terminal` by minimally specifying the number of rows and columns, and the id of the HTML element that should contain the terminal. We can then interact with the terminal via exposed methods.

**Example**

Say we have the following element floating about somewhere in our HTML document.

```html
<div id="container"></div>
```

We can then `dart compile js` the following script:

```dart
import 'package:old_school/old_school.dart';

void main() async {
  final terminal = Terminal(
    rows: 25,
    columns: 40,
    containerId: 'container',
  );

  final name = await terminal.input(
    prompt: 'What is your name? ', 
    length: 20,
  );

  terminal.output('Hello, $name!');
}
```

If we then add a link to the generated JS file in the HTML document, we get something like:

![](pics/hello.gif)

## Colors

The terminal supports colors, which can be specified using standard web color notations, like color names, hex-values, RGB and HSL.

**Example**

```dart
import 'dart:math' as math;

import 'package:old_school/old_school.dart';
import 'package:old_school/special_characters.dart' show fullBlock;

void main() async {
  final terminal = Terminal(
    rows: 25,
    columns: 40,
    containerId: 'container',
    rowGap: 0,
  );

  final centerRow = terminal.rows ~/ 2,
      centerColumn = terminal.columns ~/ 2,
      maxRadius = 10,
      lightness = 80;

  for (var row = 1; row < 24; row++) {
    for (var column = 5; column < 36; column++) {
      final dR = row - centerRow,
          dC = column - centerColumn,
          hue = (math.atan2(dC, dR) + math.pi) * 180 / math.pi,
          distance = math.sqrt(math.pow(dR, 2) + math.pow(dC, 2)),
          saturation = distance / maxRadius * 100,
          color = saturation > 100
              ? 'white'
              : 'hsl($hue, $saturation%, $lightness%)';

      terminal.output(
        fullBlock, 
        row: row, 
        column: column, 
        color: color,
      );
    }
  }
}
```

![](pics/colors.png)


## Screen

The terminal has a `Screen` instance called `screen` attached for lower level manipulations, such as setting (or getting) pixels, drawing lines and circles, or poking values into the simulated screen memory.

**Example: Lines & Circles**

```dart
import 'package:old_school/old_school.dart';

void main() async {
  final terminal = Terminal(
    rows: 25, 
    columns: 40, 
    containerId: 'container',
  );

  final screen = terminal.screen,
      pixelColumns = [
        for (var i = 0; i < 9; i++) 
            (i + 1) * screen.widthInPixels ~/ 10,
      ],
      top = screen.heightInPixels ~/ 4,
      bottom = screen.heightInPixels * 3 ~/ 4,
      centerRow = screen.heightInPixels ~/ 2,
      centerColumn = screen.widthInPixels ~/ 2;

  for (final c1 in pixelColumns) {
    for (final c2 in pixelColumns) {
      screen.drawLine(from: (top, c1), to: (bottom, c2));
    }
  }

  screen.drawCircle(
    center: (centerRow, centerColumn),
    radius: screen.heightInPixels ~/ 3,
  );
}
```

![](pics/lines_circles.png)

**Example: Poking Space Invaders**

```dart
import 'package:old_school/old_school.dart';

void main() async {
  final terminal = Terminal(
        rows: 12,
        columns: 20,
        containerId: 'container',
        pixelWidth: 3,
        pixelHeight: 3,
      ),
      invaders = [
        [
          0x0410, // .....#.....#....
          0x0220, // ......#...#.....
          0x07f0, // .....#######....
          0x0c98, // ....##..#..##...
          0x1ffc, // ...###########..
          0x17f4, // ...#.#######.#..
          0x1414, // ...#.#.....#.#..
          0x0360, // ......##.##.....
        ],
        [
          0x0410, // .....#.....#....
          0x1224, // ...#..#...#..#..
          0x17f4, // ...#.#######.#..
          0x1ddc, // ...###.###.###..
          0x1ffc, // ...###########..
          0x0ff8, // ....#########...
          0x0410, // .....#.....#....
          0x0808, // ....#.......#...
        ],
      ],
      colors = ['skyblue', 'pink', 'yellow', 'lime'];

  for (var i = 0; i < 40; i++) {
    final pixelRow = (i ~/ 5 + 2) * 10, 
        pixelColumn = (i % 5) * 32 + 8;

    terminal.screen.poke16Bit(
      position: (pixelRow, pixelColumn),
      data: invaders[i % invaders.length],
      color: colors[i % colors.length],
    );
  }
}
```

![](pics/invaders.png)


(The library also defines `Sprite`, a convenience class for organizing bit patterns like the above into layers so that each layer can have its own color.)


## Input

For asynchronous input (e.g., waiting for the user to perform a key press or mouse click) we can `await` the following terminal methods:

|Method|Arguments|Returns|
|:--|:--|:--|
|`input`|Optional named arguments `prompt`, `length` (maximum number of characters allowed; default 1), `color`, `row` and `column`.|The string input by the user.|
|`inputKey`|None.|An instance of `KeyboardData`, with properties `key` (string representation of the key pressed) and `keyCode`, the web key code of the key.|
|`inputMouseClick`|None.|An instance of `MouseData`, with the properties `character` (the character that has been clicked), `row` and `column` (the character coordinates clicked), `color` (the color of the character clicked), `pixelRow` and `pixelColumn` (the pixel coordinates clicked), and `pixelIsOn` (whether the clicked pixel is set).|
 
For synchronous input (that can take place at any time), an instance of `Terminal` has the following listeners attached:

Keyboard Input:

* `whenKeyIsPressed`
* `whenKeyIsReleased`

These are of type `void Function(Terminal, KeyboardData)` and can be set as arguments during the initialization of a `Terminal` instance or set/changed afterwards.

Mouse Input:

* `whenMouseIsClicked`
* `whenMouseIsMoved`
* `whenMouseEntersTerminal`
* `whenMouseLeavesTerminal`

These are of type `void Function(Terminal, MouseData)`. As with keyboard input, they can be set during the initialization of a `Terminal` instance or set/changed afterwards.


**Example: Mouse Clicks**

```dart
import 'dart:math' show Random;

import 'package:old_school/old_school.dart';

final rand = Random(0);

void handler(Terminal terminal, MouseData data) {
  terminal
    ..output('You clicked:', row: 15, column: 5)
    ..output(data.character, column: 7)
    ..output('(${data.row}, ${data.column})   ', column: 7)
    ..output('${data.color}     ', column: 7, color: data.color);
}

void main() async {
  final terminal = Terminal(
        rows: 25,
        columns: 40,
        containerId: 'container',
        whenMouseIsClicked: handler,
      )..focus(),
      colors = ['skyblue', 'pink', 'lime', 'yellow', 'white'];

  String randomColor() => colors[rand.nextInt(colors.length)];

  for (final (i, c) in 'ABCDEFGHIJKLMNO'.split('').indexed) {
    terminal.output(
      c,
      row: 2 + i ~/ 5 * 3,
      column: 2 + i % 5 * 3,
      color: randomColor(),
    );
  }
}
```

![](pics/click.gif)


## Demos

Here are a few demos of Old School in action. Click on the images to check them out!

### Word Logic

A text based version of Josh Wardle's New York Times game, *Wordle*, demonstrating asynchronous keyboard input.

[![](pics/word_logic.gif)](https://ram6ler.github.io/old_school_demos/wordle.html)

### Snake

A text based version of the infamous snake game demonstrating synchronous keyboard input.

[![](pics/snake.gif)](https://ram6ler.github.io/old_school_demos/snake.html)

### Mine

A text based version of *MineSweep* demonstrating synchronous mouse input.

[![](pics/mine.gif)](https://ram6ler.github.io/old_school_demos/mine.html)

### Block Dude

A clone of an old [TI-83 graphics calculator game by Brandon Sterner](https://www.ticalc.org/archives/files/fileinfo/147/14712.html), demonstrating sprite data pokes to the terminal's screen.

[![](pics/block_dude.gif)](https://ram6ler.github.io/old_school_demos/blockdude.html)

### Mother Hen

A Sokoban clone demonstrating use of the `Sprite` class.
  
[![](pics/mother_hen.gif)](https://ram6ler.github.io/old_school_demos/sokoban.html)

### Little Man Computer

An implementation of the *Little Man Computer* often used in education as an introduction to the machine instruction cycle and assembly programming, demonstrating interaction between Old School and other DOM elements.

[![](pics/little.png)](https://ram6ler.github.io/old_school_demos/sokoban.html)

### Stuck in a Rut

A YouTube walkthrough of a USA Computer Olympiad contest problem; Old School was used to create the animated problem simulations. 

[![](pics/moo.gif)](https://youtu.be/Is2N1VmF2qw?si=CJij_EHmL2CjqW83)


For more demos, see the [demo site](https://ram6ler.github.io/old_school_demos/index.html).

## Thanks

Thanks for your interest in this package. If you encounter any issues, please [submit them here](https://github.com/ram6ler/old_school/issues).