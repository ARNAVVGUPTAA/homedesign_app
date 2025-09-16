import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:async';
import 'dart:math' as mathLib;

class CameraARScreen extends StatefulWidget {
  const CameraARScreen({super.key});

  @override
  State<CameraARScreen> createState() => _CameraARScreenState();
}

class _CameraARScreenState extends State<CameraARScreen> {
  CameraController? _controller;
  Future<void>? _initializeControllerFuture;
  List<PlacedHouse> _placedHouses = [];
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;
  double _deviceTiltX = 0.0;
  double _deviceTiltY = 0.0;
  double _rotationZ = 0.0;
  bool _isPlacementMode = false;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _startSensorListening();
  }

  Future<void> _initializeCamera() async {
    final cameras = await availableCameras();
    final firstCamera = cameras.first;

    _controller = CameraController(
      firstCamera,
      ResolutionPreset.medium,
    );

    _initializeControllerFuture = _controller!.initialize();
  }

  void _startSensorListening() {
    _accelerometerSubscription =
        accelerometerEvents.listen((AccelerometerEvent event) {
      setState(() {
        _deviceTiltX = event.x / 9.8 * 30; // Convert to degrees
        _deviceTiltY = event.y / 9.8 * 30;
      });
    });

    _gyroscopeSubscription = gyroscopeEvents.listen((GyroscopeEvent event) {
      setState(() {
        _rotationZ += event.z * 0.1; // Accumulate rotation
      });
    });
  }

  void _placeHouse(Offset screenPosition) {
    if (!_isPlacementMode) return;

    final newHouse = PlacedHouse(
      screenPosition: screenPosition,
      tiltX: _deviceTiltX,
      tiltY: _deviceTiltY,
      rotationZ: _rotationZ,
      id: DateTime.now().millisecondsSinceEpoch,
    );

    setState(() {
      _placedHouses.add(newHouse);
      _isPlacementMode = false;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('House placed! 🏠')),
    );
  }

  void _removeHouse(int id) {
    setState(() {
      _placedHouses.removeWhere((house) => house.id == id);
    });
  }

  @override
  void dispose() {
    _controller?.dispose();
    _accelerometerSubscription?.cancel();
    _gyroscopeSubscription?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('AR Camera'),
        backgroundColor: Colors.black54,
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: Icon(_isPlacementMode ? Icons.close : Icons.add_home),
            onPressed: () {
              setState(() {
                _isPlacementMode = !_isPlacementMode;
              });
            },
          ),
          IconButton(
            icon: const Icon(Icons.clear_all),
            onPressed: _placedHouses.isNotEmpty
                ? () {
                    setState(() {
                      _placedHouses.clear();
                    });
                  }
                : null,
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _initializeControllerFuture,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.done) {
            return Stack(
              children: [
                // Camera preview
                Positioned.fill(
                  child: CameraPreview(_controller!),
                ),

                // Placed houses overlay
                ..._placedHouses
                    .map((house) => _buildHouseWidget(house))
                    .toList(),

                // Placement crosshair
                if (_isPlacementMode)
                  Center(
                    child: Container(
                      width: 40,
                      height: 40,
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.green, width: 2),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: const Icon(
                        Icons.add,
                        color: Colors.green,
                        size: 20,
                      ),
                    ),
                  ),

                // Tap detector
                Positioned.fill(
                  child: GestureDetector(
                    onTapDown: (details) {
                      if (_isPlacementMode) {
                        _placeHouse(details.localPosition);
                      }
                    },
                  ),
                ),

                // Info panel
                Positioned(
                  bottom: 20,
                  left: 20,
                  right: 20,
                  child: Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: Colors.black54,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          _isPlacementMode
                              ? 'Tap to place a house'
                              : 'Houses placed: ${_placedHouses.length}',
                          style: const TextStyle(
                              color: Colors.white, fontSize: 16),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Tilt: ${_deviceTiltX.toStringAsFixed(1)}°, ${_deviceTiltY.toStringAsFixed(1)}°',
                          style: const TextStyle(
                              color: Colors.white70, fontSize: 12),
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            );
          } else {
            return const Center(child: CircularProgressIndicator());
          }
        },
      ),
    );
  }

  Widget _buildHouseWidget(PlacedHouse house) {
    // Simulate 3D perspective based on device tilt
    final perspectiveOffsetX = (_deviceTiltX - house.tiltX) * 2;
    final perspectiveOffsetY = (_deviceTiltY - house.tiltY) * 2;

    // Calculate scale based on simulated distance
    final distance = mathLib.sqrt(perspectiveOffsetX * perspectiveOffsetX +
        perspectiveOffsetY * perspectiveOffsetY);
    final scale = mathLib.max(0.3, 1.0 - (distance / 200));

    return Positioned(
      left: house.screenPosition.dx + perspectiveOffsetX - 25,
      top: house.screenPosition.dy + perspectiveOffsetY - 25,
      child: GestureDetector(
        onLongPress: () => _removeHouse(house.id),
        child: Transform.scale(
          scale: scale,
          child: Transform.rotate(
            angle: (house.rotationZ - _rotationZ) * 0.1,
            child: Container(
              width: 50,
              height: 50,
              decoration: BoxDecoration(
                color: Colors.blue.withOpacity(0.8),
                borderRadius: BorderRadius.circular(8),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.3),
                    blurRadius: 4,
                    offset: Offset(
                        perspectiveOffsetX * 0.1, perspectiveOffsetY * 0.1 + 2),
                  ),
                ],
              ),
              child: const Icon(
                Icons.home,
                color: Colors.white,
                size: 30,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class PlacedHouse {
  final Offset screenPosition;
  final double tiltX;
  final double tiltY;
  final double rotationZ;
  final int id;

  PlacedHouse({
    required this.screenPosition,
    required this.tiltX,
    required this.tiltY,
    required this.rotationZ,
    required this.id,
  });
}
