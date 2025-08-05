// import 'package:flutter/material.dart';
// import 'package:firebase_database/firebase_database.dart';
// import 'package:excel/excel.dart' hide Border;
// import 'dart:io';
// import 'package:path_provider/path_provider.dart';
// import 'package:flutter_screenutil/flutter_screenutil.dart';
// import 'package:share_plus/share_plus.dart';
// import 'package:fl_chart/fl_chart.dart';

// class Record {
//   final int moisture;
//   final double temperature;
//   final String timestamp;
//   Record({
//     required this.moisture,
//     required this.temperature,
//     required this.timestamp,
//   });
// }

// class HomePage extends StatefulWidget {
//   const HomePage({super.key});

//   @override
//   _HomePageState createState() => _HomePageState();
// }

// class _HomePageState extends State<HomePage> {
//   final db = FirebaseDatabase.instance.ref('ground');
//   Record? latest;
//   List<Record> history = [];

//   @override
//   void initState() {
//     super.initState();
//     db.onValue.listen((evt) {
//       final data = evt.snapshot.value as Map?;
//       if (data != null) {
//         final newRec = Record(
//           moisture: data['moisture'],
//           temperature: (data['temperature'] as num).toDouble(),
//           timestamp: data['timestamp'],
//         );

//         if (latest == null ||
//             latest!.moisture != newRec.moisture ||
//             latest!.temperature != newRec.temperature ||
//             latest!.timestamp != newRec.timestamp) {
//           setState(() {
//             latest = newRec;
//             history.insert(0, newRec);
//           });
//         }
//       }
//     });
//   }

//   void clearHistory() {
//     showDialog(
//       context: context,
//       builder: (_) => AlertDialog(
//         title: Text("Clear History"),
//         content: Text("Are you sure you want to clear all records?"),
//         actions: [
//           TextButton(
//             onPressed: () => Navigator.pop(context),
//             child: Text("Cancel"),
//           ),
//           TextButton(
//             onPressed: () {
//               setState(() {
//                 history.clear();
//               });
//               Navigator.pop(context);
//               ScaffoldMessenger.of(
//                 context,
//               ).showSnackBar(SnackBar(content: Text("History cleared")));
//             },
//             child: Text("Clear", style: TextStyle(color: Colors.red)),
//           ),
//         ],
//       ),
//     );
//   }

//   Future<void> exportToExcel() async {
//     var excel = Excel.createExcel();
//     var sheet = excel['Sheet1'];

//     sheet.appendRow(['Timestamp', 'Moisture (%)', 'Temperature (°C)']);

//     for (var r in history) {
//       sheet.appendRow([r.timestamp, r.moisture, r.temperature]);
//     }

//     final bytes = excel.encode();
//     if (bytes == null) return;

//     final dir = await getApplicationDocumentsDirectory();
//     final appFolder = Directory("${dir.path}/EnvMonitorExports");
//     if (!appFolder.existsSync()) {
//       appFolder.createSync(recursive: true);
//     }

//     final filePath =
//         "${appFolder.path}/env_history_${DateTime.now().millisecondsSinceEpoch}.xlsx";
//     final file = File(filePath);
//     await file.writeAsBytes(bytes);

//     if (!mounted) return;

//     await Share.shareXFiles([
//       XFile(filePath),
//     ], text: "Environment Monitor Data 📊");

//     ScaffoldMessenger.of(
//       context,
//     ).showSnackBar(SnackBar(content: Text("Exported & shared: $filePath")));
//   }

//   // Build spots for moisture graph
//   List<FlSpot> getMoistureSpots() {
//     List<FlSpot> spots = [];
//     for (int i = 0; i < history.length; i++) {
//       spots.add(FlSpot(i.toDouble(), history[i].moisture.toDouble()));
//     }
//     return spots;
//   }

//   // Build spots for temperature graph
//   List<FlSpot> getTemperatureSpots() {
//     List<FlSpot> spots = [];
//     for (int i = 0; i < history.length; i++) {
//       spots.add(FlSpot(i.toDouble(), history[i].temperature));
//     }
//     return spots;
//   }

//   // Widget buildLineChart(List<FlSpot> spots, Color color, String title) {
//   //   if (spots.isEmpty) {
//   //     // Show empty container if no data, no text
//   //     return Container(
//   //       height: 125.h,
//   //       decoration: BoxDecoration(
//   //         border: Border.all(color: Colors.grey.shade300),
//   //         borderRadius: BorderRadius.circular(8.r),
//   //       ),
//   //     );
//   //   }

//   //   return Container(
//   //     height: 125.h,
//   //     padding: EdgeInsets.symmetric(horizontal: 12.w, vertical: 8.h),
//   //     decoration: BoxDecoration(
//   //       border: Border.all(color: Colors.grey.shade300),
//   //       borderRadius: BorderRadius.circular(8.r),
//   //     ),
//   //     child: LineChart(
//   //       LineChartData(
//   //         lineTouchData: LineTouchData(enabled: false),
//   //         gridData: FlGridData(show: true, drawVerticalLine: false),
//   //         titlesData: FlTitlesData(show: false),
//   //         borderData: FlBorderData(show: false),
//   //         minX: 0,
//   //         maxX: (spots.length - 1).toDouble(),
//   //         minY: spots.map((e) => e.y).reduce((a, b) => a < b ? a : b) - 5,
//   //         maxY: spots.map((e) => e.y).reduce((a, b) => a > b ? a : b) + 5,
//   //         lineBarsData: [
//   //           LineChartBarData(
//   //             spots: spots,
//   //             isCurved: true,
//   //             color: color,
//   //             barWidth: 3,
//   //             dotData: FlDotData(show: false),
//   //           ),
//   //         ],
//   //       ),
//   //     ),
//   //   );
//   // }

