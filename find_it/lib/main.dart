import 'package:cupertino_ui/cupertino_ui.dart' show GlobalCupertinoLocalizations;
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart' show GlobalWidgetsLocalizations;
import 'package:material_ui/material_ui.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:provider/provider.dart';

import 'app/router.dart';
import 'app/theme.dart';
import 'firebase_options.dart';
import 'providers/providers.dart';
import 'services/geocoding_service.dart';
import 'services/local_notifications.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await initializeDateFormatting('es');
  // Poppins va incluida en assets/google_fonts: la app no depende de internet para la tipografía.
  GoogleFonts.config.allowRuntimeFetching = false;
  SystemChrome.setPreferredOrientations([DeviceOrientation.portraitUp]);
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  await LocalNotifications.init();
  runApp(const FindItApp());
}

class FindItApp extends StatefulWidget {
  const FindItApp({super.key});

  @override
  State<FindItApp> createState() => _FindItAppState();
}

class _FindItAppState extends State<FindItApp> {
  final auth = AuthProvider();
  final notifications = NotificationsProvider();
  late final ChatProvider chats = ChatProvider(notifications);
  late final ItemsProvider items = ItemsProvider(notifications);
  final geocoding = GeocodingService();
  late final GoRouter router = buildRouter(auth);
  String? _lastEmail;

  @override
  void initState() {
    super.initState();
    auth.addListener(_onAuthChanged);
  }

  /// Al entrar o salir de una cuenta, cambia los avisos y chats que se escuchan.
  void _onAuthChanged() {
    final user = auth.user;
    if (user?.email == _lastEmail) return;
    _lastEmail = user?.email;
    notifications.setUser(user?.email);
    chats.setUser(user?.email);
    if (user != null) items.onLogin(user).catchError((Object _) {});
  }

  @override
  void dispose() {
    auth.removeListener(_onAuthChanged);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return MultiProvider(
      providers: [
        ChangeNotifierProvider.value(value: auth),
        ChangeNotifierProvider.value(value: items),
        ChangeNotifierProvider.value(value: notifications),
        ChangeNotifierProvider.value(value: chats),
        Provider<GeocodingService>.value(value: geocoding),
      ],
      child: MaterialApp.router(
        title: 'Find It',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        routerConfig: router,
        // Barra de estado oscura por defecto; las pantallas con fondo azul la cambian a clara.
        builder: (context, child) => AnnotatedRegion<SystemUiOverlayStyle>(value: darkStatusBar, child: child!),
        locale: const Locale('es'),
        supportedLocales: const [Locale('es'), Locale('en')],
        localizationsDelegates: const [
          GlobalMaterialLocalizations.delegate,
          GlobalWidgetsLocalizations.delegate,
          GlobalCupertinoLocalizations.delegate,
        ],
      ),
    );
  }
}

/// Atajo para el color de la barra de estado sobre fondos azules.
const lightStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.light,
  statusBarBrightness: Brightness.dark,
);
const darkStatusBar = SystemUiOverlayStyle(
  statusBarColor: Colors.transparent,
  statusBarIconBrightness: Brightness.dark,
  statusBarBrightness: Brightness.light,
);
