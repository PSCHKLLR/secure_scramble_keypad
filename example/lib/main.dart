import 'package:material_ui/material_ui.dart';

import 'dart:async';

import 'package:flutter/services.dart';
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
  String _platformVersion = 'Unknown';
  // final _secureScrambleKeypadPlugin = SecureScrambleKeypad();
  final SecureScrambleKeypadPlatform _platform =
      SecureScrambleKeypadPlatform.instance;
  bool isScreenCaptured = false;
  StreamSubscription<bool>? _subscription;
  @override
  void initState() {
    super.initState();
    initPlatformState();
  }

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  Future<void> _startListening() async {
    if (_subscription != null) return;
    _subscription = _platform.onScreenCaptureChanged.listen((data) {
      isScreenCaptured = data;
    });
  }

  Future<void> _queryCapture() async {
    final result = await _platform.isScreenCaptured();
    setState(() {
      isScreenCaptured = result;
    });
  }

  Future<void> _stopListening() async {
    await _subscription?.cancel();
    _subscription = null;
  }

  // Platform messages are asynchronous, so we initialize in an async method.
  Future<void> initPlatformState() async {
    String platformVersion;
    // Platform messages may fail, so we use a try/catch PlatformException.
    // We also handle the message potentially returning null.
    try {
      platformVersion =
          // await _secureScrambleKeypadPlugin.getPlatformVersion() ??
          'Unknown platform version';
    } on PlatformException {
      platformVersion = 'Failed to get platform version.';
    }

    // If the widget was removed from the tree while the asynchronous platform
    // message was in flight, we want to discard the reply rather than calling
    // setState to update our non-existent appearance.
    if (!mounted) return;

    setState(() {
      _platformVersion = platformVersion;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(title: const Text('Plugin example app')),
        body: Center(child: Column(
          children: [
            FilledButton(onPressed: _startListening, child: Text('Start'))
          ],
        )),
      ),
    );
  }
}
