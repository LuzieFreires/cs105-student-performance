import 'package:flutter/material.dart';

import '../api_client.dart';

/// Lets the user change the prediction server address (useful if the Render URL changes).
class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key, required this.api});
  final ApiClient api;

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  final _controller = TextEditingController();
  bool _testing = false;
  String? _status;
  bool _ok = false;

  @override
  void initState() {
    super.initState();
    widget.api.baseUrl().then((url) => _controller.text = url);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  String? _validate(String url) {
    final uri = Uri.tryParse(url.trim());
    if (uri == null || !(uri.isScheme('https') || uri.isScheme('http')) || uri.host.isEmpty) {
      return 'Enter a full address starting with https://';
    }
    return null;
  }

  Future<void> _saveAndTest() async {
    final problem = _validate(_controller.text);
    if (problem != null) {
      setState(() {
        _status = problem;
        _ok = false;
      });
      return;
    }
    await widget.api.setBaseUrl(_controller.text);
    setState(() {
      _testing = true;
      _status = 'Connecting… (a sleeping free server can take up to a minute)';
    });
    try {
      final h = await widget.api.health();
      setState(() {
        _ok = true;
        _status = 'Connected. Model: ${h['model']}';
      });
    } on ApiException catch (e) {
      setState(() {
        _ok = false;
        _status = e.message;
      });
    } finally {
      if (mounted) setState(() => _testing = false);
    }
  }

  Future<void> _reset() async {
    await widget.api.resetBaseUrl();
    _controller.text = kDefaultApiUrl;
    setState(() => _status = 'Reset to the default server.');
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Server settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        const Text('Prediction server address'),
        const SizedBox(height: 8),
        TextField(
          controller: _controller,
          keyboardType: TextInputType.url,
          decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'https://…onrender.com'),
        ),
        const SizedBox(height: 12),
        FilledButton.icon(
          onPressed: _testing ? null : _saveAndTest,
          icon: const Icon(Icons.wifi_tethering),
          label: const Text('Save and test connection'),
        ),
        TextButton(onPressed: _testing ? null : _reset, child: const Text('Reset to default')),
        if (_status != null)
          Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(_status!, style: TextStyle(color: _ok ? Colors.green : scheme.onSurfaceVariant)),
          ),
      ]),
    );
  }
}
