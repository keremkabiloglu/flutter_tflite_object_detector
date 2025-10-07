import 'package:flutter/material.dart';
import 'package:get/get.dart';

import 'screens/home_screen/controller/hom_screen_binding.dart';
import 'screens/home_screen/view/home_screen.dart';

void main() {
  runApp(const MainApp());
}

class MainApp extends StatelessWidget {
  const MainApp({super.key});

  @override
  Widget build(BuildContext context) {
    return GetMaterialApp(
      initialRoute: HomeScreen.routeName,
      getPages: [
        GetPage(
          name: HomeScreen.routeName,
          page: () => const HomeScreen(),
          binding: HomScreenBinding(),
        ),
      ],
    );
  }
}
