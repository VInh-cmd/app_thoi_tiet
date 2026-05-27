import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_thoi_tiet/main.dart'; // QUAN TRỌNG: Import cái này để lấy biến isDarkMode

class SearchScreen extends StatefulWidget {
  const SearchScreen({super.key});

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen> {
  List<String> searchHistory = [];

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      searchHistory = prefs.getStringList('lich_su_tim_kiem') ?? [];
    });
  }

  Future<void> _deleteHistoryItem(String cityName) async {
    final prefs = await SharedPreferences.getInstance();
    setState(() {
      searchHistory.remove(cityName);
      prefs.setStringList('lich_su_tim_kiem', searchHistory);
    });
  }

  @override
  Widget build(BuildContext context) {
    // BỌC VALUE LISTENABLE BUILDER ĐỂ BẮT SÓNG DARK MODE
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        
        // Setup màu sắc tự động
        final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;
        final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey;
        final inputBgColor = isDark ? Colors.white.withOpacity(0.05) : Colors.grey.shade100;
        final cardBgColor = isDark ? Colors.white.withOpacity(0.03) : Colors.white;

        return Scaffold(
          backgroundColor: bgColor,
          appBar: AppBar(
            backgroundColor: bgColor,
            surfaceTintColor: Colors.transparent,
            elevation: 0,
            leading: IconButton(
              icon: Icon(Icons.arrow_back_ios, color: textColor),
              onPressed: () => Navigator.pop(context),
            ),
            title: Text(
              "Quản lý vị trí",
              style: TextStyle(color: textColor, fontWeight: FontWeight.bold),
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
                    color: inputBgColor,
                    borderRadius: BorderRadius.circular(15),
                  ),
                  child: TextField(
                    style: TextStyle(color: textColor),
                    onSubmitted: (value) {
                      if (value.trim().isNotEmpty) {
                        FocusManager.instance.primaryFocus?.unfocus();
                        context.read<WeatherBlocBloc>().add(FetchWeatherByCity(value.trim()));
                        if (Navigator.canPop(context)) {
                          Navigator.pop(context);
                        }
                      }
                    },
                    decoration: InputDecoration(
                      icon: const Icon(Icons.search, color: Colors.grey),
                      hintText: "Tìm kiếm thành phố, quốc gia...",
                      hintStyle: TextStyle(color: subTextColor),
                      border: InputBorder.none,
                    ),
                  ),
                ),

                const SizedBox(height: 30),

                // 2. Tiêu đề
                Text(
                  "Lịch sử tìm kiếm",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 15),

                // 3. Danh sách lịch sử được độ lại UI
                Expanded(
                  child: searchHistory.isEmpty
                      ? Center(
                          child: Text("Chưa có lịch sử tìm kiếm nào.", style: TextStyle(color: subTextColor)),
                        )
                      : ListView.builder(
                          physics: const BouncingScrollPhysics(),
                          itemCount: searchHistory.length,
                          itemBuilder: (context, index) {
                            final city = searchHistory[index];
                            return Padding(
                              padding: const EdgeInsets.only(bottom: 12),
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
                                    borderRadius: BorderRadius.circular(15),
                                  ),
                                  child: const Icon(Icons.delete, color: Colors.white),
                                ),
                                child: Container(
                                  decoration: BoxDecoration(
                                    color: cardBgColor,
                                    borderRadius: BorderRadius.circular(15),
                                    border: Border.all(
                                      color: isDark ? Colors.white.withOpacity(0.1) : Colors.grey.shade200
                                    ),
                                  ),
                                  child: ListTile(
                                    contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5),
                                    leading: Icon(Icons.history, color: subTextColor),
                                    title: Text(
                                      city, 
                                      style: TextStyle(color: textColor, fontWeight: FontWeight.bold, fontSize: 16)
                                    ),
                                    trailing: Icon(Icons.arrow_forward_ios, size: 14, color: subTextColor),
                                    onTap: () {
                                      context.read<WeatherBlocBloc>().add(FetchWeatherByCity(city));
                                      Navigator.pop(context);
                                    },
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
    );
  }
}