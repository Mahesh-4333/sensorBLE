import 'package:flutter/material.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:ground_sensor_app/flashscreen.dart';
import 'package:ground_sensor_app/sensor_page.dart';
import 'package:ground_sensor_app/sensor_page_copy1.dart';
//import 'home_page.dart';
import 'firebase_options.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  runApp(MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ScreenUtilInit(
      designSize: Size(360, 690),
      builder: (_, __) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          title: 'Env Monitor',
          theme: ThemeData(primarySwatch: Colors.blue),
          //home: HomePage(),
          initialRoute: '/',
          routes: {
            '/': (context) => Flashscreen(),
            '/homepage': (context) => HomePage(),
          },
        );
      },
    );
  }
}
