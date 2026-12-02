import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'icons.dart';

/// Warm palette matching the hosted prototype: off-white background, brown
/// accents, bordered white cards.
const bg = Color(0xFFF6F3EE);
const ink = Color(0xFF1F1B16);
const muted = Color(0xFF8A8378);
const brown = Color(0xFF5C4A3D);
const line = Color(0xFFE5E0D8);
const green = Color(0xFF34A06A);
const greenBg = Color(0xFFE9F6EE);
const blue = Color(0xFF3B78E7);
const blueBg = Color(0xFFE8F1FD);
const red = Color(0xFFD9453C);
const tileOff = Color(0xFFFAF9F7);
const ring = Color(0xFFC9C2B8);

/// Icons are decoded once and the widget instance is reused everywhere it
/// appears.
final Map<String, Widget> _iconCache = <String, Widget>{};

Widget svg(String data, double size) => _iconCache.putIfAbsent(
      '$size|$data',
      () => SvgPicture.string(data, width: size, height: size),
    );

const cardBeige = Color(0xFFFDE3CB);

Widget svgCheck() => svg(checkBlackSvg, 26);
const grayDone = Color(0xFFA9A9A9);
const navy = Color(0xFF1B365D);
