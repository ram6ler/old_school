/// Mode for poking data.
enum Mode {
  /// Clears destination and writes source.
  replace,

  /// Clears destination and writes negated source.
  inverse,

  /// Writes source over destination without clearing.
  over,

  /// Only writes source where destination is clear.
  under,

  /// Only writes source where destination is not clear.
  stain,

  /// Deletes destination where source and destination are both set.
  delete,

  /// Keeps destination where source is set and clears the rest. (Involves
  /// looking up color data from the canvas and may thus be slower than
  /// other modes.)
  maskDestination,

  /// Writes source where destination is set and clears the rest.
  maskSource,
}
