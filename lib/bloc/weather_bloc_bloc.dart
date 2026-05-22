import 'package:bloc/bloc.dart'; // Lưu ý: ở UI thường dùng flutter_bloc thay vì chỉ bloc
import 'package:equatable/equatable.dart';
import 'package:geolocator/geolocator.dart';
import 'package:intl/intl.dart';
import 'package:weather/weather.dart';
import 'package:app_thoi_tiet/data/my_data.dart';

part 'weather_bloc_event.dart';
part 'weather_bloc_state.dart';

class WeatherBlocBloc extends Bloc<WeatherBlocEvent, WeatherBlocState> {
  WeatherBlocBloc() : super(WeatherBlocInitial()) {
    on<FetchWeather>((event, emit) async {
      emit(WeatherBlocLoading());
      try {
        WeatherFactory wf = WeatherFactory(
          API_KEY,
          language: Language.VIETNAMESE,
        );
        // thời tiết ngày hôm nay
        Weather weather = await wf.currentWeatherByLocation(
          event.position.latitude,
          event.position.longitude,
        );

        // thời tiết 5 ngày tới
        List<Weather> forecastList = await wf.fiveDayForecastByLocation(
          event.position.latitude,
          event.position.longitude,
        );
        // 1. Khai báo biến ngày mai là một đối tượng Weather (cho phép null lúc đầu)
        Weather? tomorrowWeatherObject;

        // 2. Vẫn lấy chuỗi ngày mai dạng "2026-05-20" để so sánh
        DateTime tomorrow = DateTime.now().add(const Duration(days: 1));
        String tomorrowString = DateFormat('yyyy-MM-dd').format(tomorrow);

        // 3. Vòng lặp tìm mốc giờ trưa ngày mai
        for (var item in forecastList) {
          if (item.date != null) {
            String itemDateString = DateFormat('yyyy-MM-dd').format(item.date!);

            if (itemDateString == tomorrowString &&
                item.date!.hour >= 11 &&
                item.date!.hour <= 15) {
              tomorrowWeatherObject =
                  item; // Gán nguyên cả cục đối tượng vào đây
              break;
            }
          }
        }

        // Nếu không thấy mốc giờ trưa, lấy đại phần tử đầu tiên của ngày mai
        if (tomorrowWeatherObject == null && forecastList.isNotEmpty) {
          for (var item in forecastList) {
            String itemDateString = DateFormat('yyyy-MM-dd').format(item.date!);
            if (itemDateString == tomorrowString) {
              tomorrowWeatherObject = item;
              break;
            }
          }
        }
        emit(WeatherBlocSuccess(weather, tomorrowWeatherObject ?? weather));
      } catch (e) {
        emit(WeatherBlocFailure());
      }
      // TODO: implement event handler
    });
  }
}
