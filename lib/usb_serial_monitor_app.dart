import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:usb_serial/usb_serial.dart';

class USBSerialMonitorApp extends StatelessWidget
{
  static const String routeName = '/usb-serial-monitor-screen';
  const USBSerialMonitorApp({super.key});

  @override
  Widget build(BuildContext context)
  {
    return const SerialMonitorScreen();
  }
}

class SerialMonitorScreen extends StatefulWidget
{
  const SerialMonitorScreen({super.key});

  @override
  State<SerialMonitorScreen> createState() => _SerialMonitorScreenState();
}

class _SerialMonitorScreenState extends State<SerialMonitorScreen>
{
  UsbPort? _port;
  bool _isConnected = false;
  int _baudRate = 9600;
  String _status = "Disconnected";
  final List<String> _log = [];
  final TextEditingController _sendController = TextEditingController();
  StreamSubscription<Uint8List>? _subscription;
  final ScrollController _scrollController = ScrollController();

  static const List<int> _baudRates =
  [
    300,
    600,
    1200,
    2400,
    4800,
    9600,
    14400,
    19200,
    28800,
    38400,
    57600,
    115200,
  ];

  @override
  void initState()
  {
    super.initState();
    _initUsbListener();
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

      await _port!.setDTR(false);
      await _port!.setRTS(false);
      await Future.delayed(Duration(milliseconds: 200));
      await _port!.setDTR(true);
      await _port!.setRTS(true);

      // CORRECT CONFIGURATION FOR usb_serial 0.5.2
      await _port!.setPortParameters(
        _baudRate,
        UsbPort.DATABITS_8,
        UsbPort.STOPBITS_1,
        UsbPort.PARITY_NONE,
      );

      _subscription = _port!.inputStream?.listen(_onDataReceived);

      setState(()
      {
        _isConnected = true;
        _status = "Connected @ $_baudRate baud";
      });
    } catch (e)
    {
      _updateStatus("Connection error: ${e.toString()}");
      _disconnect();
    }
  }

  void _onDataReceived(Uint8List data)
  {
    final text = String.fromCharCodes(data);
    setState(()
    {
      _log.add("[RX] ${DateTime.now().toIso8601String()}: $text");
      _scrollToBottom();
    });
  }

  Future<void> _sendData(String text) async
  {
    if (!_isConnected || _port == null) return;

    try
    {
      final data = Uint8List.fromList("$text\n".codeUnits);
      await _port!.write(data);

      setState(()
      {
        _log.add(
          "[TX] ${DateTime.now().toIso8601String()}: TEST : $text",
        );
        _scrollToBottom();
      });
    } catch (e)
    {
      _updateStatus("Send error: ${e.toString()}");
    }
  }

  Future<void> _testLoopback() async
  {
    if (!_isConnected) return;
    await _sendData("TEST : ${DateTime.now().millisecondsSinceEpoch}",);
  }

  void _disconnect()
  {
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
    setState(() {
      _status = message;
    });
  }

  void _scrollToBottom()
  {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _scrollController.animateTo(
        _scrollController.position.maxScrollExtent,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  void dispose()
  {
    _subscription?.cancel();
    _port?.close();
    _sendController.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context)
  {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Monitor'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh),
            onPressed: _getPorts,
            tooltip: 'Refresh devices',
          ),
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    _status,
                    style: Theme.of(context).textTheme.titleMedium?.copyWith(
                          color: _isConnected ? Colors.green : Colors.red,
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
            DropdownMenu<int>(
              initialSelection: _baudRate,
              onSelected: (value) => setState(() => _baudRate = value!),
              dropdownMenuEntries: _baudRates
                  .map(
                    (rate) =>
                        DropdownMenuEntry(value: rate, label: '$rate baud'),
                  )
                  .toList(),
              enabled: !_isConnected,
              width: 200,
              label: const Text('Baud Rate'),
            ),
            const SizedBox(height: 16),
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
            const SizedBox(height: 16),
            Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _sendController,
                    decoration: const InputDecoration(
                      border: OutlineInputBorder(),
                      labelText: 'Message to send',
                      hintText: 'Enter text to send over serial',
                    ),
                    onSubmitted: _sendData,
                  ),
                ),
                const SizedBox(width: 8),
                FilledButton.tonal(
                  onPressed: _isConnected ? _testLoopback : null,
                  child: const Text('LOOPBACK TEST'),
                ),
                const SizedBox(width: 8),
                FilledButton(
                  onPressed: _isConnected
                      ? () => _sendData(_sendController.text)
                      : null,
                  child: const Text('SEND'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
