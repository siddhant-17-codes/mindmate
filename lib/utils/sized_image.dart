import 'dart:async';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';

/// The size to decode a [width] x [height] image at so that it still fills
/// a box whose shorter side is [minSide] physical pixels with
/// `BoxFit.cover`, keeping its aspect ratio. Never upscales.
ui.TargetImageSize coverDecodeSize(int width, int height, int minSide) {
  final shorter = width < height ? width : height;
  if (minSide <= 0 || shorter <= minSide) {
    return ui.TargetImageSize(width: width, height: height);
  }
  final scale = minSide / shorter;
  return ui.TargetImageSize(
    width: (width * scale).round(),
    height: (height * scale).round(),
  );
}

/// Decodes [image] just large enough for a box of [minSide] physical pixels
/// (shorter side), instead of at full resolution. A 3000x3000 cover drawn
/// at 60x60 dp otherwise costs ~34 MiB of memory once decoded.
class CoverResizeImage extends ImageProvider<CoverResizeKey> {
  const CoverResizeImage(this.image, this.minSide);

  final ImageProvider<Object> image;
  final int minSide;

  @override
  Future<CoverResizeKey> obtainKey(ImageConfiguration configuration) {
    // Same pattern as Flutter's ResizeImage: stay synchronous when the
    // wrapped provider's key is (asset keys usually are).
    Completer<CoverResizeKey>? completer;
    SynchronousFuture<CoverResizeKey>? result;
    image.obtainKey(configuration).then((Object key) {
      final wrapped = CoverResizeKey(key, minSide);
      if (completer == null) {
        result = SynchronousFuture<CoverResizeKey>(wrapped);
      } else {
        completer.complete(wrapped);
      }
    });
    if (result != null) return result!;
    completer = Completer<CoverResizeKey>();
    return completer.future;
  }

  @override
  ImageStreamCompleter loadImage(
    CoverResizeKey key,
    ImageDecoderCallback decode,
  ) {
    Future<ui.Codec> decodeResized(
      ui.ImmutableBuffer buffer, {
      ui.TargetImageSizeCallback? getTargetSize,
    }) {
      return decode(
        buffer,
        getTargetSize: (w, h) => coverDecodeSize(w, h, minSide),
      );
    }

    return image.loadImage(key.providerKey, decodeResized);
  }
}

/// Cache key: the wrapped provider's key plus the decode size.
@immutable
class CoverResizeKey {
  const CoverResizeKey(this.providerKey, this.minSide);

  final Object providerKey;
  final int minSide;

  @override
  bool operator ==(Object other) =>
      other is CoverResizeKey &&
      other.providerKey == providerKey &&
      other.minSide == minSide;

  @override
  int get hashCode => Object.hash(providerKey, minSide);
}

/// An asset image decoded for a box of [logicalSide] logical pixels on the
/// current screen. Looks the same as `Image.asset` at that size.
ImageProvider sizedAsset(
  BuildContext context,
  String asset,
  double logicalSide,
) {
  final dpr = MediaQuery.devicePixelRatioOf(context);
  return CoverResizeImage(AssetImage(asset), (logicalSide * dpr).ceil());
}
