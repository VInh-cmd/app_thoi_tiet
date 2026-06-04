import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:ui'; 
import 'package:flutter_bloc/flutter_bloc.dart'; 
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart'; 
import 'package:latlong2/latlong.dart';
import 'package:shared_preferences/shared_preferences.dart'; // THÊM DÒNG NÀY ĐỂ ĐỌC CÀI ĐẶT
import '../weather/daily_detail_screen.dart';
import 'package:fl_chart/fl_chart.dart';
import '../radar/radar_screen.dart';
import '../settings/settings_screen.dart';
import '../search/search_screen.dart';
import 'package:app_thoi_tiet/app_state.dart';
import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart';
import 'package:weather/weather.dart'; 
import 'dart:io';
import 'package:flutter_local_notifications/flutter_local_notifications.dart'; // ĐỂ APP HIỂU ĐƯỢC FILE ẢNH TỪ BỘ NHỚ MÁY

// 1. CHUYỂN THÀNH STATEFUL WIDGET ĐỂ LOAD TRẠNG THÁI CÀI ĐẶT
class WeatherScreen extends StatefulWidget {
  final Position position;

  const WeatherScreen({super.key, required this.position});

  @override
  State<WeatherScreen> createState() => _WeatherScreenState();
}

class _WeatherScreenState extends State<WeatherScreen> {
  // Biến lưu trạng thái độ C hay độ F
  bool isCelsius = true; 
  bool isKmh = true;
  bool isMm = true;
  String? customLightBg;
  String? customDarkBg;
  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  // Hàm móc vào kho lưu trữ để xem user đang chọn độ gì
  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isCelsius = prefs.getBool('isCelsius') ?? true;
      isKmh = prefs.getBool('isKmh') ?? true;
      isMm = prefs.getBool('isMm') ?? true;
      
