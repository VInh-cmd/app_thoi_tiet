import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class RadarScreen extends StatefulWidget {
  final Position position;

  const RadarScreen({super.key, required this.position});

  @override
  State<RadarScreen> createState() => _RadarScreenState();
}

class _RadarScreenState extends State<RadarScreen> {
  late final MapController _mapController;
  late LatLng _selectedPosition;
  
  // 1. NHỚ SỬA CHUỖI NÀY THÀNH API KEY THẬT CỦA BÁC
  final String openWeatherApiKey = '542896214ec6c3a61b88140bc29c2b71'; 
  
  // 2. Thêm biến để lưu trạng thái Radar đang xem (Mặc định là Mưa)
  String _currentLayer = 'precipitation_new';
  String _layerName = 'Lượng mưa';

  @override
  void initState() {
    super.initState();
    _mapController = MapController();
    _selectedPosition = LatLng(widget.position.latitude, widget.position.longitude);
  }

  Future<void> _moveToCurrentLocation() async {
    try {
      final position = await Geolocator.getCurrentPosition();
      _mapController.move(LatLng(position.latitude, position.longitude), 10.0); 
      if (!mounted) return;
      setState(() {
        _selectedPosition = LatLng(position.latitude, position.longitude);
      });
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Không thể lấy lại vị trí hiện tại.')),
      );
    }
  }

  void _viewWeatherAtLocation(BuildContext context, LatLng targetLatLng) {
    Navigator.pop(context, targetLatLng);
  }

  // HÀM HIỂN THỊ MENU CHỌN LỚP RADAR
  void _showLayerMenu() {
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF1E293B),
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(20))),
      builder: (context) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Padding(
                padding: EdgeInsets.all(16.0),
                child: Text("Chọn lớp bản đồ", style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
              ),
              _buildLayerOption('Lượng mưa', 'precipitation_new', Icons.water_drop),
              _buildLayerOption('Nhiệt độ', 'temp_new', Icons.thermostat),
              _buildLayerOption('Đám mây', 'clouds_new', Icons.cloud),
            ],
          ),
        );
      },
    );
  }

  Widget _buildLayerOption(String title, String layerCode, IconData icon) {
    final isSelected = _currentLayer == layerCode;
    return ListTile(
      leading: Icon(icon, color: isSelected ? Colors.blueAccent : Colors.grey),
      title: Text(title, style: TextStyle(color: isSelected ? Colors.blueAccent : Colors.white)),
      trailing: isSelected ? const Icon(Icons.check, color: Colors.blueAccent) : null,
      onTap: () {
        setState(() {
          _currentLayer = layerCode;
          _layerName = title;
        });
        Navigator.pop(context); // Đóng menu
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Radar Thời Tiết', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF0F172A),
        foregroundColor: Colors.white,
        elevation: 0,
      ),
      body: Stack(
        children: [
          FlutterMap(
            mapController: _mapController,
            options: MapOptions(
              initialCenter: _selectedPosition,
              initialZoom: 7.0, // Zoom xa xa xíu để nhìn thấy bao quát 
              onTap: (tapPosition, latLng) {
                setState(() {
                  _selectedPosition = latLng;
                });
              },
            ),
            children: [
              // LỚP 1: BẢN ĐỒ NỀN TỐI
              TileLayer(
                urlTemplate: 'https://{s}.basemaps.cartocdn.com/dark_all/{z}/{x}/{y}{r}.png',
                subdomains: const ['a', 'b', 'c', 'd'],
                userAgentPackageName: 'com.example.app_thoi_tiet',
              ),
              
              // LỚP 2: RADAR TỪ OPENWEATHERMAP (Thay đổi linh hoạt theo biến _currentLayer)
              TileLayer(
                urlTemplate: 'https://tile.openweathermap.org/map/$_currentLayer/{z}/{x}/{y}.png?appid=$openWeatherApiKey',
                panBuffer: 2,  // Lén tải trước 2 vòng gạch xung quanh màn hình
                keepBuffer: 8,
                maxNativeZoom: 10, // Chạm mốc này thì ngừng gọi API, tự kéo giãn ảnh
                maxZoom: 18,
              ),

              MarkerLayer(
                markers: [
                  Marker(
                    point: _selectedPosition,
                    width: 50,
                    height: 50,
                    child: const Icon(Icons.location_on, size: 40, color: Colors.redAccent),
                  ),
                ],
              ),
            ],
          ),
          
          // ĐẶT CỤC NÀY VÀO TRONG STACK, DƯỚI CÁI FLUTTERMAP NHÉ BÁC
          Positioned(
            bottom: 30, // Nằm cách đáy 30px
            left: 20,   // Nằm sát lề trái 20px
            child: _buildDynamicLegend(),
          ),
          
          Positioned(
            bottom: 30,
            right: 20,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                // NÚT CHỌN LỚP BẢN ĐỒ (MỚI)
                FloatingActionButton(
                  heroTag: 'btn_layer',
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.orange,
                  onPressed: _showLayerMenu,
                  child: const Icon(Icons.layers),
                ),
                const SizedBox(height: 15),
                FloatingActionButton(
                  heroTag: 'btn1',
                  backgroundColor: Colors.white,
                  foregroundColor: Colors.black87,
                  onPressed: _moveToCurrentLocation,
                  child: const Icon(Icons.my_location),
                ),
                const SizedBox(height: 15),
                FloatingActionButton.extended(
                  heroTag: 'btn2',
                  backgroundColor: Colors.blueAccent,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.cloud_outlined),
                  label: const Text("Xem thời tiết", style: TextStyle(fontWeight: FontWeight.bold)),
                  onPressed: () {
                    _viewWeatherAtLocation(context, _selectedPosition);
                  },
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
  // HÀM VẼ THANH CHÚ GIẢI ĐỘNG THEO LỚP BẢN ĐỒ
  Widget _buildDynamicLegend() {
    List<Color> colors;
    List<String> labels;

    // Xét xem đang bật lớp nào để tô màu cho đúng
    if (_currentLayer == 'temp_new') {
      // Dải màu nhiệt độ: Tím (rất lạnh) -> Xanh -> Vàng -> Đỏ (rất nóng)
      colors = [Colors.purple, Colors.blue, Colors.green, Colors.yellow, Colors.red];
      labels = ["-20°C", "10°C", "40°C"];
    } else if (_currentLayer == 'clouds_new') {
      // Dải màu mây: Trong suốt -> Trắng mờ -> Trắng đục
      colors = [Colors.white.withAlpha(0), Colors.white54, Colors.white];
      labels = ["Ít", "Vừa", "Nhiều"];
    } else { 
      // Mặc định là Lượng mưa
      colors = [Colors.cyanAccent, Colors.green, Colors.yellow, Colors.red, Colors.purple];
      labels = ["Nhẹ", "Vừa", "To"];
    }

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.black.withAlpha(180), 
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: Colors.white24),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Tên chú thích tự động đổi theo _layerName
          Text(
            "Cường độ $_layerName", 
            style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold)
          ),
          const SizedBox(height: 8),
          
          Container(
            width: 150,
            height: 10,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(5),
              gradient: LinearGradient(colors: colors), // Gọi biến danh sách màu ở trên
            ),
          ),
          const SizedBox(height: 5),
          
          SizedBox(
            width: 150,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Text(labels[0], style: const TextStyle(color: Colors.white70, fontSize: 11)),
                Text(labels[1], style: const TextStyle(color: Colors.white70, fontSize: 11)),
                Text(labels[2], style: const TextStyle(color: Colors.white70, fontSize: 11)),
              ],
            ),
          )
        ],
      ),
    );
  }
}
