part of 'weather_bloc_bloc.dart';

sealed class WeatherBlocState extends Equatable {
  const WeatherBlocState();

  @override
  List<Object> get props => [];
}

final class WeatherBlocInitial extends WeatherBlocState {}

final class WeatherBlocLoading extends WeatherBlocState {}

final class WeatherBlocFailure extends WeatherBlocState {
  final String message;

  const WeatherBlocFailure([this.message = 'Lỗi tải dữ liệu thời tiết. Vui lòng thử lại.']);

  @override
  List<Object> get props => [message];
}

final class WeatherBlocSuccess extends WeatherBlocState {
  final Weather weather;
  final Weather tomorrowWeather;
  // 1. THÊM DÒNG NÀY (Để chứa mảng 5 ngày)
  final List<Weather> forecastList; 
  final String timeStamp;

  // 2. NHÉT NÓ VÀO HÀM KHỞI TẠO
  WeatherBlocSuccess(this.weather, this.tomorrowWeather, this.forecastList) 
      : timeStamp = DateTime.now().millisecondsSinceEpoch.toString();

  @override
  List<Object> get props => [weather, tomorrowWeather, forecastList, timeStamp];
}

