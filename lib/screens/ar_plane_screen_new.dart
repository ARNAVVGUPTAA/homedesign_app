import 'package:flutter/material.dart';
import 'package:ar_flutter_plugin/widgets/ar_view.dart';
import 'package:ar_flutter_plugin/managers/ar_session_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_object_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_anchor_manager.dart';
import 'package:ar_flutter_plugin/managers/ar_location_manager.dart';
import 'package:ar_flutter_plugin/datatypes/config_planedetection.dart';
import 'package:ar_flutter_plugin/datatypes/node_types.dart';
import 'package:ar_flutter_plugin/models/ar_node.dart';
import 'package:ar_flutter_plugin/models/ar_anchor.dart';
import 'package:ar_flutter_plugin/models/ar_hittest_result.dart';
import 'package:vector_math/vector_math_64.dart' as vm;
import 'package:android_intent_plus/android_intent.dart';
import 'package:android_intent_plus/flag.dart';

class ARPlaneScreen extends StatefulWidget {
  const ARPlaneScreen({Key? key}) : super(key: key);

  @override
  State<ARPlaneScreen> createState() => _ARPlaneScreenState();
}

class _ARPlaneScreenState extends State<ARPlaneScreen> {
  ARSessionManager? _arSessionManager;
  ARObjectManager? _arObjectManager;
  ARAnchorManager? _arAnchorManager;

  List<ARNode> _nodes = [];
  List<ARPlaneAnchor> _anchors = [];
  bool _showPermissionDialog = true;

  @override
  void dispose() {
    _arSessionManager?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          ARView(
            onARViewCreated: _onARViewCreated,
            planeDetectionConfig: PlaneDetectionConfig.horizontalAndVertical,
          ),
          Positioned(
            left: 16,
            right: 16,
            top: 48,
            child: _HelpBanner(),
          ),
          Positioned(
            bottom: 100,
            left: 20,
            right: 20,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                ElevatedButton(
                  onPressed: _clearScene,
                  child: const Text('Clear'),
                ),
                ElevatedButton(
                  onPressed: _addRandomObject,
                  child: const Text('Add Object'),
                ),
              ],
            ),
          ),
          // Permission dialog overlay
          if (_showPermissionDialog)
            Container(
              color: Colors.black54,
              child: Center(
                child: _PermissionDialog(
                  onGranted: () => setState(() => _showPermissionDialog = false),
                  onSettings: _openSettings,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _onARViewCreated(
    ARSessionManager arSessionManager,
    ARObjectManager arObjectManager,
    ARAnchorManager arAnchorManager,
    ARLocationManager arLocationManager,
  ) async {
    _arSessionManager = arSessionManager;
    _arObjectManager = arObjectManager;
    _arAnchorManager = arAnchorManager;

    await _arSessionManager!.onInitialize(
      showFeaturePoints: false,
      showPlanes: true,
      customPlaneTexturePath: null,
      showWorldOrigin: false,
      handleTaps: true,
      handlePans: true,
      handleRotation: true,
    );

    _arObjectManager!.onInitialize();
    _arSessionManager!.onPlaneOrPointTap = _onPlaneOrPointTap;
  }

  Future<void> _onPlaneOrPointTap(List<ARHitTestResult> hits) async {
    if (hits.isEmpty) return;
    final hit = hits.first;

    // Create an anchor at the tapped plane/point
    final anchor = ARPlaneAnchor(transformation: hit.worldTransform);
    final didAddAnchor = await _arAnchorManager!.addAnchor(anchor);
    if (didAddAnchor != true) return;
    _anchors.add(anchor);

    // Create a node with a 3D model
    final node = ARNode(
      type: NodeType.webGLB,
      uri: 'https://github.com/KhronosGroup/glTF-Sample-Models/raw/master/2.0/Duck/glTF-Binary/Duck.glb',
      scale: vm.Vector3.all(0.2),
      position: vm.Vector3.zero(),
      eulerAngles: vm.Vector3.zero(),
    );

    final didAddNode = await _arObjectManager!.addNode(node, planeAnchor: anchor);
    if (didAddNode == true) {
      _nodes.add(node);
    }
  }

  Future<void> _clearScene() async {
    // Remove all nodes
    for (final node in _nodes) {
      await _arObjectManager?.removeNode(node);
    }
    _nodes.clear();

    // Remove all anchors
    for (final anchor in _anchors) {
      await _arAnchorManager?.removeAnchor(anchor);
    }
    _anchors.clear();
  }

  Future<void> _addRandomObject() async {
    if (_anchors.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Tap on a plane first to place an anchor!')),
      );
      return;
    }

    // Add object to the first anchor
    final anchor = _anchors.first;
    final node = ARNode(
      type: NodeType.webGLB,
      uri: 'https://github.com/KhronosGroup/glTF-Sample-Models/raw/master/2.0/Avocado/glTF-Binary/Avocado.glb',
      scale: vm.Vector3.all(0.1),
      position: vm.Vector3(0.3, 0, 0), // Offset from anchor
      eulerAngles: vm.Vector3.zero(),
    );

    final didAddNode = await _arObjectManager!.addNode(node, planeAnchor: anchor);
    if (didAddNode == true) {
      _nodes.add(node);
    }
  }

  void _openSettings() async {
    const intent = AndroidIntent(
      action: 'android.settings.APPLICATION_DETAILS_SETTINGS',
      data: 'package:com.example.arapp',
      flags: [Flag.FLAG_ACTIVITY_NEW_TASK],
    );
    await intent.launch();
  }
}

class _HelpBanner extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.4),
        borderRadius: BorderRadius.circular(12),
      ),
      child: const Padding(
        padding: EdgeInsets.all(12.0),
        child: Text(
          'Move your phone to detect planes.\nTap to place objects on planes.\nUse buttons below to manage scene.',
          style: TextStyle(color: Colors.white),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}

class _PermissionDialog extends StatelessWidget {
  final VoidCallback onGranted;
  final VoidCallback onSettings;

  const _PermissionDialog({
    required this.onGranted,
    required this.onSettings,
  });

  @override
  Widget build(BuildContext context) {
    return Dialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const Icon(
              Icons.camera_alt,
              size: 64,
              color: Colors.blue,
            ),
            const SizedBox(height: 16),
            const Text(
              'Camera Permission Required',
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            const Text(
              'This app needs camera permission for AR functionality. Please grant camera permission in settings.',
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                TextButton(
                  onPressed: onGranted,
                  child: const Text('I\'ve Granted'),
                ),
                ElevatedButton(
                  onPressed: onSettings,
                  child: const Text('Open Settings'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
