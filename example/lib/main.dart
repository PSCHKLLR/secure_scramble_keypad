import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  final _platform = SecureScrambleKeypadPlatform.instance;
  final List<String> _logs = [];
  StreamSubscription<bool>? _subscription;
  bool isScreenCaptured = false;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _addLog(String message, {bool? captured}) {
    if (!mounted) return;
    setState(() {
      isScreenCaptured = captured ?? isScreenCaptured;
      _logs.insert(0, '${DateTime.now().toIso8601String()}  $message');
    });
  }

  void _startListening() {
    if (_subscription != null) return;

    _addLog('Started listening');
    _subscription = _platform.onScreenCaptureChanged.listen(
      (captured) => _addLog('Stream: $captured', captured: captured),
      onError: (Object error) => _addLog('Stream error: $error'),
    );
  }

  Future<void> _queryCapture() async {
    try {
      final captured = await _platform.isScreenCaptured();
      _addLog('Query: $captured', captured: captured);
    } on PlatformException catch (error) {
      _addLog('Query failed: ${error.message ?? error.code}');
    }
  }

  Future<void> _stopListening() async {
    final subscription = _subscription;
    if (subscription == null) return;

    await subscription.cancel();
    if (!identical(_subscription, subscription)) return;
    _subscription = null;
    _addLog('Stopped listening');
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Plugin example app')),
        body: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 8,
                runSpacing: 8,
                alignment: WrapAlignment.center,
                children: [
                  ElevatedButton(
                    onPressed: _startListening,
                    child: const Text('Start listening'),
                  ),
                  ElevatedButton(
                    onPressed: _queryCapture,
                    child: const Text('Query capture'),
                  ),
                  ElevatedButton(
                    onPressed: _stopListening,
                    child: const Text('Stop listening'),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text('Currently captured: $isScreenCaptured'),
              const Divider(),
              Expanded(
                child: _logs.isEmpty
                    ? const Center(child: Text('No log entries yet'))
                    : ListView.builder(
                        itemCount: _logs.length,
                        itemBuilder: (context, index) => ListTile(
                          dense: true,
                          title: Text(_logs[index]),
                        ),
                      ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
