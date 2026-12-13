// Sets the app name shown by the web build (browser tab before the app
// loads, "Install app" name, home-screen name).
//
// Run from the project folder:
//   dart run tool/web_branding.dart
//
// It edits web/index.html and web/manifest.json in place. Safe to run more
// than once.
import 'dart:convert';
import 'dart:io';

const appName = 'Campus Assistant';
const description =
    'Campus Assistant: classes, free rooms, notices and canteen ordering.';

void main() {
  final html = File('web/index.html');
  final manifest = File('web/manifest.json');
  if (!html.existsSync() || !manifest.existsSync()) {
    stderr.writeln(
      'web/index.html or web/manifest.json not found. '
      'Run this from the project folder (the one with pubspec.yaml).',
    );
    exitCode = 1;
    return;
  }

  var page = html.readAsStringSync();
  page = page
      .replaceFirst(RegExp(r'<title>[^<]*</title>'), '<title>$appName</title>')
      .replaceFirst(
        RegExp(r'<meta name="apple-mobile-web-app-title" content="[^"]*">'),
        '<meta name="apple-mobile-web-app-title" content="$appName">',
      )
      .replaceFirst(
        RegExp(r'<meta name="description" content="[^"]*">'),
        '<meta name="description" content="$description">',
      );
  html.writeAsStringSync(page);

  final data = jsonDecode(manifest.readAsStringSync()) as Map<String, dynamic>;
  data['name'] = appName;
  data['short_name'] = appName;
  data['description'] = description;
  manifest.writeAsStringSync(
    '${const JsonEncoder.withIndent('    ').convert(data)}\n',
  );

  stdout.writeln('Web name set to "$appName".');
}
