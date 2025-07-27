abstract class OldSchoolException {
  final String message;
  OldSchoolException(this.message);

  @override
  String toString() => '$runtimeType: $message';
}

class TerminalInputException extends OldSchoolException {
  TerminalInputException(super.message);
}
