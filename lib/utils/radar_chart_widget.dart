/* /* /* import 'package:flutter/material.dart';
import 'package:flutter_radar_chart/flutter_radar_chart.dart';

class RadarChartWidget extends StatelessWidget {
  final Map<String, int> moodScores;

  const RadarChartWidget({super.key, required this.moodScores});

  @override
  Widget build(BuildContext context) {
    final features = moodScores.keys.toList();
    final values = moodScores.values.map((e) => e.toDouble()).toList();

    final data = [values];

    // Radar chart requires at least 3 features
    if (features.length < 3) {
      return const Center(
        child: Text("Not enough data to generate radar chart."),
      );
    }

    return SizedBox(
      height: 300,
      width: 300,
      child: RadarChart(
        features: features,
        data: data,
        ticks: const [5, 10, 15, 20, 25, 30], // Adjust based on your max score
        graphColors: const [Colors.blueAccent],
      ),
    );
  }
}
 */

import 'dart:typed_data';
import 'dart:ui' as ui;
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_radar_chart/flutter_radar_chart.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';

class RadarChartWidget extends StatefulWidget {
  final Map<String, double> subScores;
  final String mood;

  const RadarChartWidget({
    super.key,
    required this.subScores,
    required this.mood,
  });

  @override
  State<RadarChartWidget> createState() => _RadarChartWidgetState();
}

class _RadarChartWidgetState extends State<RadarChartWidget> {
  final GlobalKey _chartKey = GlobalKey();

  Future<void> _downloadChartImage() async {
    try {
      final status = await Permission.storage.request();
      if (!status.isGranted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Storage permission is required.")),
        );
        return;
      }

      RenderRepaintBoundary boundary =
          _chartKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      ui.Image image = await boundary.toImage(pixelRatio: 3.0);
      ByteData? byteData = await image.toByteData(
        format: ui.ImageByteFormat.png,
      );
      Uint8List pngBytes = byteData!.buffer.asUint8List();

      final result = await ImageGallerySaver.saveImage(
        pngBytes,
        name: "${widget.mood}_radar_chart",
      );

      if (result['isSuccess'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text("Radar chart saved to gallery.")),
        );
      } else {
        throw Exception("Failed to save image");
      }
    } catch (e) {
      debugPrint("Error saving radar chart: $e");
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(const SnackBar(content: Text("Error saving chart.")));
    }
  }

  @override
  Widget build(BuildContext context) {
    final features = widget.subScores.keys.toList();
    final values = [widget.subScores.values.toList()];
    const ticks = [5, 10, 15, 20];

    if (features.length < 3) {
      return const Center(
        child: Text("Not enough subdomains to generate a radar chart."),
      );
    }

    return Column(
      children: [
        RepaintBoundary(
          key: _chartKey,
          child: SizedBox(
            height: 300,
            width: 300,
            child: RadarChart(
              features: features,
              data: values,
              ticks: ticks,
              graphColors: const [Colors.teal],
              outlineColor: Colors.teal.shade100,
              axisColor: Colors.grey,
              featuresTextStyle: const TextStyle(fontSize: 14),
              chartRadiusFactor: 0.8,
            ),
          ),
        ),
        const SizedBox(height: 12),
        IconButton(
          icon: const Icon(Icons.download, color: Colors.teal),
          onPressed: _downloadChartImage,
          tooltip: 'Download Chart',
        ),
      ],
    );
  }
}
 */

import 'package:flutter/material.dart';
import 'package:flutter_radar_chart/flutter_radar_chart.dart';

class RadarChartWidget extends StatelessWidget {
  final Map<String, int> subdomainScores;

  const RadarChartWidget({super.key, required this.subdomainScores});

  @override
  Widget build(BuildContext context) {
    final features = subdomainScores.keys.toList();
    final values = subdomainScores.values.map((e) => e.toDouble()).toList();
    final data = [values];

    if (features.length < 3) {
      return const Center(
        child: Text("Not enough data to generate radar chart."),
      );
    }

    final maxValue = _getNextTick(
      subdomainScores.values.reduce((a, b) => a > b ? a : b),
    );

    final ticks = List.generate(
      5,
      (index) => ((index + 1) * (maxValue / 5)).round(),
    );

    return SizedBox(
      height: 300,
      width: 300,
      child: RadarChart(
        ticks: ticks,
        features: features,
        data: data,
        graphColors: const [Colors.blueAccent],
        featuresTextStyle: const TextStyle(fontSize: 12, color: Colors.black),
      ),
    );
  }

