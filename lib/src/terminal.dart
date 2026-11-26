import 'dart:async' show StreamController, Timer;
import 'dart:js_interop';

import 'package:web/web.dart' as web;
import 'package:old_school/pixel_fonts/oak.dart' as font;

import 'exceptions.dart' show TerminalHandlerException, TerminalInputException;
import 'mode.dart';
import 'screen.dart';
import 'position.dart';
import 'cell.dart';
import 'key_data.dart';
import 'mouse_data.dart';

/// The state of a terminal.
enum State { ready, awaitingKey, awaitingString, awaitingMouseClick }

/// An old school terminal that can be displayed in an html document.
class Terminal {
  Terminal({
    required this.rows,
    required this.columns,
    required String containerId,
    this.rowGap = 2,
    this.scrolls = true,
    this.defaultColor = 'white',
    this.backgroundColor = 'black',
    this.isInteractive = true,
    int pixelWidth = 2,
    int pixelHeight = 2,
    Map<String, List<int>>? fontData,
    void Function(Terminal, MouseData)? whenMouseIsClicked,
    void Function(Terminal, MouseData)? whenMouseIsMoved,
    void Function(Terminal, MouseData)? whenMouseEntersTerminal,
    void Function(Terminal, MouseData)? whenMouseLeavesTerminal,
    void Function(Terminal, KeyboardData)? whenKeyIsPressed,
    void Function(Terminal, KeyboardData)? whenKeyIsReleased,
  }) : container = web.document.getElementById(containerId) as web.HTMLElement,
       screen = Screen(
         isInteractive: isInteractive,
         heightInPixels: rows * (8 + rowGap),
         widthInPixels: columns * 8,
         pixelWidth: pixelWidth,
         pixelHeight: pixelHeight,
         backgroundColor: backgroundColor,
         defaultColor: defaultColor,
         container: web.document.getElementById(containerId) as web.HTMLElement,
       ),
       _fontData = fontData ?? font.data,
       _cells = [
         for (var r = 0; r < rows; r++)
           [
             for (var c = 0; c < columns; c++)
               Cell(row: r, column: c, color: defaultColor, character: ' '),
           ],
       ],
       _currentPosition = Position(rows, columns),
       _startPosition = Position(rows, columns),
       _endPosition = Position(rows, columns) {
    if (isInteractive) {
      MouseData getMouseData(web.MouseEvent event) {
        final (pixelRow, pixelColumn) = screen.offsetToPixel((
          event.offsetX.toInt(),
          event.offsetY.toInt(),
        ));

        final row = pixelRow ~/ (8 + rowGap),
            column = pixelColumn ~/ 8,
            character = getCharacter(row: row, column: column),
            color = getColor(row: row, column: column),
            pixelIsOn = screen.pixelIsOn(
              pixelRow: pixelRow,
              pixelColumn: pixelColumn,
            );

        return MouseData(
          row: row,
          column: column,
          pixelRow: pixelRow,
          pixelColumn: pixelColumn,
          character: character,
          color: color,
          pixelIsOn: pixelIsOn,
        );
      }

      KeyboardData getKeyboardData(web.KeyboardEvent event) {
        final keyCode = event.keyCode, character = event.key;
        return KeyboardData(
          keyCode: keyCode,
          key: character.length > 1 ? '' : character,
        );
      }

      String getInputString() {
        final position = Position(rows, columns)..index = _startPosition.index;
        return [
          for (; position.index < _endPosition.index; position.index++)
            getCharacter(row: position.row, column: position.column),
        ].join('');
      }

      _whenKeyIsPressed = whenKeyIsPressed;
      container
        ..tabIndex = -1
        ..onfocus = (() {
          screen.focus();
        }).toJS
        ..onblur = (() {
          screen.blur();
        }).toJS
        ..onkeydown = ((web.KeyboardEvent event) {
          event.preventDefault();
          switch (_state) {
            case .ready:
              _whenKeyIsPressed?.call(this, getKeyboardData(event));

            case .awaitingKey:
              if (_keyBroadcaster.hasListener) {
                _keyBroadcaster.add(getKeyboardData(event));
                _state = .ready;
              }
            case .awaitingString:
              _hideCursor();
              switch (event.keyCode) {
                case web.KeyCode.ENTER:
                  if (_inputBroadcast.hasListener) {
                    _inputBroadcast.add(getInputString().trim());
                    newLine();
                    _state = .ready;
                  }
                case web.KeyCode.BACKSPACE:
                  if (_currentPosition.index > _startPosition.index) {
                    _currentPosition.index--;
                    output(' ', newLineAfter: false);
                    _currentPosition.index--;
                  }
                case _:
                  final key = event.key;
                  if (key.length == 1 &&
                      _currentPosition.index < _endPosition.index) {
                    output(key, newLineAfter: false);
                  }
              }
            case .awaitingMouseClick:
              break;
          }
        }).toJS
        ..onclick = ((web.MouseEvent event) {
          event.preventDefault();
          if (_state == .awaitingMouseClick && _mouseBroadcaster.hasListener) {
            _mouseBroadcaster.add(getMouseData(event));
            _state = .ready;
          } else if (whenMouseIsClicked != null) {
            whenMouseIsClicked(this, getMouseData(event));
          }
        }).toJS;

      _whenMouseIsClicked = whenMouseIsClicked;
      container.onmouseup = ((web.MouseEvent event) {
        event.preventDefault();
        _whenMouseIsClicked?.call(this, getMouseData(event));
      }).toJS;

      _whenMouseIsMoved = whenMouseIsMoved;
      container.onmousemove = ((web.MouseEvent event) {
        event.preventDefault();
        _whenMouseIsMoved?.call(this, getMouseData(event));
      }).toJS;

      _whenMouseEntersTerminal = whenMouseEntersTerminal;
      container.onmouseenter = ((web.MouseEvent event) {
        event.preventDefault();
        _whenMouseEntersTerminal?.call(this, getMouseData(event));
      }).toJS;

      _whenMouseLeavesTerminal = whenMouseLeavesTerminal;
      container.onmouseleave = ((web.MouseEvent event) {
        event.preventDefault();
        _whenMouseLeavesTerminal?.call(this, getMouseData(event));
      }).toJS;

      _whenKeyIsReleased = whenKeyIsReleased;
      container.onkeyup = ((web.KeyboardEvent event) {
        event.preventDefault();
        _whenKeyIsReleased?.call(this, getKeyboardData(event));
      }).toJS;

      final weakSelf = WeakReference(this);
      Timer.periodic(Duration(milliseconds: 300), (timer) {
        final self = weakSelf.target;
        if (self == null) {
          timer.cancel();
          return;
        }
        if (self.hasFocus && self._state == .awaitingString) {
          if (self._cursorIsShowing) {
            self._hideCursor();
          } else {
            self._showCursor();
          }
        }
      });

      blur();
    }
    clear();
  }

