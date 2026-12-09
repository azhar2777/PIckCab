import 'dart:convert';
import 'dart:ui';
import 'package:flutter_localizations/flutter_localizations.dart' as flutter_localizations;
import 'package:material_ui/material_ui.dart';
import 'package:flutter/material.dart' as legacy;

import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:pickcab_partner/services/AnrReportService.dart';
import 'package:pickcab_partner/services/presence_service.dart';

import 'Notificationcheck/notificationservicene.dart';
import 'splash_screen.dart';
import 'notificationservice/notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Error Handling
  FlutterError.onError = (FlutterErrorDetails details) {
    FlutterError.presentError(details);

    AnrReportService.saveError(
      details.exception.toString(),
      details.stack?.toString() ?? '',
    );
  };
  PlatformDispatcher.instance.onError = (error, stack) {
    AnrReportService.saveError(
      error.toString(),
      stack.toString(),
    );

    return true;
  };

  // Set Edge yto Edge support
  await SystemChrome.setEnabledSystemUIMode(
    SystemUiMode.edgeToEdge,
  );
  // Initialize Firebase
  await Firebase.initializeApp();

  // Initialize notification service
  await NotificationServiceNew().init();

  /// Handle terminated state properly
  // RemoteMessage? initialMessage =
  //     await FirebaseMessaging.instance.getInitialMessage();
  //
  // if (initialMessage != null) {
  //   NotificationServiceNew().handleInitialMessage(initialMessage);
  // }
 Get.put<PresenceService>(
    PresenceService(),
    permanent: true,
  );
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  final RouteObserver<ModalRoute<void>> routeObserver = RouteObserver<ModalRoute<void>>();

  MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      initialRoute: "splashscreen",

      routes: {
        "splashscreen": (context) => SplashScreen(),
      },

      theme: legacy.ThemeData(
        colorScheme: legacy.ColorScheme.fromSeed(
          seedColor: legacy.Colors.deepPurple,
        ),
        useMaterial3: true,
      ),

      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        flutter_localizations.GlobalWidgetsLocalizations.delegate,
        flutter_localizations.GlobalCupertinoLocalizations.delegate,
      ],

      supportedLocales: const [
        Locale('en', 'US'),
        Locale('hi', 'IN'),
      ],

      debugShowCheckedModeBanner: false,
    );
  }
}