  int _getNextTick(int maxScore) {
    if (maxScore <= 10) return 10;
    if (maxScore <= 20) return 20;
    if (maxScore <= 30) return 30;
    if (maxScore <= 40) return 40;
    return ((maxScore / 10).ceil() + 1) * 10;
  }
}
 */

// radar_chart_widget.dart
/* import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_radar_chart/flutter_radar_chart.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:permission_handler/permission_handler.dart';
//import 'package:path_provider/path_provider.dart';
import 'package:screenshot/screenshot.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
//import 'dart:io';
//import 'dart:ui' as ui;

class RadarChartWidget extends StatefulWidget {
  final Map<String, int> subdomainScores;

  const RadarChartWidget({super.key, required this.subdomainScores});

  @override
  State<RadarChartWidget> createState() => _RadarChartWidgetState();
}

class _RadarChartWidgetState extends State<RadarChartWidget> {
  final ScreenshotController screenshotController = ScreenshotController();

  Future<void> _saveChartToGallery() async {
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      Fluttertoast.showToast(msg: "Storage permission denied");
      return;
    }

    final image = await screenshotController.capture();
    if (image != null) {
      await ImageGallerySaver.saveImage(
        Uint8List.fromList(image),
        quality: 100,
      );
      Fluttertoast.showToast(msg: "Radar chart saved to gallery");
    } else {
      Fluttertoast.showToast(msg: "Failed to capture radar chart");
    }
  }

  @override
  Widget build(BuildContext context) {
    final features = widget.subdomainScores.keys.toList();
    final values =
        widget.subdomainScores.values.map((e) => e.toDouble()).toList();
    final data = [values];

    if (features.length < 3) {
      return const Center(
        child: Text("Not enough data to generate radar chart."),
      );
    }

    return Column(
      children: [
        Screenshot(
          controller: screenshotController,
          child: SizedBox(
            height: 300,
            width: 300,
            child: RadarChart(
              features: features,
              data: data,
              ticks: const [5, 10, 15, 20, 25],
              graphColors: const [Colors.deepPurple],
            ),
          ),
        ),
        IconButton(
          icon: const Icon(Icons.download),
          onPressed: _saveChartToGallery,
        ),
      ],
    );
  }
} */

import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_radar_chart/flutter_radar_chart.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:screenshot/screenshot.dart';
import 'package:image_gallery_saver/image_gallery_saver.dart';
import 'package:fluttertoast/fluttertoast.dart';

class RadarChartWidget extends StatefulWidget {
  final Map<String, int> moodScores;

  const RadarChartWidget({super.key, required this.moodScores});

  @override
  State<RadarChartWidget> createState() => _RadarChartWidgetState();
}

class _RadarChartWidgetState extends State<RadarChartWidget> {
  final ScreenshotController screenshotController = ScreenshotController();

  Future<void> _saveRadarChart() async {
    final status = await Permission.storage.request();
    if (!status.isGranted) {
      Fluttertoast.showToast(msg: "Storage permission denied.");
      return;
    }

    final image = await screenshotController.capture();
    if (image != null) {
      final result = await ImageGallerySaver.saveImage(
        Uint8List.fromList(image),
        quality: 100,
        name: "mood_radar_chart_${DateTime.now().millisecondsSinceEpoch}",
      );

      if (result['isSuccess'] == true) {
        Fluttertoast.showToast(msg: "Radar chart saved to gallery!");
      } else {
        Fluttertoast.showToast(msg: "Failed to save radar chart.");
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final features = widget.moodScores.keys.toList();
    final values = widget.moodScores.values.map((e) => e.toDouble()).toList();

    final data = [values];

    if (features.length < 3) {
      return const Center(
        child: Text("Not enough data to generate radar chart."),
      );
    }

    return Column(
      children: [
        Screenshot(
          controller: screenshotController,
          child: SizedBox(
            height: 300,
            width: 300,
            child: RadarChart(
              features: features,
              data: data,
              ticks: const [5, 10, 15, 20, 25, 30],
              graphColors: const [Colors.blueAccent],
            ),
          ),
        ),
        const SizedBox(height: 16),
        ElevatedButton.icon(
          onPressed: _saveRadarChart,
          icon: const Icon(Icons.download),
          label: const Text("Download Chart"),
        ),
      ],
    );
  }
}
