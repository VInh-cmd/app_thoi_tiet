import 'package:app_thoi_tiet/main.dart';
import 'package:flutter/material.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // Bọc toàn bộ Scaffold bằng ValueListenableBuilder để nó ăn theo màu nền chung
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        
        // Màu chữ và nền tự động đổi
        final textColor = isDark ? Colors.white : Colors.black87;
        final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
        final subTextColor = isDark ? Colors.grey.shade400 : Colors.black54;

        return Scaffold(
          backgroundColor: bgColor, // Đã bỏ màu trắng gán cứng
          appBar: AppBar(
            title: Text("Cài đặt hệ thống", style: TextStyle(color: textColor)),
            backgroundColor: bgColor, // Đã bỏ màu trắng gán cứng
            surfaceTintColor: Colors.transparent,
            elevation: 0.5,
            iconTheme: IconThemeData(color: textColor), // Đổi màu nút Back
          ),
          body: ListView(
            children: [
              // 1. ĐƠN VỊ ĐO LƯỜNG
              _buildSectionTitle("Đơn vị đo lường"),
              ListTile(
                leading: Icon(Icons.thermostat, color: subTextColor),
                title: Text("Nhiệt độ", style: TextStyle(color: textColor)),
                subtitle: Text("Chưa qua Mỹ nên xài độ C", style: TextStyle(color: subTextColor)),
                trailing: const Text("°C", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                onTap: () {},
              ),
              ListTile(
                leading: Icon(Icons.air, color: subTextColor),
                title: Text("Tốc độ gió", style: TextStyle(color: textColor)),
                trailing: const Text("km/h", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                onTap: () {},
              ),
              ListTile(
                leading: Icon(Icons.water_drop_outlined, color: subTextColor),
                title: Text("Lượng mưa", style: TextStyle(color: textColor)),
                trailing: const Text("mm", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                onTap: () {},
              ),
              const Divider(),

              // 2. VỊ TRÍ
              _buildSectionTitle("Vị trí & Dịch chuyển"),
              SwitchListTile(
                secondary: Icon(Icons.gps_fixed, color: subTextColor),
                title: Text("Sử dụng GPS thiết bị", style: TextStyle(color: textColor)),
                subtitle: Text("Tự động theo dõi vị trí hiện tại", style: TextStyle(color: subTextColor)),
                value: true, 
                onChanged: (bool value) {},
              ),
              ListTile(
                leading: Icon(Icons.location_city, color: subTextColor),
                title: Text("Quản lý thành phố", style: TextStyle(color: textColor)),
                subtitle: Text("Dành cho hệ du hành tâm trí", style: TextStyle(color: subTextColor)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {},
              ),
              const Divider(),

              // 3. THÔNG BÁO
              _buildSectionTitle("Thông báo (Chống úp sọt)"),
              SwitchListTile(
                secondary: const Icon(Icons.warning_amber_rounded, color: Colors.red),
                title: Text("Cảnh báo thời tiết xấu", style: TextStyle(color: textColor)),
                subtitle: Text("Bão, mưa to, nắng cháy da", style: TextStyle(color: subTextColor)),
                value: true, 
                onChanged: (bool value) {},
              ),
              SwitchListTile(
                secondary: Icon(Icons.notifications_active, color: subTextColor),
                title: Text("Tóm tắt dự báo hằng ngày", style: TextStyle(color: textColor)),
                value: false, 
                onChanged: (bool value) {},
              ),
              const Divider(),

              // 4. GIAO DIỆN
              _buildSectionTitle("Giao diện"),
              
              // CÔNG TẮC XỊN ĐÃ ĐƯỢC CHUYỂN VỀ ĐÚNG CHỖ NÀY !!!
              SwitchListTile(
                secondary: Icon(Icons.dark_mode, color: subTextColor),
                title: Text("Chế độ tối (Dark Mode)", style: TextStyle(color: textColor)),
                value: isDark, // Lấy giá trị thật từ biến global
                onChanged: (bool value) {
                  isDarkMode.value = value; // Cập nhật biến global khi gạt
                },
              ),

              SwitchListTile(
                secondary: Icon(Icons.wallpaper, color: subTextColor),
                title: Text("Đổi hình nền theo thời tiết", style: TextStyle(color: textColor)),
                subtitle: Text("Nhìn app xấu đau hơn dính mưa", style: TextStyle(color: subTextColor)),
                value: true, 
                onChanged: (bool value) {},
              ),
              ListTile(
                leading: Icon(Icons.language, color: subTextColor),
                title: Text("Ngôn ngữ", style: TextStyle(color: textColor)),
                trailing: const Text("Tiếng Việt", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                onTap: () {},
              ),
              const Divider(),

              // 5. CẬP NHẬT & DỮ LIỆU
              _buildSectionTitle("Tiết kiệm Pin & Data"),
              ListTile(
                leading: Icon(Icons.update, color: subTextColor),
                title: Text("Tần suất làm mới", style: TextStyle(color: textColor)),
                trailing: const Text("Mỗi 1 giờ", style: TextStyle(fontWeight: FontWeight.bold, color: Colors.blue)),
                onTap: () {},
              ),
              SwitchListTile(
                secondary: Icon(Icons.wifi, color: subTextColor),
                title: Text("Chỉ tải dữ liệu qua Wi-Fi", style: TextStyle(color: textColor)),
                value: false, 
                onChanged: (bool value) {},
              ),
              ListTile(
                leading: Icon(Icons.cloud_sync, color: subTextColor),
                title: Text("Nguồn dữ liệu", style: TextStyle(color: textColor)),
                subtitle: Text("OpenWeatherMap", style: TextStyle(color: subTextColor)),
                trailing: const Icon(Icons.arrow_forward_ios, size: 16),
                onTap: () {},
              ),
              const Divider(),

              // 6. QUYỀN RIÊNG TƯ
              _buildSectionTitle("Quyền riêng tư"),
              ListTile(
                leading: Icon(Icons.security, color: subTextColor),
                title: Text("Quyền truy cập vị trí", style: TextStyle(color: textColor)),
                trailing: const Text("Chỉ khi dùng app", style: TextStyle(color: Colors.grey)),
                onTap: () {},
              ),
              SwitchListTile(
                secondary: Icon(Icons.analytics_outlined, color: subTextColor),
                title: Text("Gửi dữ liệu chẩn đoán", style: TextStyle(color: textColor)),
                subtitle: Text("Giúp dev fix bug", style: TextStyle(color: subTextColor)),
                value: false, 
                onChanged: (bool value) {},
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