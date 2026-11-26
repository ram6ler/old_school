abstract class OldSchoolException implements Exception {
  final String message;
  OldSchoolException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

class TerminalInputException extends OldSchoolException {
  TerminalInputException(super.message);
}

class TerminalHandlerException extends OldSchoolException {
  TerminalHandlerException(super.message);
}
