import 'package:flutter/material.dart';
import 'dart:ui'; // Thư viện để dùng ImageFilter cho hiệu ứng mờ nền
import 'weather/weather_screen.dart'; 
import 'package:flutter/gestures.dart';

final ValueNotifier<bool> isDarkMode = ValueNotifier(false);
void main() {
  runApp(const MyApp());
}

class MyCustomScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch, // Dành cho điện thoại
        PointerDeviceKind.mouse, // Dành cho chuột trên Web/PC
        PointerDeviceKind.trackpad, // Dành cho touchpad Laptop
      };
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        return MaterialApp(
          debugShowCheckedModeBanner: false,
          scrollBehavior: MyCustomScrollBehavior(),
          // 3. Khai báo Theme để các màn hình tự động đổi nền/chữ theo Mode
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: Colors.white,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF0B131E), // Màu xanh đen như ảnh của bạn
          ),
          home: const WeatherScreen(),
        );
      },
    );

    
  }
}