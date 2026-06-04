import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:intl/intl.dart';
import 'package:weather/weather.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:shared_preferences/shared_preferences.dart';

class DailyDetailScreen extends StatefulWidget {
  final List<Weather> dailyData; 
  final bool isDark;
  

  const DailyDetailScreen({
    super.key,
    required this.dailyData,
    required this.isDark,
  });

  @override
  State<DailyDetailScreen> createState() => _DailyDetailScreenState();
}

class _DailyDetailScreenState extends State<DailyDetailScreen> {
  bool isCelsius = true;
  bool isKmh = true;
  bool isMm = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      isCelsius = prefs.getBool('isCelsius') ?? true;
      isKmh = prefs.getBool('isKmh') ?? true;
      isMm = prefs.getBool('isMm') ?? true;
    });
  }

  // Helper nhả Nhiệt độ
  int _getTemp(Temperature? temp) {
    if (temp == null) return 0;
    return (isCelsius ? temp.celsius?.round() : temp.fahrenheit?.round()) ?? 0;
  }

  // Helper nhả Tốc độ gió
  String _getWindSpeed(double? speedMs) {
    if (speedMs == null) return "0 ${isKmh ? 'km/h' : 'm/s'}";
    if (isKmh) {
      return "${(speedMs * 3.6).round()} km/h"; 
    } else {
      return "${speedMs.round()} m/s";
    }
  }

   String _getRain(double? rainMm) {
    double rain = rainMm ?? 0.0;
    if (isMm) {
      return "${rain.toStringAsFixed(1)} mm";
    } else {
      return "${(rain * 0.0393701).toStringAsFixed(2)} in";
    }
  }
  @override
  Widget build(BuildContext context) {
    final isDark = widget.isDark;
    final dailyData = widget.dailyData;
    // Lấy mốc thời tiết giữa trưa làm đại diện (nếu có), không thì lấy mốc đầu tiên
    Weather thoiTietDaiDien = widget.dailyData.first;
    for (var w in widget.dailyData) {
      if (w.date!.hour >= 11 && w.date!.hour <= 15) {
        thoiTietDaiDien = w;
        break;
      }
    }

    String dateStr = DateFormat('dd/MM/yyyy').format(thoiTietDaiDien.date!);
    String thuMay = DateFormat('EEEE', 'vi_VN').format(thoiTietDaiDien.date!);
    thuMay = thuMay[0].toUpperCase() + thuMay.substring(1);

    final bgImage = widget.isDark ? 'assets/images/darkmode.png' : 'assets/images/lightmode.png';
    final textColor = widget.isDark ? Colors.white : Colors.black87;
    final glassColor = widget.isDark ? Colors.black.withAlpha(102) : Colors.white.withAlpha(102);
    final borderColor = widget.isDark ? Colors.white.withAlpha(26) : Colors.white.withAlpha(128);
    final subTextColor = widget.isDark ? Colors.white70 : Colors.black54;

    return Scaffold(
      backgroundColor: Colors.transparent,
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: Icon(Icons.arrow_back_ios, color: textColor),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "$thuMay, $dateStr",
          style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Stack(
        children: [
          // 1. Ảnh nền giống hệt màn hình chính
          Positioned.fill(
            child: Image.asset(bgImage, fit: BoxFit.cover),
          ),
          
          // 2. Nội dung chi tiết
          SafeArea(
            child: Column(
              children: [
                const SizedBox(height: 20),
                
                // Icon và mô tả tổng quan
                Icon(
                  _getWeatherIcon(thoiTietDaiDien.weatherConditionCode),
                  color: _getWeatherIconColor(thoiTietDaiDien.weatherConditionCode),
                  size: 100,
                ),
                const SizedBox(height: 10),
                Text(
                  thoiTietDaiDien.weatherDescription ?? "Không rõ",
                  style: TextStyle(fontSize: 24, color: textColor, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 30),

                // Danh sách theo giờ của ngày hôm đó
                Expanded(
                  child: ClipRRect(
                    borderRadius: const BorderRadius.vertical(top: Radius.circular(40)),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: glassColor,
                          border: Border(top: BorderSide(color: borderColor, width: 1.5)),
                        ),
                        child: ListView(
                          physics: const BouncingScrollPhysics(),
                          children: [
                            Text(
                              "Diễn biến trong ngày",
                              style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor),
                            ),
                            const SizedBox(height: 25), // Tăng khoảng cách ra xíu
                            
                            // ==========================================
                            // BÊ NGUYÊN BIỂU ĐỒ ĐƯỜNG CONG VÀO ĐÂY
                            // ==========================================
                            Builder(
                              builder: (context) {
                                if (dailyData.isEmpty) return const SizedBox.shrink();

                                double chartMinY = 999;
                                double chartMaxY = -999;
                                List<FlSpot> spots = [];
                                
                                for (int i = 0; i < dailyData.length; i++) {
                                  double temp = _getTemp(widget.dailyData[i].temperature).toDouble();
                                  spots.add(FlSpot(i.toDouble(), temp));
                                  if (temp < chartMinY) chartMinY = temp;
                                  if (temp > chartMaxY) chartMaxY = temp;
                                }

                                final lineBarData = LineChartBarData(
                                  spots: spots,
                                  isCurved: true,
                                  color: Colors.blueAccent, // Đổi màu xanh cho khác màn chính
                                  barWidth: 4,
                                  isStrokeCapRound: true,
                                  dotData: const FlDotData(show: true),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    color: Colors.blueAccent.withAlpha(51), 
                                  ),
                                );

                                return SizedBox(
                                  height: 200, 
                                  child: LineChart(
                                    LineChartData(
                                      gridData: const FlGridData(show: false), 
                                      borderData: FlBorderData(show: false), 
                                      minX: 0,
                                      maxX: (dailyData.length - 1).toDouble(),
                                      minY: chartMinY - 3, 
                                      maxY: chartMaxY + 6, 
                                      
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
                                            reservedSize: 40, // Rút gọn icon mây mưa lại vì đã có list ở dưới
                                            interval: 1,
                                            getTitlesWidget: (value, meta) {
                                              int index = value.toInt();
                                              if (index >= 0 && index < dailyData.length) {
                                                final timeString = DateFormat('HH:mm').format(dailyData[index].date!);
                                                return Padding(
                                                  padding: const EdgeInsets.only(top: 10.0),
                                                  child: Text(timeString, style: TextStyle(color: subTextColor, fontSize: 12)),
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
                                                TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16),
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

                            // In ra các mốc giờ (0h, 3h, 6h, 9h...)
                            const SizedBox(height: 30),
                            
                            // Câu tóm tắt "chuẩn Apple"
                            Center(
                              child: Text(
                                // Sửa thành _getTemp và tự động hiện °C hay °F
                                "Tóm tắt: ${thoiTietDaiDien.weatherDescription ?? 'Không rõ'} với nhiệt độ cảm nhận khoảng ${_getTemp(thoiTietDaiDien.tempFeelsLike)}${isCelsius ? '°C' : '°F'}.",
                                style: TextStyle(fontSize: 15, color: textColor, fontStyle: FontStyle.italic),
                                textAlign: TextAlign.center,
                              ),
                            ),
                            
                            const SizedBox(height: 25),
                            
                            // LƯỚI BENTO BOX (2 hàng x 2 cột)
                            Row(
                              children: [
                                Expanded(
                                  child: _buildBentoBox(
                                    icon: Icons.umbrella, // Đổi icon thành cây dù
                                    title: "Lượng mưa", 
                                    // Tự động tìm lượng mưa trong 3h hoặc 1h qua
                                    value: _getRain(thoiTietDaiDien.rainLast3Hours ?? thoiTietDaiDien.rainLastHour), 
                                    iconColor: Colors.lightBlue, // Đổi màu xanh cho hợp với mưa
                                    bgColor: isDark ? Colors.white.withAlpha(13) : Colors.white.withAlpha(102),
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subTextColor: subTextColor,
                                  ),
                                ),
                                const SizedBox(width: 15),
                                Expanded(
                                  child: _buildBentoBox(
                                    icon: Icons.air,
                                    title: "Sức gió",
                                    value: _getWindSpeed(thoiTietDaiDien.windSpeed),
                                    iconColor: Colors.teal,
                                    bgColor: isDark ? Colors.white.withAlpha(13) : Colors.white.withAlpha(102),
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subTextColor: subTextColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 15),
                            Row(
                              children: [
                                Expanded(
                                  child: _buildBentoBox(
                                    icon: Icons.speed,
                                    title: "Áp suất",
                                    value: "${thoiTietDaiDien.pressure?.round() ?? 0} hPa",
                                    iconColor: Colors.deepPurpleAccent,
                                    bgColor: isDark ? Colors.white.withAlpha(13) : Colors.white.withAlpha(102),
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subTextColor: subTextColor,
                                  ),
                                ),
                                const SizedBox(width: 15),
                                Expanded(
                                  child: _buildBentoBox(
                                    icon: Icons.water_drop, // Đổi sang icon giọt nước
                                    title: "Độ ẩm",
                                    value: "${thoiTietDaiDien.humidity?.round() ?? 0}%", // Lấy đúng biến thoiTietDaiDien và ép %
                                    iconColor: Colors.blueAccent, // Đổi sang màu xanh dương dương của nước
                                    bgColor: isDark ? Colors.white.withAlpha(13) : Colors.white.withAlpha(102),
                                    borderColor: borderColor,
                                    textColor: textColor,
                                    subTextColor: subTextColor,
                                  ),
                                ),
                              ],
                            ),
                            const SizedBox(height: 20), // Đệm thêm xíu đáy cho đẹp
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // Copy nhanh 2 hàm Helper để xài luôn trong file này cho tiện
  IconData _getWeatherIcon(int? code) {
    if (code == null) return Icons.cloud;
    if (code >= 200 && code < 300) return Icons.thunderstorm;
    if (code >= 300 && code < 600) return Icons.water_drop;
    if (code >= 600 && code < 700) return Icons.ac_unit;
    if (code >= 700 && code < 800) return Icons.foggy;
    if (code == 800) return Icons.wb_sunny;
    return Icons.cloud;
  }

  Color _getWeatherIconColor(int? code) {
    if (code == null) return Colors.grey;
    if (code >= 200 && code < 300) return Colors.deepPurpleAccent;
    if (code >= 300 && code < 600) return Colors.blue;
    if (code >= 600 && code < 700) return Colors.lightBlueAccent;
    if (code >= 700 && code < 800) return Colors.blueGrey;
    if (code == 800) return Colors.orange;
    return Colors.grey;
  }
}

// Hàm tạo Hộp Bento vuông vức
  Widget _buildBentoBox({
    required IconData icon,
    required String title,
    required String value,
    required Color iconColor,
    required Color bgColor,
    required Color borderColor,
    required Color textColor,
    required Color subTextColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 25, horizontal: 15),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(25), // Bo góc sâu nhìn cho xịn
        border: Border.all(color: borderColor, width: 1.5),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, color: iconColor, size: 36), // Icon bự nằm giữa
          const SizedBox(height: 15),
          Text(
            value,
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: textColor),
          ),
          const SizedBox(height: 5),
          Text(
            title,
            style: TextStyle(fontSize: 14, color: subTextColor, fontWeight: FontWeight.w500),
          ),
        ],
      ),
    );
  }