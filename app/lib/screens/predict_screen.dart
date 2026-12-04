import 'dart:async';

import 'package:flutter/material.dart';

import '../api_client.dart';
import '../form_spec.dart';
import '../widgets.dart';
import 'result_screen.dart';

class PredictScreen extends StatefulWidget {
  const PredictScreen({super.key, required this.api});
  final ApiClient api;

  @override
  State<PredictScreen> createState() => _PredictScreenState();
}

class _PredictScreenState extends State<PredictScreen> {
  final _formKey = GlobalKey<FormState>();
  Map<String, Object?> _values = {};
  int _formVersion = 0; // bumping this rebuilds every field with the new values (used by the examples)
  bool _loading = false;
  bool _slow = false;
  Timer? _slowTimer;
  ApiException? _error;

  @override
  void dispose() {
    _slowTimer?.cancel();
    super.dispose();
  }

  void _fill(Map<String, Object>? example) {
    setState(() {
      _values = example == null ? {} : Map.of(example);
      _formVersion++;
      _error = null;
    });
  }

  Future<void> _submit() async {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) {
      setState(() => _error = ApiException('Please complete or fix the highlighted fields.'));
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('Some fields are missing or out of range.')));
      return;
    }
    setState(() {
      _loading = true;
      _slow = false;
      _error = null;
    });
    _slowTimer = Timer(const Duration(seconds: 6), () {
      if (mounted) setState(() => _slow = true);
    });
    try {
      final inputs = Map<String, Object?>.of(_values);
      final result = await widget.api.predict(inputs);
      if (!mounted) return;
      await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ResultScreen(result: result, inputs: inputs)));
    } on ApiException catch (e) {
      if (mounted) setState(() => _error = e);
    } finally {
      _slowTimer?.cancel();
      if (mounted) setState(() => _loading = false);
    }
  }

  Widget _field(FieldSpec spec) {
    final key = ValueKey('${spec.id}-$_formVersion');
    final decoration = InputDecoration(labelText: spec.label, helperText: spec.help, border: const OutlineInputBorder());
    if (spec is ChoiceSpec) {
      return DropdownButtonFormField<Object>(
        key: key,
        initialValue: _values[spec.id],
        isExpanded: true,
        decoration: decoration,
        items: [
          for (final c in spec.options)
            DropdownMenuItem<Object>(value: c.value, child: Text(c.label, overflow: TextOverflow.ellipsis)),
        ],
        onChanged: (v) => _values[spec.id] = v,
        validator: (v) => v == null ? 'Please choose an option' : null,
      );
    }
    final n = spec as NumberSpec;
    return TextFormField(
      key: key,
      initialValue: _values[n.id]?.toString(),
      decoration: decoration,
      keyboardType: TextInputType.number,
      autovalidateMode: AutovalidateMode.onUserInteraction,
      onChanged: (v) => _values[n.id] = int.tryParse(v.trim()),
      validator: (v) {
        final text = (v ?? '').trim();
        if (text.isEmpty) return 'This field is required';
        final value = int.tryParse(text);
        if (value == null) return 'Enter a whole number (no decimals or letters)';
        if (value < n.min || value > n.max) return 'Must be between ${n.min} and ${n.max}';
        return null;
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Form(
      key: _formKey,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          const DisclaimerBanner(),
          const SizedBox(height: 12),
          Text('Enter the student\'s information', style: Theme.of(context).textTheme.titleMedium),
          const SizedBox(height: 4),
          Text('All fields are required. Grades (G1/G2) are not needed: the model is meant for the start of the school year.',
              style: Theme.of(context).textTheme.bodySmall),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 4, children: [
            ActionChip(avatar: const Icon(Icons.sentiment_satisfied_alt, size: 18), label: const Text('Example: low risk'),
                onPressed: _loading ? null : () => _fill(lowRiskExample)),
            ActionChip(avatar: const Icon(Icons.warning_amber, size: 18), label: const Text('Example: high risk'),
                onPressed: _loading ? null : () => _fill(highRiskExample)),
            ActionChip(avatar: const Icon(Icons.clear_all, size: 18), label: const Text('Clear form'),
                onPressed: _loading ? null : () => _fill(null)),
          ]),
          const SizedBox(height: 8),
          for (final section in formSections)
            Card(
              margin: const EdgeInsets.symmetric(vertical: 8),
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                  Row(children: [
                    Icon(section.icon, color: scheme.primary),
                    const SizedBox(width: 8),
                    Text(section.title, style: Theme.of(context).textTheme.titleMedium),
                  ]),
                  for (final f in section.fields) ...[const SizedBox(height: 14), _field(f)],
                ]),
              ),
            ),
          if (_error != null) ...[const SizedBox(height: 8), ErrorCard(error: _error!)],
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _loading ? null : _submit,
            style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(52)),
            icon: _loading
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2.5))
                : const Icon(Icons.analytics_outlined),
            label: Text(_loading ? 'Predicting…' : 'Predict'),
          ),
          if (_loading && _slow)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text('Waking up the free prediction server. The first request can take up to a minute.',
                  textAlign: TextAlign.center, style: Theme.of(context).textTheme.bodySmall),
            ),
        ],
      ),
    );
  }
}
