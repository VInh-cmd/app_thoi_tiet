import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:weather/weather.dart';
import 'package:app_thoi_tiet/data/my_data.dart'; // Đảm bảo bạn có file này chứa API_KEY
import 'package:shared_preferences/shared_preferences.dart';
part 'weather_bloc_event.dart';
part 'weather_bloc_state.dart';

class WeatherBlocBloc extends Bloc<WeatherBlocEvent, WeatherBlocState> {
  WeatherBlocBloc() : super(WeatherBlocInitial()) {
    
    // ===============================================================
    // KHỐI 1: TÌM BẰNG TỌA ĐỘ GPS (Mở app lên là chạy khối này)
    // ===============================================================
    on<FetchWeather>((event, emit) async {
      emit(WeatherBlocLoading());
      debugPrint('🚀 FetchWeather by GPS start: ${event.position.latitude}, ${event.position.longitude}');
      try {
        WeatherFactory wf = WeatherFactory(apiKey, language: Language.VIETNAMESE);
        
        // Lấy hôm nay bằng GPS
        debugPrint('⏳ Đang lấy thời tiết hiện tại bằng GPS...');
        Weather weather = await wf
            .currentWeatherByLocation(
              event.position.latitude,
              event.position.longitude,
            )
            .timeout(
              const Duration(seconds: 15),
              onTimeout: () => throw Exception('API thời tiết chậm. Vui lòng kiểm tra mạng hoặc thử lại.'),
            );

        // Lấy 5 ngày bằng GPS
        debugPrint('⏳ Đang lấy dự báo 5 ngày bằng GPS...');
        List<Weather> forecastList = await wf
            .fiveDayForecastByLocation(
              event.position.latitude,
              event.position.longitude,
            )
            .timeout(
              const Duration(seconds: 15),
              onTimeout: () => throw Exception('API dự báo chậm. Vui lòng thử lại.'),
            );

        Weather? tomorrowWeatherObject;
        DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
        String tomorrowString = DateFormat('yyyy-MM-dd').format(tomorrow);

        for (var item in forecastList) {
          if (item.date != null) {
            String itemDateString = DateFormat('yyyy-MM-dd').format(item.date!);
            if (itemDateString == tomorrowString && item.date!.hour >= 11 && item.date!.hour <= 15) {
              tomorrowWeatherObject = item; 
              break;
            }
          }
        }
        if (tomorrowWeatherObject == null && forecastList.isNotEmpty) {
          for (var item in forecastList) {
            String itemDateString = DateFormat('yyyy-MM-dd').format(item.date!);
            if (itemDateString == tomorrowString) {
              tomorrowWeatherObject = item;
              break;
            }
          }
        }

        emit(WeatherBlocSuccess(weather, tomorrowWeatherObject ?? weather, forecastList));
        debugPrint('✅ FetchWeather by GPS completed successfully');
      } catch (e, st) {
        debugPrint('❌ FetchWeather by GPS failed: $e');
        debugPrint('$st');
        emit(WeatherBlocFailure(e.toString()));
      }
    });

    // ===============================================================
    // KHỐI 2: TÌM BẰNG TÊN THÀNH PHỐ (Gõ vào thanh Search là chạy khối này)
    // ===============================================================
    on<FetchWeatherByCity>((event, emit) async {
      emit(WeatherBlocLoading());
      debugPrint("🚀 BẮT ĐẦU TÌM KIẾM THÀNH PHỐ: ${event.cityName}"); 
      
      try {
        WeatherFactory wf = WeatherFactory(apiKey, language: Language.VIETNAMESE);
        
        debugPrint("⏳ Đang chọc API lấy thời tiết hôm nay..."); 
        Weather weather = await wf
            .currentWeatherByCityName(event.cityName)
            .timeout(
              const Duration(seconds: 15),
              onTimeout: () => throw Exception('API thời tiết chậm. Vui lòng kiểm tra mạng hoặc thử lại.'),
            );

        debugPrint("⏳ Đang chọc API lấy dự báo 5 ngày..."); 
        List<Weather> forecastList = await wf
            .fiveDayForecastByCityName(event.cityName)
            .timeout(
              const Duration(seconds: 15),
              onTimeout: () => throw Exception('API dự báo chậm. Vui lòng thử lại.'),
            );

        debugPrint("✅ Đã lấy data thành công! Đang lọc mốc ngày mai..."); 
        Weather? tomorrowWeatherObject;
        DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
        String tomorrowString = DateFormat('yyyy-MM-dd').format(tomorrow);

        for (var item in forecastList) {
          if (item.date != null) {
            String itemDateString = DateFormat('yyyy-MM-dd').format(item.date!);
            if (itemDateString == tomorrowString && item.date!.hour >= 11 && item.date!.hour <= 15) {
              tomorrowWeatherObject = item; 
              break;
            }
          }
        }
        if (tomorrowWeatherObject == null && forecastList.isNotEmpty) {
          for (var item in forecastList) {
            String itemDateString = DateFormat('yyyy-MM-dd').format(item.date!);
            if (itemDateString == tomorrowString) {
              tomorrowWeatherObject = item;
              break;
            }
          }
        }

        emit(WeatherBlocSuccess(weather, tomorrowWeatherObject ?? weather, forecastList));
        debugPrint("🎉 ĐÃ BƠM DATA SANG UI THÀNH CÔNG!"); 
        
        // ==========================================
        // TÍNH NĂNG MỚI: LƯU LỊCH SỬ TÌM KIẾM CHUẨN
        // ==========================================
        try {
          // Lấy cái tên CHUẨN MỰC do API trả về (VD: gõ "landon" -> lấy "London")
          String tenChuan = weather.areaName ?? event.cityName;
          
          // Mở kho lưu trữ
          final prefs = await SharedPreferences.getInstance();
          
          // Lấy danh sách cũ ra (nếu chưa có thì tạo mảng rỗng)
          List<String> lichSu = prefs.getStringList('lich_su_tim_kiem') ?? [];
          
          // Xóa tên đó nếu đã tồn tại (để tẹo nữa nhét lên trên cùng cho mới)
          lichSu.remove(tenChuan);
          
          // Nhét tên chuẩn vào ĐẦU danh sách
          lichSu.insert(0, tenChuan);
          
          // Giữ lại tối đa 5 thành phố gần nhất thôi cho đỡ chật màn hình
          if (lichSu.length > 5) {
            lichSu = lichSu.sublist(0, 5);
          }
          
          // Đóng thùng cất vào kho
          await prefs.setStringList('lich_su_tim_kiem', lichSu);
          debugPrint("💾 Đã lưu '$tenChuan' vào lịch sử!");
        } catch (e) {
          debugPrint("Lỗi lưu lịch sử: $e");
        }

      } catch (e) {
        debugPrint("❌ LỖI RỒI ĐẠI CA ƠI: $e"); 
        emit(WeatherBlocFailure());
      }
    });
  }
}