import 'package:flutter/material.dart';
import 'package:model_viewer_plus/model_viewer_plus.dart';

class ARSceneViewerScreen extends StatelessWidget {
  const ARSceneViewerScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Stack(
          children: [
            const ModelViewer(
              src: 'https://modelviewer.dev/shared-assets/models/Astronaut.glb',
              alt: 'AR model',
              ar: true,
              arModes: ['scene-viewer', 'webxr', 'quick-look'],
              arPlacement: ArPlacement.floor,
              cameraControls: true,
              autoRotate: false,
              disableZoom: false,
              interactionPrompt: InteractionPrompt.whenFocused,
              iosSrc: 'https://modelviewer.dev/shared-assets/models/Astronaut.usdz',
            ),
            Positioned(
              left: 16,
              right: 16,
              top: 16,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: Colors.black.withOpacity(0.45),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Padding(
                  padding: EdgeInsets.all(12.0),
                  child: Text(
                    'Tap the AR button to place on floor.\nPinch to zoom, drag to rotate. Two-finger rotate to turn. ',
                    style: TextStyle(color: Colors.white),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),
            )
          ],
        ),
      ),
    );
  }
}
