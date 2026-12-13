import 'dart:ui';

/// Turns an SVG path string into a Flutter [Path].
/// Supports M, L, H, V, Z (absolute), which is everything in your SVG.
Path parseSvgPath(String d) {
  final path = Path();
  final tokens = RegExp(r'[MLHVZ]|-?\d+(?:\.\d+)?')
      .allMatches(d)
      .map((m) => m.group(0)!)
      .toList();

  var i = 0;
  var cmd = '';
  var x = 0.0;
  var y = 0.0;

  double next() => double.parse(tokens[i++]);
  bool isNumber() => i < tokens.length && double.tryParse(tokens[i]) != null;

  while (i < tokens.length) {
    if (!isNumber()) cmd = tokens[i++]; // a new command letter
    switch (cmd) {
      case 'M':
        x = next();
        y = next();
        path.moveTo(x, y);
        cmd = 'L'; // extra pairs after M are implicit lineTo
      case 'L':
        x = next();
        y = next();
        path.lineTo(x, y);
      case 'H':
        x = next();
        path.lineTo(x, y);
      case 'V':
        y = next();
        path.lineTo(x, y);
      case 'Z':
        path.close();
      default:
        i++; // unknown token: skip so we never loop forever
    }
  }
  return path;
}
