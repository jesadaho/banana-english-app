import 'dart:ui';

/// Parses the absolute SVG path commands used by the studio Teacher B drawing.
Path parseSvgPath(String data) {
  final path = Path();
  final tokens = RegExp(r'[MmLlCcQqZz]|-?\d*\.?\d+(?:e[-+]?\d+)?')
      .allMatches(data)
      .map((match) => match.group(0)!)
      .toList();
  var i = 0;
  var command = '';
  double next() => double.parse(tokens[i++]);

  while (i < tokens.length) {
    final token = tokens[i];
    if (RegExp(r'^[A-Za-z]$').hasMatch(token)) {
      command = token;
      i++;
      if (command == 'Z' || command == 'z') {
        path.close();
        continue;
      }
    }
    switch (command) {
      case 'M':
        path.moveTo(next(), next());
        command = 'L';
      case 'L':
        path.lineTo(next(), next());
      case 'C':
        path.cubicTo(next(), next(), next(), next(), next(), next());
      case 'Q':
        path.quadraticBezierTo(next(), next(), next(), next());
      default:
        throw FormatException('Unsupported path command $command in $data');
    }
  }
  return path;
}
