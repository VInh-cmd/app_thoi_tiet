import 'package:flutter/material.dart';

class SearchScreen extends StatelessWidget {
  const SearchScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent, // Bỏ bóng mờ
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => Navigator.pop(context), // Nút quay lại màn hình trước
        ),
        title: const Text(
          "Quản lý vị trí", 
          style: TextStyle(color: Colors.black87, fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
      ),
      body: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 10),
            
            // 1. Thanh tìm kiếm (Search Bar)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(15),
              ),
              child: const TextField(
                decoration: InputDecoration(
                  icon: Icon(Icons.search, color: Colors.grey),
                  hintText: "Tìm kiếm thành phố, quốc gia...",
                  border: InputBorder.none, // Bỏ cái gạch chân mặc định cho đẹp
                ),
              ),
            ),
            
            const SizedBox(height: 30),
            
            // 2. Tiêu đề danh sách
            const Text(
              "Thành phố đã lưu",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),
            
            // 3. Danh sách các thành phố (Dùng Expanded để chiếm hết chỗ trống còn lại)
            Expanded(
              child: ListView(
                physics: const BouncingScrollPhysics(), // Hiệu ứng cuộn nảy nảy giống iOS
                children: [
                  _buildCityCard("London, Anh", "10:15 AM", "16°", "Mưa nhẹ", Icons.water_drop, Colors.blue),
                  const SizedBox(height: 15),
                  _buildCityCard("Hồ Chí Minh, VN", "17:15 PM", "32°", "Nắng gắt", Icons.wb_sunny, Colors.orange),
                  const SizedBox(height: 15),
                  _buildCityCard("Tokyo, Nhật Bản", "19:15 PM", "22°", "Trời quang", Icons.nightlight_round, Colors.indigo),
                  const SizedBox(height: 15),
                  _buildCityCard("Paris, Pháp", "11:15 AM", "18°", "Nhiều mây", Icons.cloud, Colors.grey),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // Hàm tự tạo để vẽ cái thẻ thông tin thành phố
  // Tôi thêm tham số 'Color' để mỗi thẻ đổi màu nhạt nhạt theo thời tiết cho xịn
  Widget _buildCityCard(String name, String time, String temp, String status, IconData icon, Color themeColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: themeColor.withOpacity(0.05), // Nền màu nhạt 5%
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: themeColor.withOpacity(0.2)), // Viền màu nhạt 20%
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          // Bên trái: Tên và Giờ
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              const SizedBox(height: 8),
              Text(time, style: const TextStyle(color: Colors.grey, fontSize: 13)),
            ],
          ),
          // Bên phải: Nhiệt độ, Trạng thái và Icon
          Row(
            children: [
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  Text(temp, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 22)),
                  const SizedBox(height: 2),
                  Text(status, style: TextStyle(color: themeColor, fontSize: 12, fontWeight: FontWeight.bold)),
                ],
              ),
              const SizedBox(width: 15),
              Icon(icon, color: themeColor, size: 40),
            ],
          ),
        ],
      ),
    );
  }
}