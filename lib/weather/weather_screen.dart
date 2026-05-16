import 'package:app_thoi_tiet/main.dart';
import 'package:flutter/material.dart';
import 'dart:ui'; // <--- BẮT BUỘC PHẢI CÓ DÒNG NÀY ĐỂ LÀM MỜ KÍNH (BLUR)
import '../weather/radar_screen.dart';
import '../settings/settings_screen.dart';
import '../search/search_screen.dart'; 

class WeatherScreen extends StatelessWidget {
  const WeatherScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        
        // 1. LẤY ĐƯỜNG DẪN ẢNH DỰA VÀO TRẠNG THÁI
        final bgImage = isDark ? 'assets/images/darkmode.png' : 'assets/images/lightmode.png';
        
        // Định nghĩa các màu chữ, nền thẻ
        final textColor = isDark ? Colors.white : Colors.black87;
        final subTextColor = isDark ? Colors.grey.shade300 : Colors.black87; 
        
        // MÀU KÍNH TRONG SUỐT CHO CÁC KHỐI
        final glassColor = isDark ? Colors.black.withOpacity(0.4) : Colors.white.withOpacity(0.4); 
        // Làm các thẻ nhỏ bên trong cũng mờ mờ cho tông xuyệt tông
        final itemBoxGlassColor = isDark ? Colors.white.withOpacity(0.1) : Colors.white.withOpacity(0.5);
        final borderColor = isDark ? Colors.white.withOpacity(0.1) : Colors.white.withOpacity(0.5);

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
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const SearchScreen()));
                },
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.location_on, color: textColor, size: 20),
                    const SizedBox(width: 4),
                    Text("London, UK", style: TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: textColor)),
                    const SizedBox(width: 2),
                    Icon(Icons.keyboard_arrow_down, color: textColor, size: 20),
                  ],
                ),
              ),
            ),
            actions: [
              IconButton(
                icon: Icon(Icons.menu, color: textColor),
                onPressed: () {
                  Navigator.push(context, MaterialPageRoute(builder: (context) => const SettingsScreen()));
                },
              ),
            ],
          ),

          floatingActionButton: FloatingActionButton.extended(
            onPressed: () {
              Navigator.push(context, MaterialPageRoute(builder: (context) => const RadarScreen()));
            },
            backgroundColor: isDark ? const Color(0xFF1E293B) : Colors.white,
            icon: const Icon(Icons.map_outlined, color: Colors.blue),
            label: const Text("Radar", style: TextStyle(color: Colors.blue, fontWeight: FontWeight.bold)),
          ),
          
          body: Stack(
            children: [
              // LỚP 0: ẢNH BACKGROUND NẰM DƯỚI CÙNG
              Positioned.fill(
                child: Image.asset(
                  bgImage, 
                  fit: BoxFit.cover, 
                ),
              ),

              // LỚP 1: Nửa trên màn hình
              SafeArea(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  children: [
                    const SizedBox(height: 20),
                    Text("16°", style: TextStyle(fontSize: 100, fontWeight: FontWeight.w500, color: textColor, height: 1.0)),
                    Text("Chủ yếu là mây", style: TextStyle(fontSize: 22, color: subTextColor)),
                    const SizedBox(height: 10),
                    Text("↑ 17°   ↓ 10°", style: TextStyle(fontSize: 16, color: subTextColor)),
                    const SizedBox(height: 30),
                    Container(
                      margin: const EdgeInsets.symmetric(horizontal: 20),
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        color: glassColor, 
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: borderColor), // Thêm tí viền cho giống kính
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _WeatherExtraInfo(icon: Icons.water_drop_outlined, value: "Mưa", title: "23%", isDark: isDark),
                          _WeatherExtraInfo(icon: Icons.air, value: "Gió", title: "14 km/h", isDark: isDark),
                          _WeatherExtraInfo(icon: Icons.wb_sunny_outlined, value: "UVI", title: "2", isDark: isDark),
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
                  // BẮT BUỘC PHẢI DÙNG ClipRRect ĐỂ BO GÓC LỚP BLUR KÍNH
                  return ClipRRect(
                    borderRadius: const BorderRadius.only(
                      topLeft: Radius.circular(40),
                      topRight: Radius.circular(40),
                    ),
                    child: BackdropFilter(
                      filter: ImageFilter.blur(sigmaX: 15.0, sigmaY: 15.0), // Chỉnh thông số này để tăng giảm độ mờ của kính
                      child: Container(
                        decoration: BoxDecoration(
                          color: glassColor, // Thay vì màu đặc, giờ nó là màu mờ trong suốt
                          border: Border(
                            top: BorderSide(color: borderColor, width: 1.5), // Viền sáng ở mép trên của kính
                          )
                        ),
                        child: ListView(
                          controller: scrollController, // Dòng này giúp list cuộn lên xuống mượt mà
                          padding: const EdgeInsets.all(20),
                          children: [
                            // Thanh gạt mỏng ở trên cùng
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
                            
                            Text("Dự báo theo giờ", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
                            const SizedBox(height: 15),
                            
                            // Cuộn ngang dự báo giờ
                            SizedBox(
                              height: 110,
                              child: ListView.builder(
                                scrollDirection: Axis.horizontal,
                                itemCount: 5,
                                itemBuilder: (context, index) {
                                  return _HourlyForecastItem(
                                    time: "0${index + 5}:00",
                                    temp: "${23 - index}°",
                                    icon: index == 0 ? Icons.wb_sunny : Icons.cloud,
                                    isDark: isDark,
                                  );
                                },
                              ),
                            ),
                            
                            const SizedBox(height: 20),
                            Text("14 ngày tới", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
                            const SizedBox(height: 15),

                            // Cục dự báo ngày mai (Tomorrow)
                            Container(
                              padding: const EdgeInsets.all(20),
                              decoration: BoxDecoration(
                                color: itemBoxGlassColor, // Cũng xài kính mờ luôn cho đồng bộ
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(color: borderColor),
                              ),
                              child: Row(
                                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                                children: [
                                  const Icon(Icons.cloudy_snowing, color: Colors.blue, size: 40),
                                  Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text("Ngày mai", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                                      Text("Mưa rào nhẹ", style: TextStyle(color: subTextColor)),
                                    ],
                                  ),
                                  Text("↑ 18°  ↓ 10°", style: TextStyle(fontWeight: FontWeight.bold, color: textColor)),
                                ],
                              ),
                            ),

                            const SizedBox(height: 20),
                            
                            // Bảng 4 chỉ số phụ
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

                            // Danh sách các ngày tiếp theo
                            _buildDailyCard("Thứ 3, 18 Th10", "Nắng đẹp", "↑ 17°  ↓ 7°", Icons.wb_sunny, Colors.orange, isDark),
                            const SizedBox(height: 10),
                            _buildDailyCard("Thứ 4, 19 Th10", "Nhiều mây", "↑ 15°  ↓ 8°", Icons.cloud, Colors.grey, isDark),
                            const SizedBox(height: 10),
                            _buildDailyCard("Thứ 5, 20 Th10", "Mưa dông", "↑ 12°  ↓ 5°", Icons.thunderstorm, Colors.blueGrey, isDark),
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
      },
    );
  }

  // Helper method: Cục hình vuông thông số
  Widget _buildSquareStat(IconData icon, Color iconColor, String title, String value, bool isDark) {
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.black54;

    return Column(
      children: [
        Icon(icon, color: iconColor, size: 30),
        const SizedBox(height: 8),
        Text(title, style: TextStyle(color: subTextColor, fontSize: 12)),
        Text(value, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
      ],
    );
  }

  // Helper method: Thanh dự báo từng ngày 
  Widget _buildDailyCard(String date, String status, String temp, IconData icon, Color iconColor, bool isDark) {
    final itemBoxGlassColor = isDark ? Colors.white.withOpacity(0.08) : Colors.white.withOpacity(0.4);
    final borderColor = isDark ? Colors.white.withOpacity(0.1) : Colors.white.withOpacity(0.5);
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
                  Text(date, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
                  Text(status, style: TextStyle(color: subTextColor, fontSize: 13)),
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

// Widget con: Cục thông tin phụ lớp trên
class _WeatherExtraInfo extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final bool isDark;

  const _WeatherExtraInfo({required this.icon, required this.title, required this.value, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade300 : Colors.black54;

    return Column(
      children: [
        Icon(icon, color: subTextColor),
        const SizedBox(height: 4),
        Text(title, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: textColor)),
        Text(value, style: TextStyle(fontSize: 12, color: subTextColor)),
      ],
    );
  }
}

// Widget con: Dự báo theo giờ
class _HourlyForecastItem extends StatelessWidget {
  final String time;
  final String temp;
  final IconData icon;
  final bool isDark;

  const _HourlyForecastItem({required this.time, required this.temp, required this.icon, required this.isDark});

  @override
  Widget build(BuildContext context) {
    final textColor = isDark ? Colors.white : Colors.black87;
    final subTextColor = isDark ? Colors.grey.shade400 : Colors.black54;

    return Padding(
      padding: const EdgeInsets.only(right: 25.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(time, style: TextStyle(color: subTextColor, fontSize: 12)),
          const SizedBox(height: 10),
          Icon(icon, color: Colors.orangeAccent, size: 28),
          const SizedBox(height: 10),
          Text(temp, style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18, color: textColor)),
        ],
      ),
    );
  }
}