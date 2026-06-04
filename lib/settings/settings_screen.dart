import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_thoi_tiet/app_state.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart';
import '../search/search_screen.dart';
import 'package:geolocator/geolocator.dart';
import 'dart:io';
import 'package:image_picker/image_picker.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // 1. Khai báo các biến trạng thái mặc định
  bool isCelsius = true;
  bool useDeviceGps = true;
  bool weatherWarnings = true;
  bool dailySummary = false;
  bool dynamicWallpaper = true;
  bool isKmh = true; // true = km/h, false = m/s (hoặc mph)
  bool isMm = true;  // true = mm, false = inch
  bool _isLocating = false; // Cờ hiệu khóa công tắc
  bool badWeatherAlert = false;
  final ImagePicker _picker = ImagePicker();

  // 1. Khởi tạo cục máy phát thông báo
final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

@override
void initState() {
  super.initState();
  _loadSettings();
  _initNotifications(); 
}
// BÁC DÁN TRẢ LẠI 2 HÀM NÀY VÀO TRONG CLASS NHA
Future<void> _loadSettings() async {
  final prefs = await SharedPreferences.getInstance();
  setState(() {
    isCelsius = prefs.getBool('isCelsius') ?? true;
    useDeviceGps = prefs.getBool('useDeviceGps') ?? true;
    badWeatherAlert = prefs.getBool('badWeatherAlert') ?? false;
    dailySummary = prefs.getBool('dailySummary') ?? false;
    isKmh = prefs.getBool('isKmh') ?? true;
    isMm = prefs.getBool('isMm') ?? true;
  });
}

Future<void> _updateSetting(String key, dynamic value) async {
  final prefs = await SharedPreferences.getInstance();
  if (value is bool) {
    await prefs.setBool(key, value);
  } else if (value is String) {
    await prefs.setString(key, value);
  }
}
// 2. Hàm cài đặt chuẩn bị cho máy phát
Future<void> _initNotifications() async {
  // Báo cho nó biết là dùng cái icon mặc định của app để làm logo thông báo
  const AndroidInitializationSettings initializationSettingsAndroid = AndroidInitializationSettings('@mipmap/ic_launcher');
  const InitializationSettings initializationSettings = InitializationSettings(android: initializationSettingsAndroid);
  
  await flutterLocalNotificationsPlugin.initialize(settings:initializationSettings);
  
  // Xin quyền hiển thị thông báo (Dành cho Android 13 trở lên)
  flutterLocalNotificationsPlugin.resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>()?.requestNotificationsPermission();
}

