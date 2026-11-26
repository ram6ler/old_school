import 'mode.dart';

/// A sprite layer containing data, color and mode information.
class Layer {
  Layer({required this.data, this.color, this.mode = .over});

  /// The pixel data for the image contained in the layer.
  /// (Can be shared between layers.)
  final List<int> data;

  /// The color that should be used for the layer. (If not set, the default
  /// screen color is used.)
  final String? color;

  /// The mode to be used when poking the data to the screen memory.
  /// (Default: [Mode.over])
  final Mode mode;
}

/// The number of pixel columns a sprite occupies.
enum SpriteSize { b8, b16, b32 }

/// A sprite class.
///
/// Each layer can have a different color and mode.
class Sprite {
  Sprite({required this.layers, this.spriteSize = .b8});

  /// The layers comprising the sprite.
  final List<Layer> layers;

  /// The sprite size.
  final SpriteSize spriteSize;
}
