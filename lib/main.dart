import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:inkleaf/app/core/services/incoming_pdf_service.dart';
import 'package:inkleaf/app/routes/open_with_handler.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'app/app.dart';
import 'app/core/services/app_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);

  // Supabase must be ready before the DI graph is built, because the auth
  // data source reads Supabase.instance.client.
  await _loadEnv();
  final supabaseUrl = _requireEnv('SUPABASE_URL');
  await Supabase.initialize(
    url: supabaseUrl,
    publishableKey: _requireEnv('SUPABASE_ANON_KEY'),
  );
  // Host only, so a wrong URL in .env is easy to spot without printing keys.
  debugPrint('[Supabase] initialized for host ${Uri.parse(supabaseUrl).host}');

  await AppService().start();
  OpenWithHandler.attach();
  // Not awaited: copying a large PDF must not hold up the first frame. The
  // handler waits for the splash before it opens the file.
  unawaited(IncomingPdfService().start());
  runApp(const App());
}

Future<void> _loadEnv() async {
  try {
    await dotenv.load(fileName: '.env');
  } catch (_) {
    throw StateError(
      'Could not load the .env file. Create a .env file in the project root '
      'with SUPABASE_URL and SUPABASE_ANON_KEY (it must also be listed under '
      'flutter > assets in pubspec.yaml).',
    );
  }
}

String _requireEnv(String key) {
  final value = dotenv.env[key];
  if (value == null || value.trim().isEmpty) {
    throw StateError('Missing $key in .env. Add a line like $key=<value>.');
  }
  return value;
}
