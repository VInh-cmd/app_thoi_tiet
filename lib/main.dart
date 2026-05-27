import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart'; 
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart'; 
import 'dart:ui'; 
import 'weather/weather_screen.dart'; 
import 'package:intl/date_symbol_data_local.dart';

final ValueNotifier<bool> isDarkMode = ValueNotifier(false);

void main() async {
  // 1. Dòng này bắt buộc phải có khi hàm main biến thành async
  WidgetsFlutterBinding.ensureInitialized(); 
  
  // 2. Tải bộ từ điển tiếng Việt (vi_VN) vào hệ thống
  await initializeDateFormatting('vi_VN', null); 
  
  // 3. Sau khi tải xong mới chạy app
  runApp(const MyApp());
}

class MyCustomScrollBehavior extends MaterialScrollBehavior {
  @override
  Set<PointerDeviceKind> get dragDevices => {
        PointerDeviceKind.touch, 
        PointerDeviceKind.mouse, 
        PointerDeviceKind.trackpad, 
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
          themeMode: isDark ? ThemeMode.dark : ThemeMode.light,
          theme: ThemeData(
            brightness: Brightness.light,
            scaffoldBackgroundColor: Colors.white,
          ),
          darkTheme: ThemeData(
            brightness: Brightness.dark,
            scaffoldBackgroundColor: const Color(0xFF0B131E), 
          ),
          
          // ĐÃ TÍCH HỢP FUTURE BUILDER LẤY GPS TỰ ĐỘNG
          home: FutureBuilder<Position>(
            future: _determinePosition(),
            builder: (context, snap) {
              // Nếu lấy GPS thành công
              if (snap.hasData) {
                return BlocProvider<WeatherBlocBloc>(
                  create: (context) => WeatherBlocBloc()..add(FetchWeather(snap.data!)),
                  child: const WeatherScreen(),
                );
              } 
              // Nếu người dùng từ chối cấp quyền hoặc chưa bật GPS
              else if (snap.hasError) {
                return Scaffold(
                  backgroundColor: isDark ? const Color(0xFF0B131E) : Colors.white,
                  body: Center(
                    child: Padding(
                      padding: const EdgeInsets.all(20.0),
                      child: Text(
                        "Lỗi vị trí: ${snap.error}\nVui lòng bật GPS và cấp quyền cho ứng dụng!",
                        textAlign: TextAlign.center,
                        style: TextStyle(color: isDark ? Colors.white : Colors.black),
                      ),
                    ),
                  ),
                );
              }
              // Trong lúc đang chờ định vị -> Hiện Loading xoay xoay
              return Scaffold(
                backgroundColor: isDark ? const Color(0xFF0B131E) : Colors.white,
                body: const Center(child: CircularProgressIndicator(color: Colors.blue)),
              );
            },
          ),
        );
      },
    );
  }
}

// BÊ NGUYÊN HÀM CỦA GÃ BẠN XUỐNG DƯỚI CÙNG FILE NÀY
Future<Position> _determinePosition() async {
  bool serviceEnabled;
  LocationPermission permission;

  serviceEnabled = await Geolocator.isLocationServiceEnabled();
  if (!serviceEnabled) {
    return Future.error('Dịch vụ vị trí đang tắt.');
  }

  permission = await Geolocator.checkPermission();
  if (permission == LocationPermission.denied) {
    permission = await Geolocator.requestPermission();
    if (permission == LocationPermission.denied) {
      return Future.error('Quyền vị trí bị từ chối.');
    }
  }

  if (permission == LocationPermission.deniedForever) {
    return Future.error('Quyền vị trí bị từ chối vĩnh viễn.');
  }

  return await Geolocator.getCurrentPosition();
}