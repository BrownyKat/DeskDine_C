import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'app/deskdine_app.dart';
import 'core/services/customer_local_store.dart';
import 'core/services/local_session_store.dart';
import 'data/repositories/deskdine_repository.dart';
import 'state/deskdine_controller.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();

  runApp(
    ChangeNotifierProvider(
      create: (_) => DeskDineController(
        repository: SupabaseDeskDineRepository(),
        customerStore: SharedPreferencesCustomerLocalStore(),
        sessionStore: SharedPreferencesSessionStore(),
      )..bootstrap(),
      child: const DeskDineApp(),
    ),
  );
}
