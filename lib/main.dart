import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import 'app_state.dart';
import 'config.dart';
import 'screens/home_screen.dart';
import 'screens/login_screen.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  final state = AppState();
  await state.load();
  runApp(ChangeNotifierProvider.value(value: state, child: const FlowareApp()));
}

class FlowareApp extends StatelessWidget {
  const FlowareApp({super.key});

  @override
  Widget build(BuildContext context) {
    final st = context.read<AppState>();
    return MaterialApp(
      title: AppConfig.appName,
      debugShowCheckedModeBanner: false,
      theme: buildTheme(),
      scaffoldMessengerKey: st.messengerKey,
      navigatorKey: st.navigatorKey,
      home: Selector<AppState, bool>(
        selector: (_, s) => s.signedIn,
        builder: (_, signedIn, __) => signedIn ? const HomeScreen() : const LoginScreen(),
      ),
    );
  }
}
