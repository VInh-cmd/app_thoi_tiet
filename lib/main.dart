import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart'; 
import 'package:app_thoi_tiet/app_state.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:ui';
import 'weather/weather_screen.dart';
import 'search/search_screen.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';


void main() async {
  // 1. Dòng này bắt buộc phải có khi hàm main biến thành async
  WidgetsFlutterBinding.ensureInitialized(); 
  
  // 2. Tải bộ từ điển tiếng Việt (vi_VN) vào hệ thống
  await initializeDateFormatting('vi_VN', null); 

  // ===============================================================
  // 3. KHỞI TẠO THƯ VIỆN THÔNG BÁO (THUỐC GIẢI CHO LỖI NULL)
  // ===============================================================
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  
  // Cấu hình Icon mặc định cho Android (lấy icon app mặc định)
  const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  
  // Gộp cấu hình lại
  const InitializationSettings initializationSettings = InitializationSettings(
    android: initializationSettingsAndroid,
  );
  
  // Kích hoạt!
  await flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);
  // ===============================================================
  
  // 4. Sau khi tải xong mới chạy app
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
    // 1. ĐƯA BLOC PROVIDER LÊN NGOÀI CÙNG LUÔN
    return BlocProvider<WeatherBlocBloc>(
      create: (context) => WeatherBlocBloc(),
      child: ValueListenableBuilder<bool>(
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
            
            // 2. CHỖ NÀY GIỜ CHỈ CÒN AppEntry TRẦN TRỤI THÔI
            home: const AppEntry(), 
          );
        },
      ),
    );
  }
}

class AppEntry extends StatefulWidget {
  const AppEntry({super.key});

  @override
  State<AppEntry> createState() => _AppEntryState();
}

class _AppEntryState extends State<AppEntry> {
  late Future<Position> _positionFuture;
  bool _weatherRequested = false;

  @override
  void initState() {
    super.initState();
    _positionFuture = _determinePosition().timeout(
      const Duration(seconds: 12),
      onTimeout: () => throw Exception('Không nhận được vị trí sau 12 giây. Vui lòng thử lại hoặc tìm bằng tên thành phố.'),
    );
  }

  void _retryLocation() {
    setState(() {
      _positionFuture = _determinePosition().timeout(
        const Duration(seconds: 12),
        onTimeout: () => throw Exception('Không nhận được vị trí sau 12 giây. Vui lòng thử lại hoặc tìm bằng tên thành phố.'),
      );
      _weatherRequested = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    final isDark = isDarkMode.value;

    return BlocBuilder<WeatherBlocBloc, WeatherBlocState>(
      builder: (context, state) {
        
        // 1. NẾU BLOC ĐÃ CÓ DATA (Do tìm tay hoặc GPS đã load xong trước đó)
        // -> Dẹp hết mọi lỗi lầm, cho vào thẳng giao diện Thời tiết
        if (state is WeatherBlocSuccess) {
          final manualPosition = Position(
            latitude: state.weather.latitude ?? 0.0,
            longitude: state.weather.longitude ?? 0.0,
            timestamp: DateTime.now(),
            accuracy: 0.0, altitude: 0.0, heading: 0.0, speed: 0.0, speedAccuracy: 0.0,
            altitudeAccuracy: 0.0, headingAccuracy: 0.0,
          );
          return WeatherScreen(position: manualPosition);
        }

        // 2. NẾU CHƯA CÓ DATA -> Mới chạy Future Builder để ép hỏi GPS
        return FutureBuilder<Position>(
          future: _positionFuture,
          builder: (context, snap) {
            
            // Đang chờ lấy GPS
            if (snap.connectionState == ConnectionState.waiting) {
              return Scaffold(
                backgroundColor: isDark ? const Color(0xFF0B131E) : Colors.white,
                body: Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const CircularProgressIndicator(color: Colors.blue),
                      const SizedBox(height: 20),
                      Text('Đang lấy vị trí GPS ...', style: TextStyle(color: isDark ? Colors.white70 : Colors.black87)),
                      const SizedBox(height: 24),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.search),
                        label: const Text('Tìm bằng tên thành phố'),
                        onPressed: () {
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchScreen()));
                        },
                      ),
                    ],
                  ),
                ),
              );
            }

            // Có tọa độ GPS -> Gửi cho Bloc đi load API
            if (snap.hasData) {
              if (!_weatherRequested) {
                _weatherRequested = true;
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (mounted) {
                    context.read<WeatherBlocBloc>().add(FetchWeather(snap.data!));
                  }
                });
              }
              // CHÚ Ý CHỖ NÀY: Trả về một màn hình chờ tạm (Loading) để Bloc làm việc, 
              // chứ KHÔNG trả về WeatherScreen ngay để tránh lỗi trùng lặp Widget.
              // Khi Bloc load xong, nó sẽ tự động nhảy lên cái if(state is WeatherBlocSuccess) ở trên cùng.
              return const Scaffold(
                backgroundColor: Colors.black,
                body: Center(child: CircularProgressIndicator(color: Colors.orange)),
              );
            }

            // GPS BỊ LỖI / TỪ CHỐI -> Hiện màn hình báo lỗi
            final errorText = snap.error?.toString() ?? 'Không xác định';
            final isLocationDeniedForever = errorText.contains('vĩnh viễn') || errorText.contains('deniedForever');

            return Scaffold(
              backgroundColor: isDark ? const Color(0xFF0B131E) : Colors.white,
              appBar: AppBar(
                title: const Text('Thời tiết'),
                backgroundColor: isDark ? const Color(0xFF0B131E) : Colors.white,
                foregroundColor: isDark ? Colors.white : Colors.black,
                elevation: 0,
              ),
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.location_off, size: 90, color: isDark ? Colors.white70 : Colors.black54),
                      const SizedBox(height: 24),
                      Text('Không lấy được vị trí GPS', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: isDark ? Colors.white : Colors.black87)),
                      const SizedBox(height: 14),
                      Text(errorText, textAlign: TextAlign.center, style: TextStyle(color: isDark ? Colors.white70 : Colors.black54, fontSize: 16)),
                      const SizedBox(height: 28),
                      ElevatedButton.icon(
                        icon: const Icon(Icons.refresh),
                        label: const Text('Thử lại vị trí'),
                        onPressed: _retryLocation,
                      ),
                      const SizedBox(height: 12),
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(backgroundColor: Colors.white, foregroundColor: Colors.blue),
                        icon: const Icon(Icons.search),
                        label: const Text('Tìm bằng tên thành phố'),
                        onPressed: () {
                          // Bác tìm tay ở đây, khi nào Bloc trả về Success, nó sẽ phá vỡ cái Scaffold lỗi này!
                          Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchScreen()));
                        },
                      ),
                      if (isLocationDeniedForever) ...[
                        const SizedBox(height: 12),
                        TextButton(
                          onPressed: () async => await Geolocator.openAppSettings(),
                          child: const Text('Mở cài đặt ứng dụng'),
                        ),
                      ],
                    ],
                  ),
                ),
              ),
            );
          },
        );
      },
    );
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
}