  /// The number of rows in the terminal.
  final int rows;

  /// The number of columns in the terminal.
  final int columns;

  /// The number of pixels between rows.
  final int rowGap;

  /// The default color of terminal display.
  final String defaultColor;

  /// The background color of the terminal.
  final String backgroundColor;

  /// The DOM element that will contain the terminal.
  final web.HTMLElement container;

  /// Whether the terminal is interactive.
  final bool isInteractive;

  /// The terminal screen.
  late final Screen screen;

  /// The current position of the terminal's cursor.
  final Position _currentPosition;

  /// Cursor constraints for when the user inputs strings.
  final Position _startPosition, _endPosition;

  /// Whether the terminal scrolls when output is sent to the last row.
  final bool scrolls;

  /// A broadcaster for string input from the user.
  final _inputBroadcast = StreamController<String>.broadcast();

  /// A broadcaster for key input from the user.
  final _keyBroadcaster = StreamController<KeyboardData>.broadcast();

  /// A broadcaster for mouse input from the user.
  final _mouseBroadcaster = StreamController<MouseData>.broadcast();

  void Function(Terminal, MouseData)? _whenMouseIsClicked;

  /// A handler to deal with arbitrary mouse clicks.
  set whenMouseIsClicked(void Function(Terminal, MouseData) handler) {
    if (isInteractive) {
      _whenMouseIsClicked = handler;
    } else {
      throw TerminalHandlerException(
        'Cannot set handler on a non interactive terminal.',
      );
    }
  }

  void Function(Terminal, MouseData)? _whenMouseIsMoved;

  /// A handler to deal with arbitrary mouse movements.
  set whenMouseIsMoved(void Function(Terminal, MouseData) handler) {
    if (isInteractive) {
      _whenMouseIsMoved = handler;
    } else {
      throw TerminalHandlerException(
        'Cannot set handler on a non interactive terminal.',
      );
    }
  }

  void Function(Terminal, MouseData)? _whenMouseEntersTerminal;

  /// A handler to deal with the mouse entering the terminal space.
  set whenMouseEntersTerminal(void Function(Terminal, MouseData) handler) {
    if (isInteractive) {
      _whenMouseEntersTerminal = handler;
    } else {
      throw TerminalHandlerException(
        'Cannot set handler on a non interactive terminal.',
      );
    }
  }

  void Function(Terminal, MouseData)? _whenMouseLeavesTerminal;

