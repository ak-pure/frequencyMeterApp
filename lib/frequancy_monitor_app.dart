// import 'dart:async';
// import 'dart:typed_data';
// import 'package:flutter/material.dart';
// import 'package:fl_chart/fl_chart.dart';
// import 'package:usb_serial/usb_serial.dart';

// class FrequancyMonitorApp extends StatefulWidget {
//   static const String routeName = '/frequancy-monitor-screen';
//   const FrequancyMonitorApp({super.key});

//   @override
//   State<FrequancyMonitorApp> createState() => _FrequancyMonitorAppState();
// }

// class _FrequancyMonitorAppState extends State<FrequancyMonitorApp> {
//   UsbPort? _port;
//   List<FlSpot> dataPoints = [];
//   int _xCounter = 0;
//   Timer? _timer;
//   double pollingInterval = 1.0; // Default 1 second

//   @override
//   void initState() {
//     super.initState();
//     _getUSBDevices();
//   }

//   Future<void> _getUSBDevices() async {
//     List<UsbDevice> devices = await UsbSerial.listDevices();
//     if (devices.isNotEmpty) {
//       _connectToDevice(devices.first);
//     }
//   }

//   Future<void> _connectToDevice(UsbDevice device) async {
//     _port = await device.create();
//     if (!await _port!.open()) {
//       print("Failed to open the port");
//       return;
//     }

//     _port!.setDTR(true);
//     _port!.setRTS(true);
//     _port!.setPortParameters(9600, 8, UsbPort.STOPBITS_1, UsbPort.PARITY_NONE);

//     _port!.inputStream!.listen((event) {
//       String receivedData = String.fromCharCodes(event);
//       double? frequency = double.tryParse(receivedData.trim());
//       if (frequency != null) {
//         setState(() {
//           dataPoints.add(FlSpot(_xCounter.toDouble(), frequency));
//           _xCounter++;
//           if (dataPoints.length > 50) {
//             dataPoints.removeAt(0); // Keep the graph size limited
//           }
//         });
//       }
//     });

//     _startPolling();
//   }

//   void _startPolling() {
//     _timer?.cancel(); // Cancel any existing timer
//     _timer = Timer.periodic(
//       Duration(milliseconds: (pollingInterval * 1000).toInt()),
//       (timer) {
//         _port!.write(
//           Uint8List.fromList("?".codeUnits),
//         ); // Request frequency data
//       },
//     );
//   }

//   @override
//   void dispose() {
//     _timer?.cancel();
//     _port?.close();
//     super.dispose();
//   }

//   void _sendCommand(String command) {
//     if (_port != null) {
//       _port!.write(Uint8List.fromList(command.codeUnits));
//     }
//   }

//   void _setPollingRate(double interval) {
//     setState(() {
//       pollingInterval = interval;
//       _startPolling();
//     });
//   }

//   Widget _leftTitleWidgets(double value, TitleMeta meta) {
//     const style = TextStyle(fontSize: 12);
//     return SideTitleWidget(
//       space: 8.0,
//       meta: meta,
//       child: Text(
//         value.toStringAsFixed(1),
//         style: style,
//       ), // ✅ Required meta argument
//     );
//   }

//   Widget _bottomTitleWidgets(double value, TitleMeta meta) {
//     const style = TextStyle(fontSize: 12);
//     return SideTitleWidget(
//       space: 8.0,
//       meta: meta,
//       child: Text(
//         value.toInt().toString(),
//         style: style,
//       ), // ✅ Required meta argument
//     );
//   }

//   @override
//   Widget build(BuildContext context) {
//     return Scaffold(
//       appBar: AppBar(
//         title: Text(
//           "Frequency Monitor",
//           style: TextStyle(
//             fontSize: 20,
//             color: Colors.blue,
//           ),
//         ),
//       ),
//       body: Padding(
//         padding: const EdgeInsets.all(16.0),
//         child: Column(
//           children: [
//             SizedBox(height: 20),
//             Expanded(
//               child: LineChart(
//                 LineChartData(
//                   gridData: FlGridData(show: true),
//                   titlesData: FlTitlesData(
//                     leftTitles: AxisTitles(
//                       sideTitles: SideTitles(
//                         showTitles: true,
//                         getTitlesWidget: _leftTitleWidgets,
//                       ),
//                     ),
//                     bottomTitles: AxisTitles(
//                       sideTitles: SideTitles(
//                         showTitles: true,
//                         getTitlesWidget: _bottomTitleWidgets,
//                       ),
//                     ),
//                   ),
//                   borderData: FlBorderData(show: true),
//                   lineBarsData: [
//                     LineChartBarData(
//                       spots: dataPoints,
//                       isCurved: true,
//                       color: Colors.blue,
//                       dotData: FlDotData(show: false),
//                       belowBarData: BarAreaData(show: false),
//                     ),
//                   ],
//                 ),
//                 duration:
//                     Duration(milliseconds: 250), // Updated animation duration
//                 curve: Curves.easeInOut, // Updated animation curve
//               ),
//             ),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceAround,
//               children: [
//                 ElevatedButton(
//                   onPressed: () => _sendCommand("1"),
//                   child: Text("500 Hz"),
//                 ),
//                 ElevatedButton(
//                   onPressed: () => _sendCommand("2"),
//                   child: Text("1 kHz"),
//                 ),
//                 ElevatedButton(
//                   onPressed: () => _sendCommand("3"),
//                   child: Text("2 kHz"),
//                 ),
//               ],
//             ),
//             SizedBox(height: 16),
//             Text(
//               "Polling Interval: ${pollingInterval}s",
//               style: TextStyle(color: Colors.blue),
//             ),
//             SizedBox(height: 16),
//             Row(
//               mainAxisAlignment: MainAxisAlignment.spaceAround,
//               children: [
//                 CustomButton(
//                   onPressed: () => _setPollingRate(1),
//                   title: "1 sec",
//                 ),
//                 CustomButton(
//                   onPressed: () => _setPollingRate(0.1),
//                   title: "0.1 sec",
//                 ),
//                 CustomButton(
//                   onPressed: () => _setPollingRate(0.01),
//                   title: "0.01 sec",
//                 ),
//               ],
//             ),
//             SizedBox(height: 20),
//           ],
//         ),
//       ),
//     );
//   }
// }

// class CustomButton extends StatelessWidget {
//   final String title;
//   final Function()? onPressed;
//   const CustomButton({
//     super.key,
//     this.onPressed,
//     required this.title,
//   });

//   @override
//   Widget build(BuildContext context) {
//     return ElevatedButton(
//       onPressed: onPressed,
//       style: ButtonStyle(
//         backgroundColor: WidgetStateProperty.all(Colors.blue),
//         shape: WidgetStateProperty.all(
//           RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
//         ),
//       ),
//       child: Text(
//         title,
//         style: TextStyle(
//           color: Colors.white,
//           fontSize: 16,
//           fontWeight: FontWeight.w500,
//         ),
//       ),
//     );
//   }
// }
