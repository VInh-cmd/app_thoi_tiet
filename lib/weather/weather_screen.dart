import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'dart:ui'; // BẮT BUỘC PHẢI CÓ DÒNG NÀY ĐỂ LÀM MỜ KÍNH (BLUR)
import 'package:flutter_bloc/flutter_bloc.dart'; // Thư viện BLoC
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart'; // Dùng để format ngày giờ
import 'package:latlong2/latlong.dart';
import '../weather/daily_detail_screen.dart';
import 'package:fl_chart/fl_chart.dart';
// Nhớ import các màn hình và file BLoC/Data của bạn vào đây
import '../weather/radar_screen.dart';
import '../settings/settings_screen.dart';
import '../search/search_screen.dart';
import 'package:app_thoi_tiet/app_state.dart';
import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart';
import 'package:weather/weather.dart'; // Khai báo đối tượng Weather

class WeatherScreen extends StatelessWidget {
  final Position position;

  const WeatherScreen({super.key, required this.position});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        // 1. LẤY ĐƯỜNG DẪN ẢNH DỰA VÀO TRẠNG THÁI
        final bgImage = isDark
            ? 'assets/images/darkmode.png'
            : 'assets/images/lightmode.png';

        // Định nghĩa các màu chữ, nền thẻ
        final textColor = isDark ? Colors.white : Colors.black87;
        final subTextColor = isDark ? Colors.grey.shade300 : Colors.black87;

