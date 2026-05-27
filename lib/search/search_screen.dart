import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart'; // THÊM THƯ VIỆN NÀY

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  // Biến chứa danh sách lịch sử thật
  List<String> searchHistory = [];

  @override
  void initState() {
    super.initState();
    _loadHistory(); // Vừa mở màn hình là đi lục kho lấy dữ liệu ngay
  }

  // Hàm móc dữ liệu từ SharedPreferences
  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      searchHistory = prefs.getStringList('lich_su_tim_kiem') ?? [];
    });
  }

  // Hàm xóa 1 thành phố khỏi lịch sử
  Future<void> _deleteHistoryItem(String cityName) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      searchHistory.remove(cityName);
      prefs.setStringList('lich_su_tim_kiem', searchHistory);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios, color: Colors.black87),
          onPressed: () => Navigator.pop(context),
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

            // 1. Thanh tìm kiếm
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 15),
              decoration: BoxDecoration(
                color: Colors.grey.shade100,
                borderRadius: BorderRadius.circular(15),
              ),
              child: TextField(
                onSubmitted: (value) {
                  if (value.trim().isNotEmpty) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    context.read<WeatherBlocBloc>().add(FetchWeatherByCity(value.trim()));
                    if (Navigator.canPop(context)) {
                      Navigator.pop(context);
                    }
                  }
                },
                decoration: const InputDecoration(
                  icon: Icon(Icons.search, color: Colors.grey),
                  hintText: "Tìm kiếm thành phố, quốc gia...",
                  border: InputBorder.none,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // 2. Tiêu đề danh sách
            const Text(
              "Lịch sử tìm kiếm",
              style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 15),

            // 3. Danh sách lịch sử CHẠY BẰNG DATA THẬT
            Expanded(
              child: searchHistory.isEmpty
                  ? const Center(
                      child: Text("Chưa có lịch sử tìm kiếm nào.", style: TextStyle(color: Colors.grey)),
                    )
                  : ListView.builder(
                      physics: const BouncingScrollPhysics(),
                      itemCount: searchHistory.length,
                      itemBuilder: (context, index) {
                        final city = searchHistory[index];
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 15),
                          
                          // Dùng Dismissible để vuốt ngang XÓA lịch sử
                          child: Dismissible(
                            key: Key(city),
                            direction: DismissDirection.endToStart,
                            onDismissed: (direction) {
                              _deleteHistoryItem(city);
                            },
                            background: Container(
                              alignment: Alignment.centerRight,
                              padding: const EdgeInsets.only(right: 20),
                              decoration: BoxDecoration(
                                color: Colors.redAccent,
                                borderRadius: BorderRadius.circular(20),
                              ),
                              child: const Icon(Icons.delete, color: Colors.white),
                            ),
                            child: GestureDetector(
                              onTap: () {
                                // Bấm vào lịch sử thì tìm lại thành phố đó luôn
                                context.read<WeatherBlocBloc>().add(FetchWeatherByCity(city));
                                Navigator.pop(context);
                              },
                              // Tái sử dụng cái thẻ UI xịn của bạn, tạm gán màu tĩnh để tối ưu tốc độ load
                              child: _buildCityCard(
                                city,
                                "Đã tìm kiếm", 
                                "--°", 
                                "Nhấn để xem", 
                                Icons.history, 
                                Colors.blueGrey
                              ),
                            ),
                          ),
                        );
                      },
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCityCard(String name, String time, String temp, String status, IconData icon, Color themeColor) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: themeColor.withOpacity(0.05),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: themeColor.withOpacity(0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(name, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18), overflow: TextOverflow.ellipsis),
                const SizedBox(height: 8),
                Text(time, style: const TextStyle(color: Colors.grey, fontSize: 13)),
              ],
            ),
          ),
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