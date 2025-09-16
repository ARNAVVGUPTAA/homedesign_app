import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'package:vector_math/vector_math_64.dart' as vm;
import 'package:sensors_plus/sensors_plus.dart';
import 'dart:async';
import 'dart:math' as math;

class HomeScreen extends StatefulWidget {
  const HomeScreen({Key? key}) : super(key: key);

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  CameraController? _controller;
  Future<void>? _initializeControllerFuture;
  List<CameraDescription>? cameras;

  // AR Objects
  List<ARObject> _arObjects = [];
  bool _isPlacingObject = false;

  // Device orientation tracking
  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  StreamSubscription<GyroscopeEvent>? _gyroscopeSubscription;

  // Selected object for manipulation
  ARObject? _selectedObject;

  @override
  void initState() {
    super.initState();
    _initializeCamera();
    _startSensorListening();
  }

  Future<void> _initializeCamera() async {
    cameras = await availableCameras();
    if (cameras!.isNotEmpty) {
      _controller = CameraController(cameras![0], ResolutionPreset.high);
      _initializeControllerFuture = _controller!.initialize();
      setState(() {});
    }
  }

  void _startSensorListening() {
    _accelerometerSubscription =
        accelerometerEvents.listen((AccelerometerEvent event) {
      // Can be used for motion-based interactions in the future
    });

    _gyroscopeSubscription = gyroscopeEvents.listen((GyroscopeEvent event) {
      // Can be used for device rotation tracking in the future
    });
  }

  void _onTapScreen(TapUpDetails details) {
    if (_isPlacingObject) {
      // Place new object at tap position
      final newObject = ARObject(
        id: DateTime.now().millisecondsSinceEpoch.toString(),
        position:
            vm.Vector2(details.localPosition.dx, details.localPosition.dy),
        scale: 1.0,
        rotation: 0.0,
        type: ARObjectType.house,
      );

      setState(() {
        _arObjects.add(newObject);
        _isPlacingObject = false;
        _selectedObject = newObject;
      });
    } else {
      // Check if we tapped on an existing object
      ARObject? tappedObject = _getObjectAtPosition(details.localPosition);
      setState(() {
        _selectedObject = tappedObject;
      });
    }
  }

  ARObject? _getObjectAtPosition(Offset position) {
    for (var object in _arObjects.reversed) {
      double distance = math.sqrt(math.pow(object.position.x - position.dx, 2) +
          math.pow(object.position.y - position.dy, 2));
      if (distance < 50) {
        // Hit detection radius
        return object;
      }
    }
    return null;
  }

  void _deleteSelectedObject() {
    if (_selectedObject != null) {
      setState(() {
        _arObjects.removeWhere((obj) => obj.id == _selectedObject!.id);
        _selectedObject = null;
      });
    }
  }

  void _scaleSelectedObject(double scaleDelta) {
    if (_selectedObject != null) {
      setState(() {
        _selectedObject!.scale =
            (_selectedObject!.scale + scaleDelta).clamp(0.2, 3.0);
      });
    }
  }

  void _rotateSelectedObject(double rotationDelta) {
    if (_selectedObject != null) {
      setState(() {
        _selectedObject!.rotation += rotationDelta;
      });
    }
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
        title: const Text('AR House Placement'),
        backgroundColor: Colors.black87,
        foregroundColor: Colors.white,
      ),
      body: Stack(
        children: [
          // Camera Preview
          if (_initializeControllerFuture != null)
            FutureBuilder<void>(
              future: _initializeControllerFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.done) {
                  return GestureDetector(
                    onTapUp: _onTapScreen,
                    child: SizedBox(
                      width: double.infinity,
                      height: double.infinity,
                      child: CameraPreview(_controller!),
                    ),
                  );
                } else {
                  return const Center(child: CircularProgressIndicator());
                }
              },
            ),

          // AR Objects Overlay
          ..._arObjects.map((object) => _buildARObject(object)).toList(),

