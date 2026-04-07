import 'package:flutter/material.dart';
import 'package:flutter_ble_door_sdk/ble_door_sdk.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const DoorAccessApp());
}

class DoorAccessApp extends StatelessWidget {
  const DoorAccessApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Door Access',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF1B5E20)),
        useMaterial3: true,
      ),
      home: const DoorAccessHomePage(),
    );
  }
}

class DoorAccessHomePage extends StatefulWidget {
  const DoorAccessHomePage({super.key});

  @override
  State<DoorAccessHomePage> createState() => _DoorAccessHomePageState();
}

class _DoorAccessHomePageState extends State<DoorAccessHomePage> {
  late final BLEDoorSDK _sdk;

  final _doorIdController = TextEditingController(text: 'door-001');
  final _doorNameController = TextEditingController(text: 'Main entrance');
  final _bleNameController = TextEditingController(text: 'Exact-Advertised-Name');
  final _secretController = TextEditingController();
  final _formKey = GlobalKey<FormState>();

  AccessStatus? _accessStatus;
  BluetoothState _btState = BluetoothState.unknown;
  String _lastMessage = '';
  bool _busy = false;
  bool _obscureSecret = true;

  @override
  void initState() {
    super.initState();
    _sdk = BLEDoorSDK(
      config: const BLESDKConfig(
        enableLogging: true,
        scanTimeout: 20000,
        connectTimeout: 15000,
      ),
    );
    _sdk.setCallbacks(
      AccessCallbacks(
        onStatusChange: (status) {
          if (!mounted) return;
          setState(() => _accessStatus = status);
        },
        onBluetoothStateChange: (state) {
          if (!mounted) return;
          setState(() => _btState = state);
        },
        onError: (error) {
          if (!mounted) return;
          setState(() => _lastMessage = error.message);
        },
        onSuccess: (result) {
          if (!mounted) return;
          setState(() {
            _lastMessage =
                'Unlocked successfully (door ${result.doorId}) at ${DateTime.fromMillisecondsSinceEpoch(result.timestamp)}';
          });
        },
      ),
    );
  }

  @override
  void dispose() {
    _doorIdController.dispose();
    _doorNameController.dispose();
    _bleNameController.dispose();
    _secretController.dispose();
    _sdk.destroy();
    super.dispose();
  }

  Future<void> _unlock() async {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    setState(() {
      _lastMessage = '';
      _busy = true;
    });
    try {
      final result = await _sdk.accessDoor(
        DoorConfig(
          id: _doorIdController.text.trim(),
          name: _doorNameController.text.trim(),
          bleName: _bleNameController.text.trim(),
          bleSecret: _secretController.text,
        ),
      );

      if (!mounted) return;
      if (!result.success) {
        setState(() => _lastMessage = result.error ?? 'Access failed');
      }
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _cancel() async {
    setState(() => _busy = true);
    try {
      await _sdk.cancelCurrentOperation();
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String _statusLabel(AccessStatus? s) {
    if (s == null) return 'Idle';
    switch (s) {
      case AccessStatus.initializing:
        return 'Initializing';
      case AccessStatus.checkingPermissions:
        return 'Checking permissions';
      case AccessStatus.scanning:
        return 'Scanning for door';
      case AccessStatus.connecting:
        return 'Connecting';
      case AccessStatus.authenticating:
        return 'Authenticating';
      case AccessStatus.openingDoor:
        return 'Sending unlock';
      case AccessStatus.success:
        return 'Done';
      case AccessStatus.error:
        return 'Error';
      case AccessStatus.cancelled:
        return 'Cancelled';
    }
  }

  String _btLabel(BluetoothState s) {
    switch (s) {
      case BluetoothState.poweredOn:
        return 'On';
      case BluetoothState.poweredOff:
        return 'Off';
      case BluetoothState.unauthorized:
        return 'No permission';
      case BluetoothState.unsupported:
        return 'Not supported';
      case BluetoothState.resetting:
        return 'Resetting';
      case BluetoothState.unknown:
        return 'Unknown';
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Door access'),
        centerTitle: true,
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Status', style: theme.textTheme.titleSmall),
                        const SizedBox(height: 8),
                        Row(
                          children: [
                            Icon(
                              _btState == BluetoothState.poweredOn
                                  ? Icons.bluetooth_connected
                                  : Icons.bluetooth_disabled,
                              color: theme.colorScheme.primary,
                            ),
                            const SizedBox(width: 8),
                            Text('Bluetooth: ${_btLabel(_btState)}'),
                          ],
                        ),
                        const SizedBox(height: 4),
                        Text('Session: ${_statusLabel(_accessStatus)}'),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),
                Text('Door', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _doorIdController,
                  decoration: const InputDecoration(
                    labelText: 'Door ID',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter a door ID' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _doorNameController,
                  decoration: const InputDecoration(
                    labelText: 'Display name',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                ),
                const SizedBox(height: 20),
                Text('BLE', style: theme.textTheme.titleMedium),
                const SizedBox(height: 8),
                TextFormField(
                  controller: _bleNameController,
                  decoration: const InputDecoration(
                    labelText: 'Advertised device name',
                    hintText: 'Must match peripheral advertisement',
                    border: OutlineInputBorder(),
                  ),
                  textInputAction: TextInputAction.next,
                  validator: (v) =>
                      (v == null || v.trim().isEmpty) ? 'Enter BLE name' : null,
                ),
                const SizedBox(height: 12),
                TextFormField(
                  controller: _secretController,
                  obscureText: _obscureSecret,
                  decoration: InputDecoration(
                    labelText: 'Pairing secret',
                    border: const OutlineInputBorder(),
                    suffixIcon: IconButton(
                      icon: Icon(
                        _obscureSecret ? Icons.visibility : Icons.visibility_off,
                      ),
                      onPressed: () {
                        setState(() => _obscureSecret = !_obscureSecret);
                      },
                    ),
                  ),
                  textInputAction: TextInputAction.done,
                  validator: (v) =>
                      (v == null || v.isEmpty) ? 'Enter secret' : null,
                ),
                const SizedBox(height: 24),
                FilledButton.icon(
                  onPressed: _busy ? null : _unlock,
                  icon: _busy
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.lock_open),
                  label: Text(_busy ? 'Working…' : 'Unlock door'),
                ),
                const SizedBox(height: 12),
                OutlinedButton.icon(
                  onPressed: _busy ? _cancel : null,
                  icon: const Icon(Icons.close),
                  label: const Text('Cancel'),
                ),
                if (_lastMessage.isNotEmpty) ...[
                  const SizedBox(height: 20),
                  Text(
                    _lastMessage,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
