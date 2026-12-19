// Writes store/legal/*.html from the in-app legal text, so the PDFs and the
// app never disagree; the PDFs are printed from them with headless Chrome (RELEASE.md).
// Run from the project root: dart run tool/make_legal.dart
import 'dart:convert';
import 'dart:io';

import 'package:magma_core/legal/legal_content.dart';

String _esc(String s) => const HtmlEscape().convert(s);

String page(LegalDoc d) {
  final b = StringBuffer()
    ..writeln('<!DOCTYPE html><html lang="en"><head><meta charset="utf-8">')
    ..writeln('<title>Magma Core – ${_esc(d.title)}</title><style>')
    ..writeln('body{font:15px/1.6 -apple-system,Helvetica,Arial,sans-serif;color:#2a1a14;max-width:720px;margin:40px auto;padding:0 24px}')
    ..writeln('h1{color:#c2410c;margin-bottom:4px}h2{color:#7c2d12;font-size:17px;margin-top:28px}')
    ..writeln('.meta{color:#78716c;font-size:13px}@page{margin:18mm}</style></head><body>')
    ..writeln('<h1>${_esc(d.title)}</h1>')
    ..writeln('<p class="meta">Magma Core – Shape the Earth\'s Core · Effective ${_esc(legalEffectiveDate)}</p>')
    ..writeln('<p>${_esc(d.intro)}</p>');
  for (final s in d.sections) {
    b.writeln('<h2>${_esc(s.heading)}</h2>');
    for (final p in s.paragraphs) {
      b.writeln('<p>${_esc(p)}</p>');
    }
  }
  b.writeln('</body></html>');
  return b.toString();
}

void main() {
  final dir = Directory('store/legal')..createSync(recursive: true);
  File('${dir.path}/privacy_policy.html').writeAsStringSync(page(privacyPolicy));
  File('${dir.path}/terms_of_service.html').writeAsStringSync(page(termsOfService));
  stdout.writeln('Wrote ${dir.path}/privacy_policy.html and terms_of_service.html');
}
