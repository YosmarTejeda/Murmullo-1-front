import 'package:flutter/material.dart';
import 'package:google_maps_flutter/google_maps_flutter.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'noise_recorder.dart';

class MapScreen extends StatefulWidget {
  const MapScreen({super.key});

  @override
  State<MapScreen> createState() => _MapScreenState();
}

class _MapScreenState extends State<MapScreen> {
  GoogleMapController? _mapController;
  LatLng? _currentPosition;

  final double _allowedRadiusMeters = 3.01; // 28.5 m²
  bool _showCircles = false;
  bool _zonasRestringidas = true; // <--- SWITCH PRINCIPAL

  final List<LatLng> _allowedPoints = [
    LatLng(-12.050928, -77.042584),
    LatLng(-12.045993, -77.043141),
    LatLng(-12.053757, -77.023250),
    LatLng(-12.051794, -77.028662),
    LatLng(-12.049232, -77.030673),
    LatLng(-12.060855, -77.041784),
    LatLng(-12.052526, -77.033090),
    LatLng(-12.055979, -77.038074),
    LatLng(-12.046630, -77.026209),
    LatLng(-12.060392, -77.078945),
  ];

  @override
  void initState() {
    super.initState();
    _getCurrentLocation();
  }

  Future<void> _getCurrentLocation() async {
    final status = await Permission.location.request();

    if (status.isGranted) {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );
      setState(() {
        _currentPosition = LatLng(position.latitude, position.longitude);
      });
    } else if (status.isDenied) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text("Debes permitir el acceso a la ubicación")),
      );
    } else if (status.isPermanentlyDenied) {
      openAppSettings();
    }
  }

  bool _isWithinAllowedDistance(LatLng position) {
    if (!_zonasRestringidas) return true; // <--- MODO LIBRE, SIEMPRE PERMITIDO

    for (LatLng point in _allowedPoints) {
      double distance = Geolocator.distanceBetween(
        position.latitude,
        position.longitude,
        point.latitude,
        point.longitude,
      );
      if (distance <= _allowedRadiusMeters) return true;
    }
    return false;
  }

  void _showNotAllowedDialog() {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: const Text("Fuera de zona permitida"),
        content: const Text(
            "Debes estar cerca de un punto autorizado para realizar una grabación."),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: const Text("Aceptar"),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // MARKERS solo visibles si zonasRestringidas == true
    Set<Marker> markers = _zonasRestringidas
        ? _allowedPoints.asMap().entries.map((entry) {
      return Marker(
        markerId: MarkerId('punto_${entry.key + 1}'),
        position: entry.value,
        icon: BitmapDescriptor.defaultMarkerWithHue(
            BitmapDescriptor.hueAzure),
        infoWindow: InfoWindow(title: 'Punto ${entry.key + 1}'),
      );
    }).toSet()
        : {};

    // CIRCLES solo visibles si showCircles && zonasRestringidas
    Set<Circle> circles = (_showCircles && _zonasRestringidas)
        ? _allowedPoints.asMap().entries.map((entry) {
      return Circle(
        circleId: CircleId('circle_${entry.key}'),
        center: entry.value,
        radius: _allowedRadiusMeters,
        fillColor: Colors.lightBlueAccent.withOpacity(0.3),
        strokeColor: Colors.blueAccent,
        strokeWidth: 1,
      );
    }).toSet()
        : {};

    return Scaffold(
      appBar: AppBar(
        backgroundColor: Colors.green.shade600,
        centerTitle: true,
        title: const Text(
          'MURMULLO',
          style: TextStyle(
            fontWeight: FontWeight.bold,
            fontSize: 22,
            letterSpacing: 1.5,
            color: Colors.white,
          ),
        ),
        actions: [
          Row(
            children: [
              const Text(
                "Zonas",
                style: TextStyle(color: Colors.white),
              ),
              Switch(
                value: _zonasRestringidas,
                activeColor: Colors.white,
                inactiveThumbColor: Colors.grey,
                onChanged: (v) {
                  setState(() {
                    _zonasRestringidas = v;

                    if (!v) {
                      _showCircles = false; // Si apaga zonas → ocultar círculos
                    }
                  });
                },
              ),
            ],
          )
        ],
      ),
      body: Stack(
        children: [
          _currentPosition == null
              ? const Center(child: CircularProgressIndicator())
              : GoogleMap(
            initialCameraPosition: CameraPosition(
              target: _currentPosition!,
              zoom: 16,
            ),
            myLocationEnabled: true,
            markers: markers,
            circles: circles,
            onMapCreated: (controller) => _mapController = controller,
          ),

          // BOTÓN PARA MOSTRAR/OCULTAR CÍRCULOS (solo si zonasRestringidas activos)
          if (_zonasRestringidas)
            Positioned(
              top: 110,
              right: 10,
              child: FloatingActionButton.small(
                backgroundColor: Colors.white,
                foregroundColor: Colors.blueAccent,
                tooltip: _showCircles ? 'Ocultar zonas' : 'Mostrar zonas',
                onPressed: () {
                  setState(() {
                    _showCircles = !_showCircles;
                  });
                },
                child:
                Icon(_showCircles ? Icons.visibility_off : Icons.visibility),
              ),
            ),

          // BOTÓN GRABAR
          Positioned(
            bottom: 40,
            left: MediaQuery.of(context).size.width * 0.25,
            right: MediaQuery.of(context).size.width * 0.25,
            child: ElevatedButton.icon(
              onPressed: () {
                if (_currentPosition != null &&
                    _isWithinAllowedDistance(_currentPosition!)) {
                  Navigator.push(
                    context,
                    MaterialPageRoute(
                        builder: (_) => const NoiseRecorderScreen()),
                  );
                } else {
                  _showNotAllowedDialog();
                }
              },
              icon: const Icon(Icons.mic, size: 28),
              label: const Text(
                "Grabar ruido",
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.green,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(30),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
