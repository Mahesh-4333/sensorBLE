import 'package:flutter/material.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:excel/excel.dart' hide Border;
import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

class Record {
  final int moisture;
  final double temperature;
  final String timestamp;

  Record({
    required this.moisture,
    required this.temperature,
    required this.timestamp,
  });
}

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  _HomePageState createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final db = FirebaseDatabase.instance.ref('ground');
  Record? latest;
  List<Record> history = [];
  bool bleInProgress = false;

  @override
  void initState() {
    super.initState();
    db.onValue.listen((evt) {
      final data = evt.snapshot.value;
      if (data is Map) {
        try {
          final moisture = data['moisture'] as int?;
          final tempVal = data['temperature'];
          final timestamp = data['timestamp'] as String?;

          if (moisture != null && timestamp != null && tempVal != null) {
            final temperature = (tempVal as num).toDouble();
            final newRec = Record(
              moisture: moisture,
              temperature: temperature,
              timestamp: timestamp,
            );

            if (latest == null ||
                latest!.moisture != newRec.moisture ||
                latest!.temperature != newRec.temperature ||
                latest!.timestamp != newRec.timestamp) {
              setState(() {
                latest = newRec;
                history.insert(0, newRec);
              });
            }
          }
        } catch (e) {
          debugPrint("Data parsing error: $e");
        }
      }
    });
  }

  void clearHistory() {
    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Clear History"),
        content: Text("Are you sure you want to clear all records?"),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel"),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                history.clear();
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(
                context,
              ).showSnackBar(SnackBar(content: Text("History cleared")));
            },
            child: Text("Clear", style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> exportToExcel() async {
    var excel = Excel.createExcel();
    var sheet = excel['Sheet1'];

    sheet.appendRow(['Timestamp', 'Moisture (%)', 'Temperature (°C)']);

    for (var r in history) {
      sheet.appendRow([r.timestamp, r.moisture, r.temperature]);
    }

    final bytes = excel.encode();
    if (bytes == null) return;

    final dir = await getApplicationDocumentsDirectory();
    final appFolder = Directory("${dir.path}/EnvMonitorExports");
    if (!appFolder.existsSync()) {
      appFolder.createSync(recursive: true);
    }

    final filePath =
        "${appFolder.path}/env_history_${DateTime.now().millisecondsSinceEpoch}.xlsx";
    final file = File(filePath);
    await file.writeAsBytes(bytes);

    if (!mounted) return;

    await Share.shareXFiles([
      XFile(filePath),
    ], text: "Environment Monitor Data 📊");

    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text("Exported & shared: $filePath")));
  }

  List<FlSpot> getMoistureSpots() {
    return List.generate(
      history.length,
      (i) => FlSpot(i.toDouble(), history[i].moisture.toDouble()),
    );
  }

  List<FlSpot> getTemperatureSpots() {
    return List.generate(
      history.length,
      (i) => FlSpot(i.toDouble(), history[i].temperature),
    );
  }

  void showBLECredentialDialog() {
    final ssidController = TextEditingController();
    final passwordController = TextEditingController();

    showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text("Send Wi-Fi Credentials"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: ssidController,
              decoration: InputDecoration(labelText: 'SSID'),
            ),
            TextField(
              controller: passwordController,
              decoration: InputDecoration(labelText: 'Password'),
              obscureText: true,
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text("Cancel"),
          ),
          TextButton(
            onPressed: () async {
              final ssid = ssidController.text.trim();
              final pass = passwordController.text.trim();
              Navigator.pop(context);
              if (ssid.isNotEmpty && pass.isNotEmpty) {
                await sendBLECredentials(ssid, pass);
              }
            },
            child: Text("Send"),
          ),
        ],
      ),
    );
  }

  Future<void> sendBLECredentials(String ssid, String password) async {
    if (bleInProgress) return;
    bleInProgress = true;
    BluetoothDevice? targetDevice;

    try {
      if (FlutterBluePlus.adapterStateNow == BluetoothAdapterState.off) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("❌ Please turn on Bluetooth")));
        return;
      }

      await FlutterBluePlus.startScan(timeout: Duration(seconds: 5));

      final results = await FlutterBluePlus.scanResults.first;
      for (ScanResult r in results) {
        if (r.device.advName == "ESP32 WiFi Config") {
          targetDevice = r.device;
          await FlutterBluePlus.stopScan();
          break;
        }
      }

      if (targetDevice == null) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text("❌ ESP32 not found")));
        return;
      }

      await targetDevice.connect(timeout: Duration(seconds: 10));
      final services = await targetDevice.discoverServices();

      final service = services.firstWhere(
        (s) => s.uuid.toString().toLowerCase().contains("6e400001"),
        orElse: () => throw Exception("Service not found"),
      );

      final rxChar = service.characteristics.firstWhere(
        (c) => c.uuid.toString().toLowerCase().contains("6e400002"),
        orElse: () => throw Exception("Characteristic not found"),
      );

      final combined = "$ssid,$password";
      await rxChar.write(combined.codeUnits, withoutResponse: true);

      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("✅ Credentials sent to ESP32")));
    } catch (e) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text("❌ BLE error: $e")));
    } finally {
      await targetDevice?.disconnect();
      bleInProgress = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    // if (!ScreenUtil.initialized) {
    //   ScreenUtil.init(context);
    // }
    return Scaffold(
      appBar: AppBar(
        title: Padding(
          padding: EdgeInsets.only(top: 10.h, left: 10.w, right: 5.w),
          child: Row(
            children: [
              Text(
                'Sensor Monitor',
                style: TextStyle(
                  color: Color.fromARGB(255, 72, 71, 71),
                  fontSize: 22.sp,
                  fontWeight: FontWeight.bold,
                ),
              ),
              Spacer(),
              IconButton(
                icon: Icon(Icons.wifi, size: 26.sp),
                onPressed: showBLECredentialDialog,
              ),
              IconButton(
                icon: Icon(Icons.download_rounded, size: 30.sp),
                onPressed: exportToExcel,
              ),
            ],
          ),
        ),
      ),
      body: Padding(
        padding: EdgeInsets.all(20.w),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (latest != null) ...[
                Text(
                  'Live Data',
                  style: TextStyle(
                    fontSize: 20.sp,
                    color: Color.fromARGB(255, 84, 83, 83),
                    fontWeight: FontWeight.bold,
                  ),
                ),
                SizedBox(height: 10.h),
                Text(
                  'Moisture: ${latest!.moisture} %',
                  style: TextStyle(fontSize: 16.sp),
                ),
                SizedBox(height: 6.h),
                Text(
                  'Temperature: ${latest!.temperature.toStringAsFixed(2)} °C',
                  style: TextStyle(fontSize: 16.sp),
                ),
                SizedBox(height: 6.h),
                Text(
                  'Time: ${latest!.timestamp}',
                  style: TextStyle(fontSize: 16.sp),
                ),
              ] else
                Center(child: CircularProgressIndicator()),
              SizedBox(height: 20.h),
              Row(
                children: [
                  Text(
                    'History',
                    style: TextStyle(
                      fontSize: 20.sp,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  Spacer(),
                  ElevatedButton(
                    onPressed: clearHistory,
                    child: Text(
                      "Reset",
                      style: TextStyle(
                        fontSize: 13.sp,
                        color: Color.fromARGB(255, 242, 66, 66),
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
              SizedBox(height: 10.h),
              ListView.builder(
                physics: NeverScrollableScrollPhysics(),
                shrinkWrap: true,
                itemCount: history.length,
                itemBuilder: (_, i) {
                  final r = history[i];
                  return Card(
                    margin: EdgeInsets.symmetric(vertical: 4.h),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(40.r),
                    ),
                    elevation: 2,
                    child: ListTile(
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(40.r),
                      ),
                      title: Text(
                        r.timestamp,
                        style: TextStyle(fontSize: 14.sp),
                      ),
                      subtitle: Text(
                        'Moisture: ${r.moisture}%, Temp: ${r.temperature.toStringAsFixed(2)}°C',
                        style: TextStyle(fontSize: 14.sp),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
