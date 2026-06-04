import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:app_thoi_tiet/bloc/weather_bloc_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:app_thoi_tiet/app_state.dart';
import 'package:app_thoi_tiet/data/my_data.dart'; // Nơi chứa apiKey
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:geolocator/geolocator.dart'; // Import để dùng object Position


// Tạo một class tạm để gom cụm dữ liệu gợi ý lại cho dễ quản lý
class CitySuggestion {
  final String displayName;
  final double lat;
  final double lon;

  CitySuggestion({required this.displayName, required this.lat, required this.lon});
}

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

  // Hàm lưu lịch sử (lưu tên hiển thị cho người dùng dễ đọc)
  Future<void> _saveToHistory(String cityName) async {
    final prefs = await SharedPreferences.getInstance();
    if (!searchHistory.contains(cityName)) {
      searchHistory.insert(0, cityName);
      // Chỉ giữ tối đa 5 lịch sử gần nhất cho đỡ chật màn hình
      if (searchHistory.length > 5) searchHistory.removeLast();
      setState(() {
        prefs.setStringList('lich_su_tim_kiem', searchHistory);
      });
    }
  }

  // ==========================================
  // HÀM MỚI: BỐC CẢ KINH VĨ ĐỘ TỪ API ĐỀ XUẤT
  // ==========================================
  Future<List<CitySuggestion>> _getCitySuggestions(String query) async {
    if (query.trim().length < 2) return [];

    final url = Uri.parse(
        'http://api.openweathermap.org/geo/1.0/direct?q=$query&limit=5&appid=$apiKey');
    
    try {
      final response = await http.get(url);
      if (response.statusCode == 200) {
        final List data = json.decode(response.body);
        return data.map((item) {
          final name = item['name'];
          final country = item['country'];
          final state = item['state'] != null ? "${item['state']}, " : "";
          final double lat = item['lat'];
          final double lon = item['lon'];
          
          return CitySuggestion(
            displayName: "$name, $state$country",
            lat: lat,
            lon: lon,
          );
        }).toList();
      }
    } catch (e) {
      debugPrint("Lỗi lấy gợi ý: $e");
    }
    return [];
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: isDarkMode,
      builder: (context, isDark, child) {
        
        final bgColor = isDark ? const Color(0xFF0F172A) : Colors.white;
        final textColor = isDark ? Colors.white : Colors.black87;
        final subTextColor = isDark ? Colors.grey.shade400 : Colors.grey;
        final inputBgColor = isDark ? Colors.white.withAlpha(13) : Colors.grey.shade100;
        final cardBgColor = isDark ? Colors.white.withAlpha(8) : Colors.white;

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

                // ==========================================
                // 1. THANH TÌM KIẾM SỬ DỤNG KINH ĐỘ / VĨ ĐỘ
                // ==========================================
                Autocomplete<CitySuggestion>(
                  // Định nghĩa kiểu hiển thị dạng chuỗi khi chọn xong
                  displayStringForOption: (CitySuggestion option) => option.displayName,
                  
                  optionsBuilder: (TextEditingValue textEditingValue) async {
                    if (textEditingValue.text.trim().isEmpty) {
                      return const Iterable<CitySuggestion>.empty();
                    }
                    return await _getCitySuggestions(textEditingValue.text);
                  },
                  
                  // Khi nhấp chọn thành phố: Ép thẳng bằng Kinh vĩ độ!
                  onSelected: (CitySuggestion selection) {
                    FocusManager.instance.primaryFocus?.unfocus();
                    
                    // Lưu lại lịch sử tìm kiếm bằng tên hiển thị
                    _saveToHistory(selection.displayName);

                    // Bắn sự kiện FetchWeather bằng Tọa độ (Đảm bảo 100% không dính lỗi 404 City not found)
                    context.read<WeatherBlocBloc>().add(
                      FetchWeather(
                        Position(
                          latitude: selection.lat,
                          longitude: selection.lon,
                          timestamp: DateTime.now(),
                          accuracy: 0.0,
                          altitude: 0.0,
                          altitudeAccuracy: 0.0,
                          heading: 0.0,
                          headingAccuracy: 0.0,
                          speed: 0.0,
                          speedAccuracy: 0.0,
                        ),
                      ),
                    );
                    Navigator.popUntil(context, (route) => route.isFirst);  
                  },
                  
                  fieldViewBuilder: (context, textEditingController, focusNode, onFieldSubmitted) {
                    return Container(
                      padding: const EdgeInsets.symmetric(horizontal: 15),
                      decoration: BoxDecoration(
                        color: inputBgColor,
                        borderRadius: BorderRadius.circular(15),
                      ),
                      child: TextField(
                        controller: textEditingController,
                        focusNode: focusNode,
                        style: TextStyle(color: textColor),
                        // Nếu user cố tình gõ ngang rồi bấm Enter trên bàn phím:
                        onSubmitted: (value) {
                          if (value.trim().isNotEmpty) {
                            FocusManager.instance.primaryFocus?.unfocus();
                            // Dự phòng: Nếu gõ chay thì vẫn tìm kiếm theo tên chữ gốc cũ
                            context.read<WeatherBlocBloc>().add(FetchWeatherByCity(value.trim()));
                            Navigator.popUntil(context, (route) => route.isFirst);
                          }
                        },
                        decoration: InputDecoration(
                          icon: const Icon(Icons.search, color: Colors.grey),
                          hintText: "Tìm kiếm thành phố, quốc gia...",
                          hintStyle: TextStyle(color: subTextColor),
                          border: InputBorder.none,
                        ),
                      ),
                    );
                  },
                  
                  optionsViewBuilder: (context, onSelected, options) {
                    return Align(
                      alignment: Alignment.topLeft,
                      child: Material(
                        elevation: 4.0,
                        borderRadius: BorderRadius.circular(15),
                        color: cardBgColor,
                        child: SizedBox(
                          width: MediaQuery.of(context).size.width - 40,
                          child: ListView.builder(
                            padding: const EdgeInsets.all(0),
                            shrinkWrap: true,
                            itemCount: options.length,
                            itemBuilder: (BuildContext context, int index) {
                              final CitySuggestion option = options.elementAt(index);
                              return ListTile(
                                title: Text(option.displayName, style: TextStyle(color: textColor)),
                                leading: Icon(Icons.location_city, color: subTextColor),
                                // Khi tap vào phần tử, truyền nguyên cái Object gợi ý chứa tọa độ
                                onTap: () => onSelected(option),
                              );
                            },
                          ),
                        ),
                      ),
                    );
                  },
                ),

                const SizedBox(height: 30),

                // 2. Tiêu đề Lịch sử
                Text(
                  "Lịch sử tìm kiếm",
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: textColor),
                ),
                const SizedBox(height: 15),

                // 3. Danh sách lịch sử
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
                                      color: isDark ? Colors.white.withAlpha(26) : Colors.grey.shade200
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
                                      // Khi bấm vào lịch sử cũ, mình dùng FetchWeatherByCity cho lẹ vì chuỗi này đã được OpenWeather kiểm định chuẩn một lần trước đó rồi
                                      context.read<WeatherBlocBloc>().add(FetchWeatherByCity(city));
                                      Navigator.popUntil(context, (route) => route.isFirst);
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