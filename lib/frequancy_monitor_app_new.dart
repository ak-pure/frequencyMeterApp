import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:usb_serial/usb_serial.dart';
import 'package:fl_chart/fl_chart.dart';



class FrequencyMonitorScreen extends StatefulWidget
{
  static const String routeName = '/frequancy-monitor-screen';  const FrequencyMonitorScreen({super.key});

  @override
  State<FrequencyMonitorScreen> createState() => _FrequencyMonitorScreenState();
}

class _FrequencyMonitorScreenState extends State<FrequencyMonitorScreen>
{
  // USB Serial
  UsbPort? _port;
  bool _isConnected = false;
  int _baudRate = 9600;
  String _status = "Disconnected";
  StreamSubscription<Uint8List>? _subscription;

  // Frequency Data
  final List<double> _measuredFrequencies = [];
  final List<double> _generatedFrequencies = [];
  double _currentMeasuredFreq = 0.0;
  double _currentGeneratedFreq = 1000.0;
  final List<String> _log = [];
  final ScrollController _scrollController = ScrollController();

  // UI
  final TextEditingController _intervalController = TextEditingController(text: "1000");
  Timer? _updateTimer;
  String _currentInterval = "1.0 sec";
  static const int _maxDataPoints = 10000;
  static const List<int> _baudRates = [9600, 19200, 38400, 57600, 115200];

  @override
  void initState()
  {
    super.initState();
    _initUsbListener();
    _getPorts();
  }

  void _initUsbListener()
  {
    UsbSerial.usbEventStream?.listen((UsbEvent event) {_getPorts();});
  }

  Future<void> _getPorts() async
  {
    try
    {
      List<UsbDevice> devices = await UsbSerial.listDevices();
      setState(()
      {
        _status = devices.isEmpty
            ? "No USB devices found"
            : "Found ${devices.length} device(s)";
      });
    } catch (e)
    {
      _updateStatus("Error scanning devices: ${e.toString()}");
    }
  }