      // ĐỌC ĐƯỜNG DẪN ẢNH TỪ KHO LÊN:
      customLightBg = prefs.getString('customLightBg');
      customDarkBg = prefs.getString('customDarkBg');
    });
  }
  // 1. Khai báo máy phát thông báo ở đây
  final FlutterLocalNotificationsPlugin flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();

  // 2. Hàm cheat: Bắn thông báo lấy data thật từ API (Chỉ bắn 1 lần 1 ngày)
  Future<void> _checkAndFireDailySummary(Weather weather) async {
    final prefs = await SharedPreferences.getInstance();
    
    // Check xem user có bật công tắc không
    final isDailyEnabled = prefs.getBool('dailySummary') ?? false;
    if (!isDailyEnabled) return; 

    // Lấy chuỗi ngày tháng của hôm nay (VD: "2026-06-04")
    final todayStr = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final lastSummaryDate = prefs.getString('lastSummaryDate') ?? '';

    // Nếu hôm nay chưa thông báo thì mới bắn
    //if (todayStr != lastSummaryDate) {
      // Đánh dấu là hôm nay đã bắn rồi, cấm spam
      //await prefs.setString('lastSummaryDate', todayStr);

      // TRÍCH XUẤT DATA THẬT TỪ API
      final temp = _getTemp(weather.temperature);
      final desc = weather.weatherDescription ?? 'Không rõ';
      final city = weather.areaName ?? 'Vị trí của bạn';

      const AndroidNotificationDetails androidDetails = AndroidNotificationDetails(
        'daily_summary', 'Tóm tắt hằng ngày',
        channelDescription: 'Bản tin thời tiết mỗi ngày',
        importance: Importance.high,
        priority: Priority.high,
      );
      const NotificationDetails platformDetails = NotificationDetails(android: androidDetails);

      // Nổ thông báo ting ting!
      await flutterLocalNotificationsPlugin.show(
        id: 1, // ID là 1 (khác với số 0 của báo bão để không bị đè nhau)
        title: "🌤️ Bản tin thời tiết hôm nay",
        body: "$city: $temp°, $desc. Chúc bạn một ngày tốt lành!",
        notificationDetails: platformDetails,
      );
    //}
  }
  // Hàm Helper: Tự động nhả ra độ C hoặc độ F dựa theo cài đặt
  int _getTemp(Temperature? temp) {
    if (temp == null) return 0;
    return (isCelsius ? temp.celsius?.round() : temp.fahrenheit?.round()) ?? 0;
  }
  // Hàm quy đổi Tốc độ gió (Mặc định API trả về m/s)
  String _getWindSpeed(double? speedMs) {
    if (speedMs == null) return "0 ${isKmh ? 'km/h' : 'm/s'}";
    if (isKmh) {
      return "${(speedMs * 3.6).round()} km/h"; // 1 m/s = 3.6 km/h
    } else {
      return "${speedMs.round()} m/s";
    }
  }

  // Hàm quy đổi Lượng mưa 
  String _getRain(double? rainMm) {
    double rain = rainMm ?? 0.0;
    if (isMm) {
      return "${rain.toStringAsFixed(1)} mm";
    } else {
      return "${(rain * 0.0393701).toStringAsFixed(2)} in"; // 1 mm = 0.039 inch
    }
  }
  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        // --- TẠO MỘT CÁI IMAGE PROVIDER KIỂM TRA ĐIỀU KIỆN ---
        ImageProvider bgProvider;

        if (isDark) {
          // Nếu là DarkMode: Check xem có đường dẫn ảnh custom không và file đó có thật sự tồn tại trong máy không
          if (customDarkBg != null && File(customDarkBg!).existsSync()) {
            bgProvider = FileImage(File(customDarkBg!));
          } else {
            bgProvider = const AssetImage('assets/images/darkmode.png');
          }
        } else {
          // Nếu là LightMode
          if (customLightBg != null && File(customLightBg!).existsSync()) {
            bgProvider = FileImage(File(customLightBg!));
          } else {
            bgProvider = const AssetImage('assets/images/lightmode.png');
          }
        }

        final textColor = isDark ? Colors.white : Colors.black87;
        final subTextColor = isDark ? Colors.grey.shade300 : Colors.black87;

        final glassColor = isDark
            ? Colors.black.withValues(alpha: 0.4)
            : Colors.white.withValues(alpha: 0.4);
        final itemBoxGlassColor = isDark
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.5);
        final borderColor = isDark
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.5);

        return BlocBuilder<WeatherBlocBloc, WeatherBlocState>(
          builder: (context, state) {
            // 1. TRẠNG THÁI LOADING
            if (state is WeatherBlocLoading) {
              return Scaffold(
                // Bác phải giữ nguyên cấu trúc nền hoặc bọc ngoài để tránh làm gãy cây Provider ở trên
                body: Stack(
                  children: [
                    // Giữ lại ảnh nền cũ nếu muốn, hoặc chỉ đơn giản là hiện con quay
                    Container(color: isDark ? const Color(0xFF0B131E) : Colors.white),
                    Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: const [
                          CircularProgressIndicator(color: Colors.blue),
                          SizedBox(height: 16),
                          Text(
                            'Đang tải dữ liệu thời tiết...',
                            style: TextStyle(color: Colors.blue, fontSize: 16),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              );
            }

            // 2. TRẠNG THÁI LỖI
            if (state is WeatherBlocFailure) {
            return Scaffold(
              backgroundColor: const Color(0xFF0F172A), 
              body: Center(
                child: Padding(
                  padding: const EdgeInsets.all(30.0),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.location_off_rounded, color: Colors.redAccent, size: 100),
                      const SizedBox(height: 20),
                      const Text(
                        "Không tìm thấy thành phố!",
                        style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold),
                      ),
                      const SizedBox(height: 15),
                      Text(
                        state.message,
                        style: const TextStyle(color: Colors.white70, fontSize: 16),
                        textAlign: TextAlign.center,
                      ),
                      const SizedBox(height: 40),
                      
                      ElevatedButton.icon(
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.blueAccent,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 25, vertical: 15),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
                        ),
                        icon: const Icon(Icons.search),
                        label: const Text("Tìm kiếm lại", style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
                        onPressed: () {
                          final weatherBloc = BlocProvider.of<WeatherBlocBloc>(context); 
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) {
                                return BlocProvider.value(
                                  value: weatherBloc,
                                  child: const SearchScreen(),
                                );
                              },
                            ),
                          );
                        },
                      )
                    ],
                  ),
                ),
              ),
            );
          }

            // 3. TRẠNG THÁI THÀNH CÔNG (HIỂN THỊ DỮ LIỆU)
            if (state is WeatherBlocSuccess) {
              final dataThoiTiet = state.weather;           
              final ngayMai = state.tomorrowWeather;        
              final danhSachDuBao = state.forecastList;   
              _checkAndFireDailySummary(dataThoiTiet);

              int maxTrongNgay = _getTemp(dataThoiTiet.tempMax);
              int minTrongNgay = _getTemp(dataThoiTiet.tempMin);  
              // Nếu lỡ bị OpenWeatherMap ép bằng nhau, ta tự đi tìm trong list dự báo theo giờ
              if (maxTrongNgay == minTrongNgay && danhSachDuBao.isNotEmpty) {
                double tempMaxFind = -999;
                double tempMinFind = 999;
                // Quét qua các mốc giờ gần nhất để tìm cực đại, cực tiểu
                int mocQuet = danhSachDuBao.length > 8 ? 8 : danhSachDuBao.length;
                for (int i = 0; i < mocQuet; i++) {
                  double t = _getTemp(danhSachDuBao[i].temperature).toDouble();
                  if (t > tempMaxFind) tempMaxFind = t;
                  if (t < tempMinFind) tempMinFind = t;
                }
                maxTrongNgay = tempMaxFind.round();
                minTrongNgay = tempMinFind.round();
              }
              
              return Scaffold(
                backgroundColor: Colors.transparent,
                extendBodyBehindAppBar: true,

                appBar: AppBar(
                  backgroundColor: Colors.transparent,
                  elevation: 0,
                  leadingWidth: 160,
                  leading: Padding(
                    padding: const EdgeInsets.only(left: 16.0),
                    child: GestureDetector(
                      onTap: () {
                        final weatherBloc = BlocProvider.of<WeatherBlocBloc>(context); 
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) {
                              return BlocProvider.value(
                                value: weatherBloc,
                                child: const SearchScreen(),
                              );
                            },
                          ),
                        );
                      },
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.location_on, color: textColor, size: 20),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              dataThoiTiet.areaName ?? "Vị trí không xác định",
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.bold,
                                color: textColor,
                              ),
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          const SizedBox(width: 2),
                          Icon(
                            Icons.keyboard_arrow_down,
                            color: textColor,
                            size: 20,
                          ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    IconButton(
                      icon: Icon(Icons.menu, color: textColor),
                      onPressed: () async {
                        // AWAIT ĐỂ CHỜ TRANG CÀI ĐẶT ĐÓNG LẠI THÌ SẼ CẬP NHẬT LẠI NHIỆT ĐỘ NGAY
                        await Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
                        _loadSettings(); // Tải lại xem user có đổi độ C sang F không
                      },
                    ),
                  ],
                ),

                floatingActionButton: Builder(
                  builder: (context) {
                    final bool mapSupported = kIsWeb ||
                        defaultTargetPlatform == TargetPlatform.android ||
                        defaultTargetPlatform == TargetPlatform.iOS ||
                        defaultTargetPlatform == TargetPlatform.windows ||
                        defaultTargetPlatform == TargetPlatform.linux ||
                        defaultTargetPlatform == TargetPlatform.macOS;
                    if (!mapSupported) {
                      return const SizedBox.shrink();
                    }
                    return FloatingActionButton.extended(
                      onPressed: () async {
                        final weatherBloc = context.read<WeatherBlocBloc>();
                        final messenger = ScaffoldMessenger.of(context);
                        final selectedLocation = await Navigator.push<LatLng?>(
                          context,
                          MaterialPageRoute(
                            builder: (context) => RadarScreen(position: widget.position), // Dùng widget.position vì chuyển sang stateful
                          ),
                        );
                        if (selectedLocation != null) {
                          weatherBloc.add(
                            FetchWeather(
                              Position(
                                latitude: selectedLocation.latitude,
                                longitude: selectedLocation.longitude,
                                timestamp: DateTime.now(),
                                altitude: 0.0,
                                accuracy: 0.0,
                                heading: 0.0,
                                speed: 0.0,
                                speedAccuracy: 0.0,
                                headingAccuracy: 0.0,
                                altitudeAccuracy: 0.0,
                              ),
                            ),
                          );
                          messenger.showSnackBar(
                            const SnackBar(
                              content: Text('Đang cập nhật thời tiết tại vị trí đã chọn...'),
                              duration: Duration(seconds: 2),
                            ),
                          );
                        }
                      },
                      backgroundColor: isDark
                          ? const Color(0xFF1E293B)
                          : Colors.white,
                      icon: const Icon(Icons.map_outlined, color: Colors.blue),
                      label: const Text(
                        "Radar",
                        style: TextStyle(
                          color: Colors.blue,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    );
                  },
                ),

                body: Stack(
                  children: [
                    // LỚP 0: ẢNH BACKGROUND
                    Positioned.fill(
                      child: Image(image: bgProvider, fit: BoxFit.cover),
                    ),

                    // LỚP 1: NỬA TRÊN MÀN HÌNH
                    SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 20),

                          // NHIỆT ĐỘ KHỔNG LỒ (ĐÃ ÁP DỤNG ĐỘ C / ĐỘ F)
                          Text(
                            "${_getTemp(dataThoiTiet.temperature)}°",
                            style: TextStyle(
                              fontSize: 100,
                              fontWeight: FontWeight.w500,
                              color: textColor,
                              height: 1.0,
                            ),
                          ),

                          // Trạng thái thời tiết
                          Text(
                            dataThoiTiet.weatherDescription ?? 'Không có dữ liệu',
                            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor),
                          ),

                          const SizedBox(height: 8),

                          // CAO/THẤP (ĐÃ ÁP DỤNG ĐỘ C / ĐỘ F)
                          Text(
                            "↑ $maxTrongNgay°   ↓ $minTrongNgay°",
                            style: TextStyle(fontSize: 16, color: subTextColor),
                          ),
                          
                          const SizedBox(height: 15),

                          // Câu quote
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
                            decoration: BoxDecoration(
                              color: glassColor,
                              borderRadius: BorderRadius.circular(20),
                              border: Border.all(color: borderColor),
                            ),
                            child: Text(
                              _getWeatherQuote(dataThoiTiet.weatherConditionCode),
                              style: TextStyle(color: textColor, fontStyle: FontStyle.italic, fontSize: 14),
                              textAlign: TextAlign.center,
                            ),
                          ),

                          const SizedBox(height: 30),
                          
                          // Khung thông số
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            padding: const EdgeInsets.symmetric(vertical: 20), 
                            decoration: BoxDecoration(
                              color: glassColor,
                              borderRadius: BorderRadius.circular(25), 
                              border: Border.all(color: borderColor, width: 1.5), 
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly, 
                              children: [
                                _WeatherExtraInfo(
                                  icon: Icons.umbrella_outlined,
                                  value: "Mưa",
                                  title: _getRain(dataThoiTiet.rainLastHour ?? dataThoiTiet.rainLast3Hours), // Gọi hàm quy đổi lượng mưa xịn của bác
                                  isDark: isDark,
                                ),
                                Container(height: 40, width: 1, color: borderColor),
                                _WeatherExtraInfo(
                                  icon: Icons.water_drop_outlined,
                                  value: "Độ ẩm",
                                  title: "${dataThoiTiet.humidity?.round() ?? 0}%",
                                  isDark: isDark,
                                ),
                                Container(height: 40, width: 1, color: borderColor),
                                _WeatherExtraInfo(
                                  icon: Icons.air,
                                  value: "Gió",
                                  title: _getWindSpeed(dataThoiTiet.windSpeed),
                                  isDark: isDark,
                                ),
                                Container(height: 40, width: 1, color: borderColor),
                                _WeatherExtraInfo(
                                  icon: Icons.speed,
                                  value: "Áp suất",
                                  title: "${dataThoiTiet.pressure?.round() ?? 0} hPa",
                                  isDark: isDark,
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),

                    // LỚP 2: THANH KÉO KÍNH MỜ
                    DraggableScrollableSheet(
                      initialChildSize: 0.45,
                      minChildSize: 0.45,
                      maxChildSize: 0.95,
                      builder: (context, scrollController) {
                        return ClipRRect(
                          borderRadius: const BorderRadius.only(
                            topLeft: Radius.circular(40),
                            topRight: Radius.circular(40),
                          ),
                          child: BackdropFilter(
                            filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
                            child: Container(
                              decoration: BoxDecoration(
                                color: glassColor,
                                border: Border(
                                  top: BorderSide(color: borderColor, width: 1.5),
                                ),
                              ),
                              child: ListView(
                                controller: scrollController,
                                padding: const EdgeInsets.all(20),
                                children: [
                                  Center(
                                    child: Container(
                                      width: 50,
                                      height: 5,
                                      margin: const EdgeInsets.only(bottom: 20),
                                      decoration: BoxDecoration(
                                        color: isDark ? Colors.white54 : Colors.black26,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),

                                  Text(
                                    "Dự báo theo giờ",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor),
                                  ),
                                  const SizedBox(height: 15),

                                  // BIỂU ĐỒ THEO GIỜ
                                  Builder(
                                    builder: (context) {
                                      int count = danhSachDuBao.length > 8 ? 8 : danhSachDuBao.length;
                                      if (count == 0) return const SizedBox.shrink();

                                      double chartMinY = 999;
                                      double chartMaxY = -999;
                                      List<FlSpot> spots = [];
                                      
                                      for (int i = 0; i < count; i++) {
                                        // ĐÃ ÁP DỤNG ĐỘ C/ ĐỘ F LÊN BIỂU ĐỒ
                                        double temp = _getTemp(danhSachDuBao[i].temperature).toDouble();
                                        spots.add(FlSpot(i.toDouble(), temp));
                                        if (temp < chartMinY) chartMinY = temp;
                                        if (temp > chartMaxY) chartMaxY = temp;
                                      }

                                      // Độ F nhảy số lớn hơn nên mình phải nới trần/sàn đồ thị rộng ra hơn Độ C một chút xíu
                                      double paddingY = isCelsius ? 5 : 10; 

                                      final lineBarData = LineChartBarData(
                                        spots: spots,
                                        isCurved: true,
                                        color: Colors.orangeAccent,
                                        barWidth: 4,
                                        isStrokeCapRound: true,
                                        dotData: const FlDotData(show: true),
                                        belowBarData: BarAreaData(
                                          show: true,
                                          color: Colors.orangeAccent.withAlpha(51), 
                                        ),
                                      );

                                      return SizedBox(
                                        height: 210, 
                                        child: LineChart(
                                          LineChartData(
                                            gridData: const FlGridData(show: false), 
                                            borderData: FlBorderData(show: false), 
                                            minX: 0,
                                            maxX: (count - 1).toDouble(),
                                            minY: chartMinY - (paddingY / 2), 
                                            maxY: chartMaxY + paddingY, 
                                            
                                            showingTooltipIndicators: spots.map((spot) {
                                              return ShowingTooltipIndicators([
                                                LineBarSpot(lineBarData, 0, spot),
                                              ]);
                                            }).toList(),

                                            titlesData: FlTitlesData(
                                              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                              leftTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                              bottomTitles: AxisTitles(
                                                sideTitles: SideTitles(
                                                  showTitles: true,
                                                  reservedSize: 60, 
                                                  interval: 1,
                                                  getTitlesWidget: (value, meta) {
                                                    int index = value.toInt();
                                                    if (index >= 0 && index < count) {
                                                      final hourly = danhSachDuBao[index];
                                                      final timeString = DateFormat('HH:mm').format(hourly.date!);
                                                      
                                                      return Padding(
                                                        padding: const EdgeInsets.only(top: 10.0),
                                                        child: Column(
                                                          mainAxisSize: MainAxisSize.min,
                                                          children: [
                                                            Icon(
                                                              _getWeatherIcon(hourly.weatherConditionCode),
                                                              color: _getWeatherIconColor(hourly.weatherConditionCode), 
                                                              size: 22,
                                                            ),
                                                            const SizedBox(height: 4),
                                                            Text(timeString, style: TextStyle(color: subTextColor, fontSize: 12)),
                                                          ],
                                                        ),
                                                      );
                                                    }
                                                    return const SizedBox.shrink();
                                                  },
                                                ),
                                              ),
                                            ),
                                            
                                            lineBarsData: [lineBarData],
                                            lineTouchData: LineTouchData(
                                              enabled: false, 
                                              touchTooltipData: LineTouchTooltipData(
                                                getTooltipColor: (touchedSpot) => Colors.transparent, 
                                                tooltipPadding: EdgeInsets.zero,
                                                tooltipMargin: 8, 
                                                getTooltipItems: (touchedSpots) {
                                                  return touchedSpots.map((spot) {
                                                    return LineTooltipItem(
                                                      "${spot.y.round()}°",
                                                      TextStyle(
                                                        color: textColor,
                                                        fontWeight: FontWeight.bold, 
                                                        fontSize: 16
                                                      ),
                                                    );
                                                  }).toList();
                                                },
                                              ),
                                            ),
                                          ),
                                        ),
                                      );
                                    }
                                  ),

                                  const SizedBox(height: 20),
                                  Text(
                                    "Dự báo 5 ngày tới",
                                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor),
                                  ),
                                  const SizedBox(height: 15),

                                  // CỤC DỰ BÁO NGÀY MAI
                                  Container(
                                    padding: const EdgeInsets.all(20),
                                    decoration: BoxDecoration(
                                      color: itemBoxGlassColor, 
                                      borderRadius: BorderRadius.circular(20),
                                      border: Border.all(color: borderColor),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                      children: [
                                        Icon(
                                            _getWeatherIcon(ngayMai.weatherConditionCode), 
                                            color: Colors.blueAccent, 
                                            size: 40
                                        ),
                                        Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text("Ngày mai", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                                            Text(
                                              ngayMai.weatherDescription ?? 'Không rõ', 
                                              style: TextStyle(color: subTextColor)
                                            ),
                                          ],
                                        ),
                                        Text(
                                          "${_getTemp(ngayMai.temperature)}°", 
                                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor)
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 20),

                                  // THÔNG SỐ KHẢ NĂNG MƯA
                                  Row(
                                          mainAxisAlignment: MainAxisAlignment.spaceAround,
                                          children: [
                                            _buildSquareStat(
                                              Icons.umbrella, 
                                              Colors.deepPurpleAccent, 
                                              "Khả năng", 
                                              // Dùng toán tử ép kiểu hoặc đọc trực tiếp từ JSON thô của mốc dự báo đầu tiên
                                              "${(((danhSachDuBao.isNotEmpty && danhSachDuBao[0].toJson()?['pop'] != null) 
                                                  ? (danhSachDuBao[0].toJson()?['pop'] as num).toDouble() 
                                                  : 0.0) * 100).round()}%", 
                                              isDark
                                            ),
                                            
                                            // ĐÃ LẤY LƯỢNG MƯA THẬT 1 GIỜ QUA TỪ API VÀ ÉP ĐƠN VỊ
                                            _buildSquareStat(Icons.water_drop, Colors.blue, "Lượng mưa", _getRain(dataThoiTiet.rainLastHour ?? dataThoiTiet.rainLast3Hours), isDark),
                                            
                                            // ĐÃ LẤY GIÓ THẬT TỪ API VÀ ÉP ĐƠN VỊ
                                            _buildSquareStat(Icons.air, Colors.grey, "Sức gió", _getWindSpeed(dataThoiTiet.windSpeed), isDark),
                                            
                                            _buildSquareStat(
                                              Icons.speed, 
                                              Colors.orange, 
                                              "Áp suất", 
                                              "${dataThoiTiet.pressure?.round() ?? 0} hPa", 
                                              isDark
                                            ),
                                          ],
                                  ),

                                  const SizedBox(height: 30),

                                  // DANH SÁCH CÁC NGÀY TIẾP THEO
                                  Builder(
                                    builder: (context) {
                                      Map<String, List<Weather>> gomNgay = {};
                                      for (var w in danhSachDuBao) {
                                        if (w.date != null) {
                                          String ngayKey = DateFormat('yyyy-MM-dd').format(w.date!);
                                          if (!gomNgay.containsKey(ngayKey)) {
                                            gomNgay[ngayKey] = [];
                                          }
                                          gomNgay[ngayKey]!.add(w);
                                        }
                                      }

                                      String homNay = DateFormat('yyyy-MM-dd').format(DateTime.now());
                                      String ngayMaiStr = DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 1)));
                                      gomNgay.remove(homNay);
                                      gomNgay.remove(ngayMaiStr);

                                      return Column(
                                        children: gomNgay.entries.map((entry) {
                                          List<Weather> dsTrongNgay = entry.value;
                                          
                                          double dailyMin = 999;
                                          double dailyMax = -999;
                                          Weather thoiTietDaiDien = dsTrongNgay.first; 

                                          for (var w in dsTrongNgay) {
                                            // ĐÃ ÁP DỤNG ĐỘ C/F VÀO DANH SÁCH 5 NGÀY
                                            double min = _getTemp(w.tempMin).toDouble();
                                            double max = _getTemp(w.tempMax).toDouble();
                                            
                                            if (min < dailyMin) dailyMin = min;
                                            if (max > dailyMax) dailyMax = max;
                                            
                                            if (w.date!.hour >= 11 && w.date!.hour <= 15) {
                                              thoiTietDaiDien = w;
                                            }
                                          }

                                          String dateStr = DateFormat('dd/MM').format(thoiTietDaiDien.date!); 
                                          String thuMay = DateFormat('EEEE', 'vi_VN').format(thoiTietDaiDien.date!); 
                                          thuMay = thuMay[0].toUpperCase() + thuMay.substring(1); 

                                          return Padding(
                                            padding: const EdgeInsets.only(bottom: 10.0),
                                            child: GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => DailyDetailScreen(
                                                      dailyData: dsTrongNgay, 
                                                      isDark: isDark,
                                                    ),
                                                  ),
                                                );
                                              },
                                              child: _buildDailyCard(
                                                "$thuMay, $dateStr", 
                                                thoiTietDaiDien.weatherDescription ?? "Không rõ",
                                                "↑ ${dailyMax.round()}°   ↓ ${dailyMin.round()}°", 
                                                "${thoiTietDaiDien.humidity?.round() ?? 0}%",
                                                _getWeatherIcon(thoiTietDaiDien.weatherConditionCode),
                                                _getWeatherIconColor(thoiTietDaiDien.weatherConditionCode), 
                                                isDark,
                                              ),
                                            ),
                                          );
                                        }).toList(),
                                      );
                                    }
                                  ),
                                  const SizedBox(height: 20), 
                                ],
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              );
            }

            // 4. TRẠNG THÁI MẶC ĐỊNH
            return const Scaffold(
              backgroundColor: Colors.black,
              body: Center(
                child: CircularProgressIndicator(color: Colors.blue),
              ),
            );
          },
        );
      },
    );
  }

  // --- CÁC HÀM HELPER GIỮ NGUYÊN BÊN DƯỚI NÀY ---
  Widget _buildSquareStat(
    IconData icon,
    Color iconColor,
    String title,
    String value,
    bool isDark,
  ) {
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.black54;

    return Column(
      children: [
        Icon(icon, color: iconColor, size: 30),
        const SizedBox(height: 8),
        Text(title, style: TextStyle(color: subTextColor, fontSize: 12)),
        Text(
          value,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: textColor,
          ),
        ),
      ],
    );
  }
  
  Color _getWeatherIconColor(int? code) {
    if (code == null) return Colors.grey; 
    if (code >= 200 && code < 300) return Colors.deepPurpleAccent; 
    if (code >= 300 && code < 600) return Colors.blue; 
    if (code >= 600 && code < 700) return Colors.lightBlueAccent; 
    if (code >= 700 && code < 800) return Colors.blueGrey; 
    if (code == 800) return Colors.orange; 
    if (code > 800 && code <= 804) return Colors.grey; 
    return Colors.grey; 
  }

  String _getWeatherQuote(int? code) {
    if (code == null) return "Chúc bạn một ngày tốt lành!";
    if (code >= 200 && code < 300) return "Có sấm chớp, tìm nơi trú ẩn an toàn nhé!";
    if (code >= 300 && code < 600) return "Trời đổ mưa rồi, ra đường nhớ mang ô ☔";
    if (code >= 600 && code < 700) return "Mặc thật ấm nhé, ngoài trời đang rất lạnh 🧣";
    if (code >= 700 && code < 800) return "Tầm nhìn hạn chế do sương mù, đi cẩn thận!";
    if (code == 800) return "Nắng đẹp rực rỡ, một ngày tuyệt vời để ra ngoài ☀️";
    if (code > 800 && code <= 804) return "Trời nhiều mây, không khí cực kỳ mát mẻ ☁️";
    return "Thời tiết thay đổi, nhớ chú ý sức khỏe nhé!";
  }

  IconData _getWeatherIcon(int? code) {
    if (code == null) return Icons.cloud; 
    if (code >= 200 && code < 300) return Icons.thunderstorm; 
    if (code >= 300 && code < 400) return Icons.cloudy_snowing; 
    if (code >= 500 && code < 600) return Icons.water_drop; 
    if (code >= 600 && code < 700) return Icons.ac_unit; 
    if (code >= 700 && code < 800) return Icons.foggy; 
    if (code == 800) return Icons.wb_sunny; 
    if (code > 800 && code <= 804) return Icons.cloud; 
    return Icons.cloud; 
  }

  Widget _buildDailyCard(
    String date,
    String status,
    String temp,
    String humidity,
    IconData icon,
    Color iconColor,
    bool isDark,
  ) {
    final itemBoxGlassColor = isDark
        ? Colors.white.withValues(alpha: 0.08)
        : Colors.white.withValues(alpha: 0.4);
    final borderColor = isDark
        ? Colors.white.withValues(alpha: 0.1)
        : Colors.white.withValues(alpha: 0.5);
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.black54;

return Container(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
      decoration: BoxDecoration(
        color: itemBoxGlassColor,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: borderColor),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              Icon(icon, color: iconColor, size: 30),
              const SizedBox(width: 15),
              Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    date,
                    style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor),
                  ),
                  
                  // 2. SỬA LẠI CHỖ HIỂN THỊ STATUS THÀNH 1 ROW ĐỂ CHỨA THÊM ĐỘ ẨM
                  Row(
                    children: [
                      Text(status, style: TextStyle(color: subTextColor, fontSize: 13)),
                      const SizedBox(width: 10),
                      const Icon(Icons.water_drop, color: Colors.blueAccent, size: 12),
                      const SizedBox(width: 2),
                      Text(humidity, style: const TextStyle(color: Colors.blueAccent, fontSize: 13, fontWeight: FontWeight.bold)),
                    ],
                  ),
                ],
              ),
            ],
          ),
          Text(temp, style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
        ],
      ),
    );
  }
}

class _WeatherExtraInfo extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final bool isDark;

  const _WeatherExtraInfo({
    required this.icon,
    required this.title,
    required this.value,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade300 : Colors.black54;

    return Column(
      children: [
        Icon(icon, color: subTextColor),
        const SizedBox(height: 4),
        Text(
          title,
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 16,
            color: textColor,
          ),
        ),
        Text(value, style: TextStyle(fontSize: 12, color: subTextColor)),
      ],
    );
  }
}