  /// A handler to deal with the mouse leaving the terminal space.
  set whenMouseLeavesTerminal(void Function(Terminal, MouseData) handler) {
    if (isInteractive) {
      _whenMouseLeavesTerminal = handler;
    } else {
      throw TerminalHandlerException(
        'Cannot set handler on a non interactive terminal.',
      );
    }
  }

  void Function(Terminal, KeyboardData)? _whenKeyIsPressed;

  /// A handler to deal with arbitrary key presses.
  set whenKeyIsPressed(void Function(Terminal, KeyboardData) handler) {
    if (isInteractive) {
      _whenKeyIsPressed = handler;
    } else {
      throw TerminalHandlerException(
        'Cannot set handler on a non interactive terminal.',
      );
    }
  }

  void Function(Terminal, KeyboardData)? _whenKeyIsReleased;

  /// A handler to deal with arbitrary key releases.
  set whenKeyIsReleased(void Function(Terminal, KeyboardData) handler) {
    if (isInteractive) {
      _whenKeyIsReleased = handler;
    } else {
      throw TerminalHandlerException(
        'Cannot set handler on a non interactive terminal.',
      );
    }
  }

  /// The input state of the terminal.
  var _state = State.ready;

  /// The data for each cell in the terminal.
  final List<List<Cell>> _cells;

  /// Whether the terminal has focus.
  bool get hasFocus => screen.hasFocus;

  /// Gives the terminal focus.
  void Function() get focus => screen.focus;

  /// Removes focus from the terminal.
  void Function() get blur => screen.blur;

  /// Wraps row and column to be within index bounds.
  (int wrappedRow, int wrappedColumn) _wrapped(int row, int column) =>
      (row % rows, column % columns);

  /// The cells that are scheduled for updating.
  final _cellsToBeUpdated = <Cell>{};

  /// The pixel data for the font.
  final Map<String, List<int>> _fontData;

  /// The data to be used for a missing character.
  static final _missingCharacter = List<int>.filled(8, 0x00);

  /// The data to be used for the blinking cursor.
  static final _cursorCharacter = List<int>.filled(8, 0xFF);

  /// Whether the blinking cursor is currently showing.
  bool _cursorIsShowing = false;

  /// Shows the blinking cursor.
  void _showCursor() {
    _pokeCursor(
      row: _currentPosition.row,
      column: _currentPosition.column,
      data: _cursorCharacter,
    );
    _cursorIsShowing = true;
  }

  /// Hides the blinking cursor.
  void _hideCursor() {
    _cellsToBeUpdated.add(
      _cells[_currentPosition.row][_currentPosition.column],
    );
    _updateCells();
    _cursorIsShowing = false;
  }

  /// Updates the scheduled cells.
  void _updateCells([Mode? mode]) {
    for (final cell in _cellsToBeUpdated) {
      final pixelRow = cell.row * (8 + rowGap),
          pixelColumn = cell.column * 8,
          data = _fontData.containsKey(cell.character)
              ? _fontData[cell.character]!
              : _missingCharacter;

      screen.poke8Bit(
        position: (pixelRow, pixelColumn),
        data: data,
        color: cell.color,
        mode: mode ?? .replace,
      );
    }
    _cellsToBeUpdated.clear();
  }

  /// Returns the character at row [row], column [column].
  String getCharacter({required int row, required int column}) {
    (row, column) = _wrapped(row, column);
    return _cells[row][column].character;
  }

  /// Updates the character data at row [row], column [column].
  void _setCharacter({
    required int row,
    required int column,
    required String character,
  }) {
    (row, column) = _wrapped(row, column);
    _cells[row][column].character = character;
    _cellsToBeUpdated.add(_cells[row][column]);
  }

  /// Updates the character data at row [row], column [column].
  void setCharacter({
    required int row,
    required int column,
    required String character,
  }) {
    _setCharacter(row: row, column: column, character: character);
    _updateCells();
  }

  /// Returns the color at row [row], column [column].
  String getColor({required int row, required int column}) {
    (row, column) = _wrapped(row, column);
    return _cells[row][column].color;
  }

  /// Updates the color data at row [row], column [column].
  void _setColor({
    required int row,
    required int column,
    required String color,
  }) {
    (row, column) = _wrapped(row, column);
    _cells[row][column].color = color;
    _cellsToBeUpdated.add(_cells[row][column]);
  }

  /// Updates the color data at row [row], column [column].
  void setColor({
    required int row,
    required int column,
    required String color,
  }) {
    _setColor(row: row, column: column, color: color);
    _updateCells();
  }

  /// Moves the cursor to the beginning of the next row.
  void newLine() {
    _currentPosition.column = 0;
    if (scrolls && _currentPosition.row == rows - 1) {
      scroll();
    } else {
      _currentPosition.row++;
    }
  }