  Future<void> _connect() async
  {
    if (_isConnected) return;

    try
    {
      final devices = await UsbSerial.listDevices();
      if (devices.isEmpty)
      {
        _updateStatus("No CH340 device found");
        return;
      }

      _port = await devices.first.create();
      if (!await _port!.open())
      {
        _updateStatus("Failed to open port");
        return;
      }

      await _port!.setDTR(true);
      await _port!.setRTS(true);
      await _port!.setPortParameters(
        _baudRate,
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );

      _subscription = _port!.inputStream?.listen(_onDataReceived);

      setState(() {
        _isConnected = true;
        _status = "Connected @ $_baudRate baud";
      });

      _updateTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
        setState(() {});
      });
    } catch (e) {
      _updateStatus("Connection error: ${e.toString()}");
      _disconnect();
    }
  }

  void _onDataReceived(Uint8List data) {
    final text = String.fromCharCodes(data).trim();
    if (text.startsWith("MEAS:") && text.contains(",GEN:")) {
      final parts = text.split(",");
      final measPart = parts[0].split(":");
      final genPart = parts[1].split(":");

      setState(() {
        _currentMeasuredFreq = double.tryParse(measPart[1]) ?? 0.0;
        _currentGeneratedFreq = double.tryParse(genPart[1]) ?? 1000.0;

        _measuredFrequencies.add(_currentMeasuredFreq);
        _generatedFrequencies.add(_currentGeneratedFreq);

        if (_measuredFrequencies.length > _maxDataPoints) {
          _measuredFrequencies.removeAt(0);
          _generatedFrequencies.removeAt(0);
        }

        _log.add("${DateTime.now().toString().substring(11, 19)}: "
            "Measured=${_currentMeasuredFreq.toStringAsFixed(2)}Hz, "
            "Generated=${_currentGeneratedFreq.toStringAsFixed(2)}Hz");

        _scrollToBottom();
      });
    }
  }

  void _setMeasurementInterval(String? interval)
  {
    // Add `?` and change return type
    if (interval == null || !_isConnected || _port == null) return;

    String command;
    switch (interval)
    {
      case "0.01 sec":
        command = '2';
        break;
      case "0.1 sec":
        command = '1';
        break;
      case "1.0 sec":
        command = '0';
        break;
      default:
        return;
    }

    // Fire-and-forget the async operation
    _port!.write(Uint8List.fromList(command.codeUnits)).then((_)
    {
      setState(()
      {
        _currentInterval = interval;
        _log.add("Interval set to $interval");
        _scrollToBottom();
      });
    }).catchError((e) {
      _updateStatus("Error setting interval: ${e.toString()}");
    });
  }

  Future<void> _setGeneratedFrequency(double freq) async {
    if (!_isConnected || _port == null) return;
    try {
      await _port!.write(Uint8List.fromList('F${freq.round()}'.codeUnits));
      setState(() {
        _currentGeneratedFreq = freq;
        _log.add("Set generated freq to ${freq.round()}Hz");
        _scrollToBottom();
      });
    } catch (e) {
      _updateStatus("Error setting frequency: ${e.toString()}");
    }
  }

  void _disconnect()
  {
    _updateTimer?.cancel();
    _subscription?.cancel();
    _subscription = null;
    _port?.close();
    _port = null;
    setState(()
    {
      _isConnected = false;
      _status = "Disconnected";
    });
  }

  void _updateStatus(String message)
  {
    setState(() => _status = message);
  }

  void _scrollToBottom()
  {
    WidgetsBinding.instance.addPostFrameCallback((_)
    {
      if (_scrollController.hasClients)
      {
        _scrollController.animateTo(_scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
        );
      }
    });
  }

  Widget _buildChart()
  {
    return SizedBox(
      height: 300,
      child: LineChart(
        LineChartData(
          gridData: FlGridData(show: true),
          titlesData: FlTitlesData(
            bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true)),
            leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (value, meta) => Text("${value.toInt()}Hz"),),
            ),
          ),
          borderData: FlBorderData(show: true),
          minX: 0,
          maxX: _measuredFrequencies.length > 0
              ? _measuredFrequencies.length - 1
              : 1,
          minY: 0,
          maxY: _measuredFrequencies.isNotEmpty
              ? (_measuredFrequencies.reduce((a, b) => a > b ? a : b) * 1.1)
                  .clamp(100, double.infinity)
              : 1000,
          lineBarsData: [
            LineChartBarData(
              spots: _measuredFrequencies
                  .asMap()
                  .entries
                  .map((e) => FlSpot(e.key.toDouble(), e.value))
                  .toList(),
              isCurved: true,
              color: Colors.blue,
              dotData: FlDotData(show: false),
              belowBarData: BarAreaData(show: false),
            ),
            LineChartBarData(
              spots: _generatedFrequencies
                  .asMap()
                  .entries
                  .map((e) => FlSpot(e.key.toDouble(), e.value))
                  .toList(),
              isCurved: true,
              color: Colors.green,
              dotData: FlDotData(show: false),
            ),
          ],
        ),
      ),
    );
  }

  @override
  void dispose()
  {
    _updateTimer?.cancel();
    _subscription?.cancel();
    _port?.close();
    _scrollController.dispose();
    _intervalController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dual Frequency Monitor'),
        actions: [IconButton(icon: const Icon(Icons.refresh), onPressed: _getPorts,),],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // Connection Status
            Row(
              children: [
                Expanded(
                  child: Text(
                    _status,
                    style: TextStyle(
                      color: _isConnected ? Colors.green : Colors.red,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                FilledButton(
                  onPressed: _isConnected ? _disconnect : _connect,
                  child: Text(_isConnected ? 'DISCONNECT' : 'CONNECT'),
                ),
              ],
            ),
            const SizedBox(height: 16),

            // Baud Rate & Interval Controls
            Row(
              children: [
                Expanded(
                  child: DropdownMenu<int>(
                    initialSelection: _baudRate,
                    onSelected: (value) => setState(() => _baudRate = value!),
                    dropdownMenuEntries: _baudRates
                        .map((rate) =>
                            DropdownMenuEntry(value: rate, label: '$rate baud'))
                        .toList(),
                    enabled: !_isConnected,
                    // width: 120,
                    label: const Text('Baud'),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: DropdownMenu<String>(
                    initialSelection: _currentInterval,
                    onSelected: _setMeasurementInterval, // Now compatible

                    dropdownMenuEntries: const [
                      DropdownMenuEntry(value: "1.0 sec", label: "1.0 sec"),
                      DropdownMenuEntry(value: "0.1 sec", label: "0.1 sec"),
                      DropdownMenuEntry(value: "0.01 sec", label: "0.01 sec"),
                    ],
                    // width: 120,
                    label: const Text('Interval'),
                  ),
                )
              ],
            ),
            const SizedBox(height: 16),

            // Frequency Generator Controls
            Card(
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  children: [
                    const Text("Generated Frequency",
                        style: TextStyle(fontWeight: FontWeight.bold)),
                    Slider(
                      value: _currentGeneratedFreq,
                      min: 1,
                      max: 10000,
                      divisions: 100,
                      label: _currentGeneratedFreq.round().toString(),
                      onChanged: _isConnected ? _setGeneratedFrequency : null,
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                      children: [
                        FilledButton(
                          onPressed: _isConnected
                              ? () => _setGeneratedFrequency(1000)
                              : null,
                          child: const Text("1kHz"),
                        ),
                        FilledButton(
                          onPressed: _isConnected
                              ? () => _setGeneratedFrequency(5000)
                              : null,
                          child: const Text("5kHz"),
                        ),
                        FilledButton(
                          onPressed: _isConnected
                              ? () => _setGeneratedFrequency(10000)
                              : null,
                          child: const Text("10kHz"),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Chart
            Expanded(
              flex: 2,
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: _measuredFrequencies.isNotEmpty
                      ? _buildChart()
                      : const Center(child: Text("Waiting for data...")),
                ),
              ),
            ),
            const SizedBox(height: 16),

            // Log Console
            Expanded(
              child: Card(
                child: Padding(
                  padding: const EdgeInsets.all(8.0),
                  child: ListView.builder(
                    controller: _scrollController,
                    itemCount: _log.length,
                    itemBuilder: (context, index) => Text(
                      _log[index],
                      style: const TextStyle(fontFamily: 'RobotoMono'),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
