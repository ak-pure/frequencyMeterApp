import 'package:flutter/material.dart';

import 'app_rotues.dart';
import 'frequancy_monitor_app_new.dart';
import 'usb_serial_monitor_app.dart';

void main()
{
  runApp(MyApp(),);
}

class MyApp extends StatelessWidget
{
  const MyApp({super.key});

  @override
  Widget build(BuildContext context)
  {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      routes: AppRoutes.getRoutes,
      initialRoute: AppRoutes.getInitialRoute,
      title: 'Monitor App',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.blue),
        useMaterial3: true,
      ),
    );
  }
}

class HomeScreen extends StatelessWidget
{
  static const String routeName = '/';
  const HomeScreen({super.key,});

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      appBar: AppBar(),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children:
          [
            ElevatedButton(
              onPressed: () {Navigator.of(context).pushNamed(FrequencyMonitorScreen.routeName);},
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.all(Colors.blue),
                shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),),
              ),
              child: Text(
                'Frequancy Monitor',
                style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.w500,),),),
            SizedBox(height: 24,),
            ElevatedButton(
              onPressed: () {Navigator.of(context).pushNamed(USBSerialMonitorApp.routeName);},
              style: ButtonStyle(
                backgroundColor: WidgetStateProperty.all(Colors.indigo),
                shape: WidgetStateProperty.all(RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),),
              ),
              child: Text(
                'USB Serial Monitor',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}