  /// Scrolls the terminal data up by a row.
  void scroll([int n = 1]) {
    for (final _ in Iterable.generate(n)) {
      for (var r = 0; r < rows - 1; r++) {
        for (var c = 0; c < columns; c++) {
          _cells[r][c].copyValuesOf(_cells[r + 1][c]);
        }
      }
      for (var c = 0; c < columns; c++) {
        _cells[rows - 1][c]
          ..character = ' '
          ..color = defaultColor;
      }
      screen.shiftUp(8 + rowGap);
    }
  }

  /// Outputs text to the terminal.
  void output(
    String text, {
    int? row,
    int? column,
    String? color,
    Mode? mode,
    bool newLineAfter = true,
  }) {
    (row, column) = _wrapped(
      row ?? _currentPosition.row,
      column ?? _currentPosition.column,
    );
    _currentPosition
      ..row = row
      ..column = column;
    color = color ?? defaultColor;
    for (final character in text.split('')) {
      (row, column) = (_currentPosition.row, _currentPosition.column);
      final cell = _cells[row][column];
      cell
        ..character = character
        ..color = color; // ?? cell.color;
      _cellsToBeUpdated.add(cell);
      if (scrolls && row == rows - 1 && column == columns - 1) {
        scroll();
        _currentPosition.row--;
      }
      _currentPosition.column++;
    }
    _updateCells(mode);
    if (newLineAfter) {
      newLine();
    }
  }

  /// Clears the terminal over the region defined by [rectangle] if set;
  /// otherwise clears the whole terminal.
  void clear({int row = 0, int column = 0, int? width, int? height}) {
    width = width ?? columns - column;
    height = height ?? rows - row;
    final bottom = row + height, right = column + width;
    for (var r = row; r < bottom; r++) {
      for (var c = column; c < right; c++) {
        _cells[r][c]
          ..character = ' '
          ..color = defaultColor;
      }
    }
    screen.clear(
      pixelTop: row * (8 + rowGap),
      pixelLeft: column * 8,
      pixelWidth: width * 8,
      pixelHeight: height * (8 + rowGap),
    );

    _currentPosition
      ..row = row
      ..column = column;
  }

  /// Pokes an 8-byte character defined by [data] to the terminal.
  void _pokeCursor({
    required int row,
    required int column,
    required List<int> data,
    String? color,
  }) {
    if (data.length < 8) {
      data = [
        ...data,
        ...[for (final _ in Iterable.generate(8 - data.length)) 0],
      ];
    }
    if (data.length > 8) {
      data = data.sublist(0, 8);
    }

    color = color ?? defaultColor;
    screen.poke8Bit(
      position: (row * (8 + rowGap), column * 8),
      data: data,
      color: color,
    );
  }

  /// Throws a TerminalInputException if the terminal is not ready for input.
  void _throwIfNotOkay() {
    if (!isInteractive) {
      throw TerminalInputException('Terminal not interactive.');
    }
    if (_state != .ready) {
      throw TerminalInputException('Terminal already awaiting input.');
    }
  }

  /// Waits for the user to input a key and then returns the result. Throws
  /// a TerminalInputException if the terminal is not ready for input.
  Future<KeyboardData> inputKey() {
    _throwIfNotOkay();
    _state = .awaitingKey;
    return _keyBroadcaster.stream.first;
  }

  /// Waits for the user to input a mouse click and then returns the result.
  /// Throws a TerminalInputException if the terminal is not ready for input.
  Future<MouseData> inputMouseClick() {
    _throwIfNotOkay();
    _state = .awaitingMouseClick;
    return _mouseBroadcaster.stream.first;
  }

  /// Waits for the user to input a string and then returns the result.
  /// Throws a TerminalInputException if the terminal is not ready for input.
  Future<String> input({
    String? prompt,
    int? row,
    int? column,
    String? color,
    int length = 1,
  }) {
    _throwIfNotOkay();
    prompt = prompt ?? '';
    color = color ?? defaultColor;
    (row, column) = _wrapped(
      row ?? _currentPosition.row,
      column ?? _currentPosition.column,
    );
    _currentPosition
      ..row = row
      ..column = column;

    if (scrolls && row == rows - 1) {
      scroll();
      row--;
      _currentPosition.row = row;
    }

    output(' ' * (prompt.length + length), newLineAfter: false);

    if (prompt.isNotEmpty) {
      output(
        prompt,
        row: row,
        column: column,
        color: color,
        newLineAfter: false,
      );
    }

    _currentPosition
      ..row = row
      ..column = column + prompt.length;

    _startPosition.index = _currentPosition.index;
    _endPosition.index = _startPosition.index + length;
    _state = .awaitingString;
    return _inputBroadcast.stream.first;
  }
}
