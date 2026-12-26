import 'dart:async';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:secure_scramble_keypad/secure_scramble_keypad.dart';

enum _Monitoring { stopped, waiting, live, stopping, ended, failed }

class CaptureDiagnosticsScreen extends StatefulWidget {
  const CaptureDiagnosticsScreen({super.key});

  @override
  State<CaptureDiagnosticsScreen> createState() =>
      _CaptureDiagnosticsScreenState();
}

class _CaptureDiagnosticsScreenState extends State<CaptureDiagnosticsScreen> {
  final _platform = SecureScrambleKeypadPlatform.instance;
  final List<String> _logs = [];
  StreamSubscription<bool>? _subscription;
  _Monitoring _monitoring = _Monitoring.stopped;
  ({bool captured, String source, String time})? _reading;
  bool _queryFailed = false;

  // A newer query, event or subscription transition supersedes pending queries.
  int _revision = 0;

  @override
  void dispose() {
    _subscription?.cancel();
    super.dispose();
  }

  void _record(String message, {_Monitoring? monitoring, bool? captured}) {
    if (!mounted) return;
    final time = DateTime.now().toIso8601String();
    setState(() {
      _revision++;
      if (monitoring != null) _monitoring = monitoring;
      if (captured != null) {
        _reading = (
          captured: captured,
          source: monitoring == null ? 'Query' : 'Stream',
          time: time
        );
        _queryFailed = false;
      }
      _logs.insert(0, '$time  $message');
    });
  }

  void _startListening() {
    if (_subscription != null) return;
    _record('Started listening', monitoring: _Monitoring.waiting);
    try {
      _subscription = _platform.onScreenCaptureChanged.listen(
        (captured) => _record('Stream: $captured',
            monitoring: _Monitoring.live, captured: captured),
        onError: (Object error) {
          _subscription = null;
          _record('Stream error: $error', monitoring: _Monitoring.failed);
        },
        onDone: () {
          _subscription = null;
          _record('Stream ended', monitoring: _Monitoring.ended);
        },
        cancelOnError: true,
      );
    } catch (error) {
      _record('Stream error: $error', monitoring: _Monitoring.failed);
    }
  }

  Future<void> _queryCapture() async {
    final revision = ++_revision;
    try {
      final captured = await _platform.isScreenCaptured();
      if (!mounted || revision != _revision) return;
      _record('Query: $captured', captured: captured);
    } catch (error) {
      if (!mounted || revision != _revision) return;
      _queryFailed = true;
      final reason =
          error is PlatformException ? error.message ?? error.code : error;
      _record('Query failed: $reason');
    }
  }

  Future<void> _stopListening() async {
    final subscription = _subscription;
    if (subscription == null || _monitoring == _Monitoring.stopping) return;
    _record('Stopping listener', monitoring: _Monitoring.stopping);
    try {
      await subscription.cancel();
      _record('Stopped listening', monitoring: _Monitoring.stopped);
    } catch (error) {
      _record('Stop failed: $error', monitoring: _Monitoring.failed);
    } finally {
      _subscription = null;
    }
  }

  @override
  Widget build(BuildContext context) {
    final reading = _reading;
    final live = _monitoring == _Monitoring.live &&
        reading?.source == 'Stream' &&
        !_queryFailed;
    return Scaffold(
      appBar: AppBar(title: const Text('Capture diagnostics')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    alignment: WrapAlignment.center,
                    children: [
                      ElevatedButton(
                        onPressed:
                            _subscription == null ? _startListening : null,
                        child: const Text('Start listening'),
                      ),
                      ElevatedButton(
                        onPressed: _queryCapture,
                        child: const Text('Query capture'),
                      ),
                      ElevatedButton(
                        onPressed: _subscription != null &&
                                _monitoring != _Monitoring.stopping
                            ? _stopListening
                            : null,
                        child: const Text('Stop listening'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text('Monitoring: ${_monitoring.name}'),
                  if (_queryFailed) const Text('Query failed'),
                  if (reading == null)
                    const Text('Capture: unknown')
                  else ...[
                    Text(
                        "${live ? 'Live' : 'Last observed'}: ${reading.captured}"),
                    Text('${reading.source} at ${reading.time}'),
                  ],
                  const Divider(),
                ],
              ),
            ),
            if (_logs.isEmpty)
              const SliverFillRemaining(
                hasScrollBody: false,
                child: Center(child: Text('No log entries yet')),
              )
            else
              SliverList.builder(
                itemCount: _logs.length,
                itemBuilder: (context, index) => ListTile(
                  dense: true,
                  title: Text(_logs[index]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