//   @override
//   Widget build(BuildContext context) {
//     ScreenUtil.init(context);

//     return Scaffold(
//       appBar: AppBar(
//         title: Padding(
//           padding: EdgeInsets.only(top: 10.h, left: 10.w, right: 5.w),
//           child: Row(
//             children: [
//               Text(
//                 'Sensor Monitor',
//                 style: TextStyle(
//                   color: Color.fromARGB(255, 72, 71, 71),
//                   fontSize: 22.sp,
//                   fontWeight: FontWeight.bold,
//                 ),
//               ),
//               Spacer(),

//               //actions: [
//               IconButton(
//                 icon: Icon(Icons.download_rounded, size: 30.sp),
//                 onPressed: exportToExcel,
//                 tooltip: 'Export to Excel',
//               ),
//             ],
//             // ]
//           ),
//         ),
//       ),
//       body: Padding(
//         padding: EdgeInsets.all(20.w),
//         child: SingleChildScrollView(
//           child: Column(
//             crossAxisAlignment: CrossAxisAlignment.stretch,
//             children: [
//               if (latest != null) ...[
//                 Text(
//                   'Live Data',
//                   style: TextStyle(
//                     fontSize: 20.sp,
//                     color: Color.fromARGB(255, 84, 83, 83),
//                     fontWeight: FontWeight.bold,
//                   ),
//                 ),
//                 SizedBox(height: 10.h),
//                 Text(
//                   'Moisture: ${latest!.moisture} %',
//                   style: TextStyle(
//                     fontSize: 16.sp,
//                     color: Color.fromARGB(255, 52, 52, 52),
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//                 SizedBox(height: 6.h),
//                 Text(
//                   'Temperature: ${latest!.temperature.toStringAsFixed(2)} °C',
//                   style: TextStyle(
//                     fontSize: 16.sp,
//                     color: Color.fromARGB(255, 52, 52, 52),
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//                 SizedBox(height: 6.h),
//                 Text(
//                   'Time: ${latest!.timestamp}',
//                   style: TextStyle(
//                     fontSize: 16.sp,
//                     color: Color.fromARGB(255, 52, 52, 52),
//                     fontWeight: FontWeight.w500,
//                   ),
//                 ),
//               ] else
//                 Center(child: CircularProgressIndicator()),
//               SizedBox(height: 20.h),
//               Row(
//                 children: [
//                   Text(
//                     'History',
//                     style: TextStyle(
//                       fontSize: 20.sp,
//                       color: Color.fromARGB(255, 84, 83, 83),
//                       fontWeight: FontWeight.bold,
//                     ),
//                   ),
//                   Spacer(),
//                   // Container(
//                   //   decoration: BoxDecoration(
//                   //     color: Color.fromARGB(255, 220, 219, 219),
//                   //     borderRadius: BorderRadius.circular(50.r),
//                   //   ),
//                   ElevatedButton(
//                     onPressed: clearHistory,
//                     child: Text(
//                       "Reset",
//                       style: TextStyle(
//                         fontSize: 13.sp,
//                         color: Color.fromARGB(255, 242, 66, 66),
//                         fontWeight: FontWeight.bold,
//                         //decoration: TextDecoration.underline,
//                       ),
//                     ),
//                   ),
//                   //),
//                 ],
//               ),

//               SizedBox(height: 10.h),
//               ListView.builder(
//                 physics: NeverScrollableScrollPhysics(), // disable inner scroll
//                 shrinkWrap: true, // wrap content height
//                 itemCount: history.length,
//                 itemBuilder: (_, i) {
//                   final r = history[i];
//                   return Card(
//                     margin: EdgeInsets.symmetric(vertical: 4.h),
//                     shape: RoundedRectangleBorder(
//                       borderRadius: BorderRadius.circular(40.r),
//                     ),
//                     elevation: 2,
//                     child: ListTile(
//                       shape: RoundedRectangleBorder(
//                         borderRadius: BorderRadius.circular(40.r),
//                       ),
//                       title: Text(
//                         r.timestamp,
//                         style: TextStyle(
//                           fontSize: 14.sp,
//                           color: Color(0xFF000000),
//                           fontWeight: FontWeight.w400,
//                         ),
//                       ),
//                       subtitle: Text(
//                         'Moisture: ${r.moisture}%, Temp: ${r.temperature.toStringAsFixed(2)}°C',
//                         style: TextStyle(
//                           fontSize: 14.sp,
//                           color: Color(0xFF000000),
//                           fontWeight: FontWeight.w400,
//                         ),
//                       ),
//                     ),
//                   );
//                 },
//               ),
//               SizedBox(height: 5.h),
//               // Text(
//               //   'Moisture Over Time',
//               //   style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
//               // ),
//               // buildLineChart(getMoistureSpots(), Colors.blue, "Moisture"),
//               // SizedBox(height: 20.h),
//               // Text(
//               //   'Temperature Over Time',
//               //   style: TextStyle(fontSize: 18.sp, fontWeight: FontWeight.bold),
//               // ),
//               // buildLineChart(getTemperatureSpots(), Colors.red, "Temperature"),
//               //SizedBox(height: 10.h),
//               // ElevatedButton.icon(
//               //   onPressed: exportToExcel,
//               //   icon: Icon(Icons.download_rounded),
//               //   label: Text(
//               //     'Export to Excel',
//               //     style: TextStyle(fontSize: 16.sp),
//               //   ),
//               //   style: ElevatedButton.styleFrom(
//               //     padding: EdgeInsets.symmetric(vertical: 12.h),
//               //   ),
//               // ),
//             ],
//           ),
//         ),
//       ),
//     );
//   }
// }