          // Control Panel
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.black.withOpacity(0.8),
              padding: const EdgeInsets.all(16),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  // Object placement button
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                    children: [
                      ElevatedButton.icon(
                        onPressed: () {
                          setState(() {
                            _isPlacingObject = !_isPlacingObject;
                            _selectedObject = null;
                          });
                        },
                        icon: Icon(
                            _isPlacingObject ? Icons.cancel : Icons.add_box),
                        label:
                            Text(_isPlacingObject ? 'Cancel' : 'Place House'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor:
                              _isPlacingObject ? Colors.red : Colors.green,
                        ),
                      ),
                      if (_selectedObject != null) ...[
                        ElevatedButton.icon(
                          onPressed: _deleteSelectedObject,
                          icon: const Icon(Icons.delete),
                          label: const Text('Delete'),
                          style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.red),
                        ),
                      ],
                    ],
                  ),

                  const SizedBox(height: 16),

                  // Object manipulation controls (when object is selected)
                  if (_selectedObject != null) ...[
                    const Text(
                      'Selected Object Controls',
                      style: TextStyle(
                          color: Colors.white, fontWeight: FontWeight.bold),
                    ),
                    const SizedBox(height: 8),

                    // Scale controls
                    Row(
                      children: [
                        const Text('Scale: ',
                            style: TextStyle(color: Colors.white)),
                        IconButton(
                          onPressed: () => _scaleSelectedObject(-0.1),
                          icon: const Icon(Icons.remove, color: Colors.white),
                        ),
                        Text(
                          '${(_selectedObject!.scale * 100).round()}%',
                          style: const TextStyle(color: Colors.white),
                        ),
                        IconButton(
                          onPressed: () => _scaleSelectedObject(0.1),
                          icon: const Icon(Icons.add, color: Colors.white),
                        ),
                      ],
                    ),

                    // Rotation controls
                    Row(
                      children: [
                        const Text('Rotate: ',
                            style: TextStyle(color: Colors.white)),
                        IconButton(
                          onPressed: () => _rotateSelectedObject(-math.pi / 8),
                          icon: const Icon(Icons.rotate_left,
                              color: Colors.white),
                        ),
                        Text(
                          '${(_selectedObject!.rotation * 180 / math.pi).round()}°',
                          style: const TextStyle(color: Colors.white),
                        ),
                        IconButton(
                          onPressed: () => _rotateSelectedObject(math.pi / 8),
                          icon: const Icon(Icons.rotate_right,
                              color: Colors.white),
                        ),
                      ],
                    ),
                  ],
                ],
              ),
            ),
          ),

          // Status indicators
          Positioned(
            top: 100,
            left: 16,
            child: Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: Colors.black.withOpacity(0.7),
                borderRadius: BorderRadius.circular(8),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Objects: ${_arObjects.length}',
                    style: const TextStyle(color: Colors.white, fontSize: 12),
                  ),
                  if (_isPlacingObject)
                    const Text(
                      'Tap to place house',
                      style: TextStyle(color: Colors.green, fontSize: 12),
                    ),
                  if (_selectedObject != null)
                    const Text(
                      'Object selected',
                      style: TextStyle(color: Colors.blue, fontSize: 12),
                    ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildARObject(ARObject object) {
    bool isSelected = _selectedObject?.id == object.id;

    return Positioned(
      left: object.position.x - (25 * object.scale),
      top: object.position.y - (25 * object.scale),
      child: Transform.rotate(
        angle: object.rotation,
        child: Transform.scale(
          scale: object.scale,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              border:
                  isSelected ? Border.all(color: Colors.blue, width: 2) : null,
              borderRadius: BorderRadius.circular(4),
            ),
            child: Stack(
              children: [
                // 3D House representation
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.brown.withOpacity(0.8),
                        Colors.brown.shade800.withOpacity(0.8),
                      ],
                    ),
                    borderRadius: BorderRadius.circular(4),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withOpacity(0.3),
                        blurRadius: 4,
                        offset: const Offset(2, 2),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Roof
                      Container(
                        width: 50,
                        height: 20,
                        decoration: const BoxDecoration(
                          color: Colors.red,
                          borderRadius: BorderRadius.only(
                            topLeft: Radius.circular(4),
                            topRight: Radius.circular(4),
                          ),
                        ),
                        child: const Center(
                          child: Icon(
                            Icons.home,
                            color: Colors.white,
                            size: 16,
                          ),
                        ),
                      ),
                      // Walls
                      Expanded(
                        child: Container(
                          width: 50,
                          decoration: const BoxDecoration(
                            color: Colors.brown,
                            borderRadius: BorderRadius.only(
                              bottomLeft: Radius.circular(4),
                              bottomRight: Radius.circular(4),
                            ),
                          ),
                          child: const Center(
                            child: Icon(
                              Icons.door_front_door,
                              color: Colors.white,
                              size: 12,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),

                // Selection indicator
                if (isSelected)
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        border: Border.all(color: Colors.blue, width: 2),
                        borderRadius: BorderRadius.circular(4),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class ARObject {
  final String id;
  vm.Vector2 position;
  double scale;
  double rotation;
  final ARObjectType type;

  ARObject({
    required this.id,
    required this.position,
    required this.scale,
    required this.rotation,
    required this.type,
  });
}

enum ARObjectType {
  house,
  cube,
  sphere,
}