        // MÀU KÍNH TRONG SUỐT CHO CÁC KHỐI
        final glassColor = isDark
            ? Colors.black.withValues(alpha: 0.4)
            : Colors.white.withValues(alpha: 0.4);
        final itemBoxGlassColor = isDark
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.5);
        final borderColor = isDark
            ? Colors.white.withValues(alpha: 0.1)
            : Colors.white.withValues(alpha: 0.5);

        // ĐÂY RỒI: BLOC BUILDER BỌC BÊN NGOÀI
        return BlocBuilder<WeatherBlocBloc, WeatherBlocState>(
          builder: (context, state) {
            // 1. NẾU ĐANG TẢI MẠNG -> Hiện vòng tròn xoay xoay
            if (state is WeatherBlocLoading) {
              return Scaffold(
                backgroundColor: isDark ? const Color(0xFF0B131E) : Colors.white,
                body: Center(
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
              );
            }

            // 2. NẾU LỖI -> Hiện câu chửi :v
            if (state is WeatherBlocFailure) {
            return Scaffold(
              backgroundColor: const Color(0xFF0F172A), // Nền màu tối nhìn cho ngầu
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
                      
                      // Nút bấm để mở lại màn hình tìm kiếm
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
                          // Bấm vào đây thì dắt tay thằng BLoC sang lại màn hình Search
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

            // 3. NẾU THÀNH CÔNG -> HIỆN GIAO DIỆN KÍNH MỜ
            if (state is WeatherBlocSuccess) {
              final dataThoiTiet = state.weather;           // Thời tiết hiện tại 
              final ngayMai = state.tomorrowWeather;        // Thời tiết ngày mai
              final danhSachDuBao = state.forecastList;     // Danh sách 5 ngày
              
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
                        // Lấy cái BLoC hiện tại đang dùng
                        final weatherBloc = BlocProvider.of<WeatherBlocBloc>(context); 
                        
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) {
                              // Dắt tay nó sang màn hình Search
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
                          // Chống tràn viền chữ (Overflow)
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
                      onPressed: () {
                        Navigator.push(
                          context,
                          MaterialPageRoute(
                            builder: (context) => const SettingsScreen(),
                          ),
                        );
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
                            builder: (context) => RadarScreen(position: position),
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
                    // LỚP 0: ẢNH BACKGROUND NẰM DƯỚI CÙNG
                    Positioned.fill(
                      child: Image.asset(bgImage, fit: BoxFit.cover),
                    ),

                    // LỚP 1: Nửa trên màn hình
                    // LỚP 1: Nửa trên màn hình (ĐÃ ĐƯỢC ĐỘ LẠI UI)
                    SafeArea(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.center,
                        children: [
                          const SizedBox(height: 20),

                          // Nhiệt độ khổng lồ
                          Text(
                            "${dataThoiTiet.temperature?.celsius?.round() ?? '--'}°",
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

                          // Cao/Thấp
                          Text(
                            "↑ ${dataThoiTiet.tempMax?.celsius?.round() ?? '--'}°   ↓ ${dataThoiTiet.tempMin?.celsius?.round() ?? '--'}°",
                            style: TextStyle(fontSize: 16, color: subTextColor),
                          ),
                          
                          const SizedBox(height: 15),

                          // ĐÂY RỒI! Câu quote quan tâm người dùng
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
                          
                          // Khung thông số được nâng cấp với vạch phân cách
                          Container(
                            margin: const EdgeInsets.symmetric(horizontal: 20),
                            padding: const EdgeInsets.symmetric(vertical: 20), // Tăng padding dọc lên cho thoáng
                            decoration: BoxDecoration(
                              color: glassColor,
                              borderRadius: BorderRadius.circular(25), // Bo góc tròn trịa hơn
                              border: Border.all(color: borderColor, width: 1.5), // Viền rõ nét hơn chút
                            ),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceEvenly, // Đổi sang spaceEvenly cho đều
                              children: [
                                _WeatherExtraInfo(
                                  icon: Icons.water_drop_outlined,
                                  value: "Độ ẩm",
                                  title: "${dataThoiTiet.humidity?.round() ?? 0}%",
                                  isDark: isDark,
                                ),
                                
                                // Vạch kẻ dọc chia cắt số 1
                                Container(
                                  height: 40,
                                  width: 1,
                                  color: borderColor, // Tái sử dụng màu viền kính mờ
                                ),

                                _WeatherExtraInfo(
                                  icon: Icons.air,
                                  value: "Gió",
                                  title: "${dataThoiTiet.windSpeed?.round() ?? 0} m/s",
                                  isDark: isDark,
                                ),

                                // Vạch kẻ dọc chia cắt số 2
                                Container(
                                  height: 40,
                                  width: 1,
                                  color: borderColor,
                                ),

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

                    // LỚP 2: THANH KÉO TỪ DƯỚI LÊN (HIỆU ỨNG KÍNH MỜ)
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
                            filter: ImageFilter.blur(
                              sigmaX: 15.0,
                              sigmaY: 15.0,
                            ),
                            child: Container(
                              decoration: BoxDecoration(
                                color: glassColor,
                                border: Border(
                                  top: BorderSide(
                                    color: borderColor,
                                    width: 1.5,
                                  ),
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
                                        color: isDark
                                            ? Colors.white54
                                            : Colors.black26,
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                  ),

                                  Text(
                                    "Dự báo theo giờ",
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: textColor,
                                    ),
                                  ),
                                  const SizedBox(height: 15),

                                  // DỰ BÁO THEO GIỜ LẤY TỪ LIST 5 NGÀY
                                  // BẮT ĐẦU VẼ BIỂU ĐỒ ĐƯỜNG CONG NHIỆT ĐỘ
                                  
                                  Builder(
                                    builder: (context) {
                                      // 1. Lấy tối đa 8 mốc thời gian (24 tiếng)
                                      int count = danhSachDuBao.length > 8 ? 8 : danhSachDuBao.length;
                                      if (count == 0) return const SizedBox.shrink();

                                      // 2. Tìm Min Max
                                      double chartMinY = 999;
                                      double chartMaxY = -999;
                                      List<FlSpot> spots = [];
                                      
                                      for (int i = 0; i < count; i++) {
                                        double temp = danhSachDuBao[i].temperature?.celsius ?? 0;
                                        spots.add(FlSpot(i.toDouble(), temp));
                                        if (temp < chartMinY) chartMinY = temp;
                                        if (temp > chartMaxY) chartMaxY = temp;
                                      }

                                      // 3. Tách biến lineBarData ra ngoài để cấu hình Tooltip luôn hiển thị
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
                                        height: 210, // Tăng chiều cao lên để chứa mấy con số lơ lửng
                                        child: LineChart(
                                          LineChartData(
                                            gridData: const FlGridData(show: false), 
                                            borderData: FlBorderData(show: false), 
                                            minX: 0,
                                            maxX: (count - 1).toDouble(),
                                            minY: chartMinY - 3, 
                                            maxY: chartMaxY + 6, // Nâng trần nhà lên cao thêm 6 độ để không cắt mất chữ
                                            
                                            // ÉP NHIỆT ĐỘ LUÔN HIỂN THỊ TRÊN TẤT CẢ CÁC ĐIỂM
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
                                                            // Tôi lấy luôn hàm màu gốc để icon mây màu xám, icon mưa màu xanh cho nghệ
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
                                            
                                            // ĐỘ LẠI TOOLTIP: Làm tàng hình cái hộp nền
                                            lineTouchData: LineTouchData(
                                              enabled: false, // Tắt cảm ứng vì chữ đã hiện chết rồi
                                              touchTooltipData: LineTouchTooltipData(
                                                getTooltipColor: (touchedSpot) => Colors.transparent, // Làm trong suốt cái hộp
                                                tooltipPadding: EdgeInsets.zero,
                                                tooltipMargin: 8, // Khoảng cách chữ bay lên so với dấu chấm
                                                getTooltipItems: (touchedSpots) {
                                                  return touchedSpots.map((spot) {
                                                    return LineTooltipItem(
                                                      "${spot.y.round()}°",
                                                      TextStyle(
                                                        color: textColor, // Chữ trắng/đen theo chế độ sáng tối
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
                                    style: TextStyle(
                                      fontWeight: FontWeight.bold,
                                      fontSize: 18,
                                      color: textColor,
                                    ),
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
                                          "${ngayMai.temperature?.celsius?.round() ?? '--'}°", 
                                          style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: textColor)
                                        ),
                                      ],
                                    ),
                                  ),

                                  const SizedBox(height: 20),

                                  // THÔNG SỐ KHẢ NĂNG MƯA, UVI...
                                  Row(
                                    mainAxisAlignment: MainAxisAlignment.spaceAround,
                                    children: [
                                      _buildSquareStat(Icons.umbrella, Colors.deepPurpleAccent, "Khả năng", "68%", isDark),
                                      _buildSquareStat(Icons.water_drop, Colors.blue, "Lượng mưa", "0.9mm", isDark),
                                      _buildSquareStat(Icons.air, Colors.grey, "Sức gió", "18km/h", isDark),
                                      _buildSquareStat(Icons.wb_sunny, Colors.orange, "UVI", "02", isDark),
                                    ],
                                  ),

                                  const SizedBox(height: 30),

                                  // ĐOẠN NÀY LỌC RA NHỮNG NGÀY TIẾP THEO VÀ TÍNH MIN/MAX
                                  Builder(
                                    builder: (context) {
                                      // 1. Gom nhóm tất cả dự báo 3 tiếng thành từng ngày riêng biệt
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

                                      // 2. Loại bỏ Hôm nay và Ngày mai ra khỏi danh sách (vì đã hiện ở trên rồi)
                                      String homNay = DateFormat('yyyy-MM-dd').format(DateTime.now());
                                      String ngayMai = DateFormat('yyyy-MM-dd').format(DateTime.now().add(const Duration(days: 1)));
                                      gomNgay.remove(homNay);
                                      gomNgay.remove(ngayMai);

                                      // 3. Quét từng ngày để tìm Min/Max thực sự
                                      return Column(
                                        children: gomNgay.entries.map((entry) {
                                          List<Weather> dsTrongNgay = entry.value;
                                          
                                          // Đặt biến lót đường để tìm Min/Max
                                          double dailyMin = 999;
                                          double dailyMax = -999;
                                          Weather thoiTietDaiDien = dsTrongNgay.first; // Tạm lấy mốc đầu làm đại diện

                                          for (var w in dsTrongNgay) {
                                            double min = w.tempMin?.celsius ?? 999;
                                            double max = w.tempMax?.celsius ?? -999;
                                            
                                            if (min < dailyMin) dailyMin = min;
                                            if (max > dailyMax) dailyMax = max;
                                            
                                            // Ưu tiên lấy mốc giữa trưa (11h-15h) làm Icon đại diện cho cả ngày
                                            if (w.date!.hour >= 11 && w.date!.hour <= 15) {
                                              thoiTietDaiDien = w;
                                            }
                                          }

                                          // Định dạng ngày tháng năm
                                          String dateStr = DateFormat('dd/MM').format(thoiTietDaiDien.date!); 
                                          String thuMay = DateFormat('EEEE', 'vi_VN').format(thoiTietDaiDien.date!); 
                                          // Viết hoa chữ cái đầu của Thứ (VD: "thứ năm" -> "Thứ Năm")
                                          thuMay = thuMay[0].toUpperCase() + thuMay.substring(1); 

                                          return Padding(
                                            
                                            padding: const EdgeInsets.only(bottom: 10.0),
                                            child: GestureDetector(
                                              onTap: () {
                                                Navigator.push(
                                                  context,
                                                  MaterialPageRoute(
                                                    builder: (context) => DailyDetailScreen(
                                                      dailyData: dsTrongNgay, // Ném toàn bộ data của ngày đó qua
                                                      isDark: isDark,
                                                    ),
                                                  ),
                                                );
                                              },
                                            child: _buildDailyCard(
                                              "$thuMay, $dateStr", 
                                              thoiTietDaiDien.weatherDescription ?? "Không rõ",
                                              "↑ ${dailyMax.round()}°   ↓ ${dailyMin.round()}°", // ĐÃ TÍNH RA SỐ CHUẨN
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
                                  const SizedBox(height: 20), // Tẹo không gian rỗng ở dưới cùng kéo cho dễ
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

            // 4. TRẠNG THÁI MẶC ĐỊNH (Initial) KHI CHƯA LÀM GÌ CẢ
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

  // Helper method: Cục hình vuông thông số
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
  
  // Helper method: Dịch mã API sang Màu sắc tương ứng của thời tiết
  Color _getWeatherIconColor(int? code) {
    if (code == null) return Colors.grey; // Lỗi thì màu xám
    if (code >= 200 && code < 300) return Colors.deepPurpleAccent; // Sấm sét màu tím
    if (code >= 300 && code < 600) return Colors.blue; // Mưa màu xanh
    if (code >= 600 && code < 700) return Colors.lightBlueAccent; // Tuyết màu xanh nhạt
    if (code >= 700 && code < 800) return Colors.blueGrey; // Sương mù màu xám xanh
    if (code == 800) return Colors.orange; // Nắng đẹp màu cam
    if (code > 800 && code <= 804) return Colors.grey; // Nhiều mây màu xám
    return Colors.grey; // Mặc định
  }

  // Helper method: Câu chào/Lời khuyên tự động theo thời tiết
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

  // Helper method: Dịch mã API sang Icon của Flutter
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

  // Helper method: Thanh dự báo từng ngày
  Widget _buildDailyCard(
    String date,
    String status,
    String temp,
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
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      fontSize: 16,
                      color: textColor,
                    ),
                  ),
                  Text(
                    status,
                    style: TextStyle(color: subTextColor, fontSize: 13),
                  ),
                ],
              ),
            ],
          ),
          Text(
            temp,
            style: TextStyle(fontWeight: FontWeight.bold, color: textColor),
          ),
        ],
      ),
    );
  }
}

// Widget con: Cục thông tin phụ lớp trên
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

