import 'package:flutter/material.dart';
import 'package:frequancymeter/main.dart';
import 'package:frequancymeter/usb_serial_monitor_app.dart';

import 'frequancy_monitor_app_new.dart';

class AppRoutes
{
  static final Map<String, Widget Function(BuildContext)> _routes =
  {
    HomeScreen.routeName: (_) => const HomeScreen(),
    FrequencyMonitorScreen.routeName: (_) => const FrequencyMonitorScreen(),
    USBSerialMonitorApp.routeName: (_) => const USBSerialMonitorApp(),
  };

  static const String _initialRoute = '/';

  static Map<String, Widget Function(BuildContext)> get getRoutes
  {
    return _routes;
  }

  static String get getInitialRoute
  {
    return _initialRoute;
  }
}
