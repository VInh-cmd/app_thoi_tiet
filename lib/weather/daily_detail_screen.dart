import 'package:flutter/material.dart';
import 'dart:ui';
import 'package:intl/intl.dart';
import 'package:weather/weather.dart';

class DailyDetailScreen extends StatelessWidget {
  final List<Weather> dailyData; // Nhận toàn bộ data của ngày đó
  final bool isDark;

  const DailyDetailScreen({
    super.key,
    required this.dailyData,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    // Lấy mốc thời tiết giữa trưa làm đại diện (nếu có), không thì lấy mốc đầu tiên
    Weather thoiTietDaiDien = dailyData.first;
    for (var w in dailyData) {
      if (w.date!.hour >= 11 && w.date!.hour <= 15) {
        thoiTietDaiDien = w;
        break;
      }
    }

    String dateStr = DateFormat('dd/MM/yyyy').format(thoiTietDaiDien.date!);
    String thuMay = DateFormat('EEEE', 'vi_VN').format(thoiTietDaiDien.date!);
    thuMay = thuMay[0].toUpperCase() + thuMay.substring(1);

    final bgImage = isDark ? 'assets/images/darkmode.png' : 'assets/images/lightmode.png';
    final textColor = isDark ? Colors.white : Colors.black87;
    final glassColor = isDark ? Colors.black.withOpacity(0.4) : Colors.white.withOpacity(0.4);
    final borderColor = isDark ? Colors.white.withOpacity(0.1) : Colors.white.withOpacity(0.5);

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
                            const SizedBox(height: 15),
                            
                            // In ra các mốc giờ (0h, 3h, 6h, 9h...)
                            ...dailyData.map((hourlyData) {
                              String timeStr = DateFormat('HH:mm').format(hourlyData.date!);
                              return Container(
                                margin: const EdgeInsets.only(bottom: 15),
                                padding: const EdgeInsets.all(15),
                                decoration: BoxDecoration(
                                  color: isDark ? Colors.white.withOpacity(0.05) : Colors.white.withOpacity(0.4),
                                  borderRadius: BorderRadius.circular(15),
                                  border: Border.all(color: borderColor),
                                ),
                                child: Row(
                                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                  children: [
                                    Text(timeStr, style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold, color: textColor)),
                                    Row(
                                      children: [
                                        Icon(Icons.water_drop, color: Colors.blue, size: 16),
                                        const SizedBox(width: 4),
                                        Text("${hourlyData.humidity?.round() ?? 0}%", style: TextStyle(color: textColor)),
                                        const SizedBox(width: 15),
                                        Icon(Icons.air, color: Colors.grey, size: 16),
                                        const SizedBox(width: 4),
                                        Text("${hourlyData.windSpeed?.round() ?? 0} m/s", style: TextStyle(color: textColor)),
                                      ],
                                    ),
                                    Row(
                                      children: [
                                        Icon(
                                          _getWeatherIcon(hourlyData.weatherConditionCode),
                                          color: _getWeatherIconColor(hourlyData.weatherConditionCode),
                                        ),
                                        const SizedBox(width: 10),
                                        Text(
                                          "${hourlyData.temperature?.celsius?.round() ?? '--'}°",
                                          style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                                        ),
                                      ],
                                    ),
                                  ],
                                ),
                              );
                            }),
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