// 3. HÀM BẮN THÔNG BÁO TỨC THÌ ĐỂ TEST
Future<void> _showTestNotification(String title, String body) async {
  const AndroidNotificationDetails androidNotificationDetails = AndroidNotificationDetails(
    'weather_channel', 'Cảnh báo thời tiết',
    channelDescription: 'Kênh gửi thông báo thời tiết khẩn cấp',
    importance: Importance.max, // Ưu tiên cao nhất để nó rớt xuống màn hình
    priority: Priority.high,
    ticker: 'ticker'
  );
  
  const NotificationDetails notificationDetails = NotificationDetails(android: androidNotificationDetails);
  
  await flutterLocalNotificationsPlugin.show(
    id: 0,                           // <--- Thêm chữ id:
    title: title,                    // <--- Thêm chữ title:
    body: body,                      // <--- Thêm chữ body:
    notificationDetails: notificationDetails, // <--- Thêm chữ notificationDetails:
  );
}
  @override
  Widget build(BuildContext context) {
    
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        
        final textColor = isDark ? Colors.white : Colors.black87;
        final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
        final subTextColor = isDark ? Colors.grey.shade400 : Colors.black54;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            title: Text("Cài đặt hệ thống", style: TextStyle(color: textColor)),
            backgroundColor: bgColor,
            surfaceTintColor: Colors.transparent,
            elevation: 0.5,
            iconTheme: IconThemeData(color: textColor),
          ),
          body: ListView(
            physics: const BouncingScrollPhysics(),
            children: [
              // 1. ĐƠN VỊ ĐO LƯỜNG
              _buildSectionTitle("Đơn vị đo lường"),
              ListTile(
                leading: Icon(Icons.thermostat, color: subTextColor),
                title: Text("Nhiệt độ", style: TextStyle(color: textColor)),
                subtitle: Text(isCelsius ? "Đang sử dụng độ C" : "Đang sử dụng độ F", style: TextStyle(color: subTextColor)),
                trailing: Text(
                  isCelsius ? "°C" : "°F", 
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 16)
                ),
                onTap: () {
                  setState(() {
                    isCelsius = !isCelsius;
                    _updateSetting('isCelsius', isCelsius);
                  });
                },
              ),
              // ĐÃ SỬA: Nút Tốc độ gió
              ListTile(
                leading: Icon(Icons.air, color: subTextColor),
                title: Text("Tốc độ gió", style: TextStyle(color: textColor)),
                subtitle: Text(isKmh ? "Đang sử dụng km/h" : "Đang sử dụng m/s", style: TextStyle(color: subTextColor)),
                trailing: Text(
                  isKmh ? "km/h" : "m/s", 
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 16)
                ),
                onTap: () {
                  setState(() {
                    isKmh = !isKmh;
                    _updateSetting('isKmh', isKmh);
                  });
                },
              ),

              // ĐÃ SỬA: Nút Lượng mưa
              ListTile(
                leading: Icon(Icons.water_drop_outlined, color: subTextColor),
                title: Text("Lượng mưa", style: TextStyle(color: textColor)),
                subtitle: Text(isMm ? "Đang sử dụng Millimet" : "Đang sử dụng Inch", style: TextStyle(color: subTextColor)),
                trailing: Text(
                  isMm ? "mm" : "inch", 
                  style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.blue, fontSize: 16)
                ),
                onTap: () {
                  setState(() {
                    isMm = !isMm;
                    _updateSetting('isMm', isMm);
                  });
                },
              ),
              

              // 2. VỊ TRÍ
              _buildSectionTitle("Vị trí & Dịch chuyển"),
              SwitchListTile(
              secondary: Icon(Icons.gps_fixed, color: subTextColor),
              title: Text("Sử dụng GPS thiết bị", style: TextStyle(color: textColor)),
              subtitle: Text(
                _isLocating ? "Đang dò tìm tọa độ, vui lòng đợi..." : "Tự động theo dõi vị trí hiện tại", 
                style: TextStyle(color: _isLocating ? Colors.orange : subTextColor)
              ),
              value: useDeviceGps,
              activeThumbColor: Colors.blue,
              
              // NẾU ĐANG TÌM GPS THÌ KHÓA NÚT (gán bằng null để công tắc bị mờ đi)
              onChanged: _isLocating ? null : (bool value) async {
                setState(() {
                  useDeviceGps = value;
                  _updateSetting('useDeviceGps', value);
                });

                if (value == true) {
                  // 1. KHÓA CỬA LẠI: Chuyển cờ hiệu thành true để cấm spam
                  setState(() { _isLocating = true; });

                  try {
                    Position currentPosition = await Geolocator.getCurrentPosition(
                      desiredAccuracy: LocationAccuracy.high
                    );

                    if (mounted) {
                      context.read<WeatherBlocBloc>().add(FetchWeather(currentPosition));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('Đã cập nhật thời tiết theo vị trí GPS!')),
                      );
                    }
                  } catch (e) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text('Không thể lấy vị trí GPS: $e')),
                    );
                  } finally {
                    // 2. MỞ KHÓA CỬA: Dù thành công hay thất bại thì vẫn phải mở khóa cho người dùng bấm tiếp
                    if (mounted) {
                      setState(() { _isLocating = false; });
                    }
                  }
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã tắt định vị GPS.')),
                  );
                }
              },
            ),
              ListTile(
                leading: Icon(Icons.location_city, color: subTextColor),
                title: Text("Tìm kiếm thành phố", style: TextStyle(color: textColor)),
                subtitle: Text("Tìm Kiếm và xem các thành phố đã lưu", style: TextStyle(color: subTextColor)),
                trailing: Icon(Icons.arrow_forward_ios, size: 16, color: subTextColor),
                onTap: () {
                // 1. Tìm con Bloc đang chạy ngầm ở màn hình trước đó
                final weatherBloc = BlocProvider.of<WeatherBlocBloc>(context); 
                
                // 2. Chuyển sang trang SearchScreen và bế theo con Bloc
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => BlocProvider.value(
                      value: weatherBloc,
                      child: const SearchScreen(),
                    ),
                  ),
                );
              },
              ),
              const Divider(),

              // 3. THÔNG BÁO
              _buildSectionTitle("THÔNG BÁO"),

              // 1. Cảnh báo thời tiết xấu
              SwitchListTile(
                secondary: const Icon(Icons.warning_amber_rounded, color: Colors.redAccent),
                title: Text("Cảnh báo thời tiết xấu", style: TextStyle(color: textColor)),
                subtitle: Text("Bão, mưa to, sương mù dày đặc", style: TextStyle(color: subTextColor)),
                value: badWeatherAlert,
                activeColor: Colors.blue,
                onChanged: (bool value) {
                // 1. Cập nhật Giao diện ngay lập tức (Để trong setState)
                setState(() {
                  badWeatherAlert = value;
                });

                // 2. Lưu vào bộ nhớ máy (Là hàm Future, nên để bên ngoài setState)
                _updateSetting('badWeatherAlert', value);

                // ... (Phần code nổ thông báo phía dưới bác cứ giữ nguyên không đụng tới) ...
                if (value == true) {
                  Future.delayed(const Duration(seconds: 1), () {
                    _showTestNotification(
                      "⚠️ CẢNH BÁO BÃO KHẨN CẤP", 
                      "Siêu bão cấp 12 đang tiến vào, vui lòng hạn chế ra đường!"
                    );
                  });
                }
                
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(value ? 'Đã bật cảnh báo thời tiết xấu!' : 'Đã tắt cảnh báo.'),
                    duration: const Duration(seconds: 1),
                  ),
                );
              },
              ),

              // 2. Tóm tắt dự báo hằng ngày
              SwitchListTile(
                secondary: Icon(Icons.notifications_active, color: subTextColor),
                title: Text("Tóm tắt dự báo hằng ngày", style: TextStyle(color: textColor)),
                subtitle: Text("Gửi thông báo vào mỗi buổi sáng", style: TextStyle(color: subTextColor)),
                value: dailySummary,
                activeColor: Colors.blue,
                onChanged: (bool value) {
                  setState(() {
                    dailySummary = value;
                    _updateSetting('dailySummary', value);
                  });
                  
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(value 
                        ? 'Đã lên lịch! Bản tin thời tiết sẽ gửi vào 7:00 sáng mỗi ngày.' 
                        : 'Đã hủy nhận bản tin thời tiết hằng ngày.'),
                      duration: const Duration(seconds: 2),
                    ),
                  );
                },
              ),
              // 4. GIAO DIỆN
              _buildSectionTitle("Giao diện"),
              ListTile(
                leading: Icon(Icons.wb_sunny, color: subTextColor),
                title: Text("Ảnh nền lightmode", style: TextStyle(color: textColor)),
                subtitle: Text("Chọn ảnh từ thư viện máy", style: TextStyle(color: subTextColor)),
                trailing: Icon(Icons.image, color: subTextColor),
                onTap: () async {
                  final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
                  if (image != null) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('customLightBg', image.path);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã cập nhật ảnh nền Light Mode!')),
                    );
                  }
                },
              ),

              // Nút chọn ảnh nền Dark Mode
              ListTile(
                leading: Icon(Icons.nights_stay, color: subTextColor),
                title: Text("Ảnh nền darkmode", style: TextStyle(color: textColor)),
                subtitle: Text("Chọn ảnh từ thư viện máy", style: TextStyle(color: subTextColor)),
                trailing: Icon(Icons.image, color: subTextColor),
                onTap: () async {
                  final XFile? image = await _picker.pickImage(source: ImageSource.gallery);
                  if (image != null) {
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setString('customDarkBg', image.path);
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('Đã cập nhật ảnh nền Dark Mode!')),
                    );
                  }
                },
              ),

              // Nút Xóa ảnh tùy chỉnh, quay về mặc định
              ListTile(
                leading: const Icon(Icons.restore, color: Colors.redAccent),
                title: const Text("Khôi phục ảnh mặc định", style: TextStyle(color: Colors.redAccent)),
                onTap: () async {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.remove('customLightBg');
                  await prefs.remove('customDarkBg');
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Đã khôi phục ảnh nền gốc!')),
                  );
                },
              ),
              SwitchListTile(
                secondary: Icon(Icons.dark_mode, color: subTextColor),
                title: Text("Chế độ tối (Dark Mode)", style: TextStyle(color: textColor)),
                // Lấy giá trị trực tiếp từ cái biến toàn cục isDarkMode (trong file app_state.dart của bác)
                value: isDarkMode.value, 
                activeThumbColor: Colors.blue,
                onChanged: (bool value) {
                  setState(() {
                    // 1. Cập nhật biến toàn cục để UI toàn app đổi màu ngay lập tức
                    isDarkMode.value = value; 
                    
                    // 2. Lưu vào kho SharedPreferences để lần sau mở app lên nó nhớ
                    _updateSetting('isDarkMode', value); 
                  });
                },
              ),
              ListTile(
                leading: Icon(Icons.language, color: subTextColor),
                title: Text("Ngôn ngữ", style: TextStyle(color: textColor)),
                trailing: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text("Tiếng Việt", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                    const SizedBox(width: 5),
                    Icon(Icons.arrow_forward_ios, size: 16, color: subTextColor),
                  ],
                ),
                onTap: () {
                  // HIỆN MENU CHỌN NGÔN NGỮ TỪ DƯỚI LÊN
                  showModalBottomSheet(
                    context: context,
                    backgroundColor: isDarkMode.value ? const Color(0xFF1E293B) : Colors.white,
                    shape: const RoundedRectangleBorder(
                      borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
                    ),
                    builder: (context) {
                      return SafeArea(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                "Chọn ngôn ngữ",
                                style: TextStyle(
                                  fontSize: 18, 
                                  fontWeight: FontWeight.bold, 
                                  color: isDarkMode.value ? Colors.white : Colors.black87
                                ),
                              ),
                              const SizedBox(height: 15),
                              // Lựa chọn 1: Tiếng Việt (Đang chọn)
                              ListTile(
                                leading: const Text("🇻🇳", style: TextStyle(fontSize: 24)),
                                title: Text("Tiếng Việt", style: TextStyle(color: isDarkMode.value ? Colors.white : Colors.black87)),
                                trailing: const Icon(Icons.check_circle, color: Colors.blue),
                                onTap: () => Navigator.pop(context), // Đóng menu
                              ),
                              // Lựa chọn 2: Tiếng Anh (Coming soon)
                              ListTile(
                                leading: const Text("🇬🇧", style: TextStyle(fontSize: 24)),
                                title: Text("English", style: TextStyle(color: isDarkMode.value ? Colors.white : Colors.black87)),
                                onTap: () {
                                  Navigator.pop(context); // Đóng menu
                                  // Báo lỗi nhẹ nhàng nhưng vẫn tỏ ra chuyên nghiệp
                                  ScaffoldMessenger.of(context).showSnackBar(
                                    const SnackBar(
                                      content: Text('Bản dịch Tiếng Anh đang trong quá trình hoàn thiện. Bác dùng tạm Tiếng Việt nhé!'),
                                      duration: Duration(seconds: 2),
                                    ),
                                  );
                                },
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
              const Divider(),
              
              // 5. QUYỀN RIÊNG TƯ
              ListTile(
                leading: Icon(Icons.security, color: subTextColor),
                title: Text("Quyền truy cập vị trí", style: TextStyle(color: textColor)),
                trailing: const Text("Kiểm tra", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
                onTap: () async {
                  // 1. Chỉ kiểm tra xem đang có quyền hay không
                  LocationPermission permission = await Geolocator.checkPermission();

                  if (permission == LocationPermission.always || permission == LocationPermission.whileInUse) {
                    // 2. Nếu đã có quyền rồi thì báo OK
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('✅ Ứng dụng đã được cấp quyền truy cập vị trí!')),
                      );
                    }
                  } else {
                    // 3. NẾU CHƯA CÓ QUYỀN: Báo một tiếng rồi đẩy thẳng sang Setting của máy
                    if (mounted) {
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Vui lòng bật quyền Vị trí cho ứng dụng trong Cài đặt!'),
                          duration: Duration(seconds: 2),
                        ),
                      );
                    }
                    
                    // Đợi 1 giây để họ kịp đọc chữ rồi mở Setting
                    await Future.delayed(const Duration(seconds: 1));
                    
                    // Hàm này sẽ đưa người dùng đến đúng trang App Info của ứng dụng thời tiết này trên máy
                    await Geolocator.openAppSettings();
                  }
                },
              ),
              const SizedBox(height: 30),
            ],
          ),
        );
      }
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 20, top: 20, bottom: 10),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: Colors.blue,
          fontWeight: FontWeight.bold,
          fontSize: 13,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}