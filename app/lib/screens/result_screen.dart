import 'package:flutter/material.dart';

import '../api_client.dart';
import '../form_spec.dart';
import '../widgets.dart';

class ResultScreen extends StatelessWidget {
  const ResultScreen({super.key, required this.result, required this.inputs});
  final PredictionResult result;
  final Map<String, Object?> inputs;

  /// Turns a factor into the value the user entered, in readable words.
  String _entered(Factor f) {
    String v(String id) => labelFor(id, inputs[id]);
    switch (f.feature) {
      case 'parents_edu':
        return 'Mother: ${v('Medu')} · Father: ${v('Fedu')}';
      case 'alcohol':
        return 'Workday ${inputs['Dalc']}/5 · Weekend ${inputs['Walc']}/5';
      case 'support':
        return 'School: ${v('schoolsup')} · Family: ${v('famsup')} · Paid classes: ${v('paid')}';
      default:
        return inputs.containsKey(f.feature) ? v(f.feature) : f.value;
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final dark = theme.brightness == Brightness.dark;
    final fail = result.willFail;
    final bg = fail ? theme.colorScheme.errorContainer : (dark ? Colors.green.shade900 : Colors.green.shade50);
    final fg = fail ? theme.colorScheme.onErrorContainer : (dark ? Colors.green.shade50 : Colors.green.shade900);
    final pct = (result.probabilityFail * 100).round();
    final top = result.factors.take(3).toList();
    final more = result.factors.skip(3).toList();

    return Scaffold(
      appBar: AppBar(title: const Text('Prediction result')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
        children: [
          Card(
            color: bg,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(children: [
                Icon(fail ? Icons.warning_rounded : Icons.check_circle_rounded, size: 56, color: fg),
                const SizedBox(height: 8),
                Text(fail ? 'LIKELY TO FAIL' : 'LIKELY TO PASS',
                    style: theme.textTheme.headlineSmall?.copyWith(color: fg, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Text(result.message, textAlign: TextAlign.center, style: theme.textTheme.bodyLarge?.copyWith(color: fg)),
                const SizedBox(height: 16),
                Row(children: [
                  Text('Probability of failing', style: TextStyle(color: fg)),
                  const Spacer(),
                  Text('$pct%', style: theme.textTheme.titleLarge?.copyWith(color: fg, fontWeight: FontWeight.bold)),
                ]),
                const SizedBox(height: 6),
                ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: LinearProgressIndicator(
                    value: result.probabilityFail,
                    minHeight: 12,
                    color: fail ? theme.colorScheme.error : Colors.green,
                    backgroundColor: fg.withValues(alpha: 0.15),
                  ),
                ),
                const SizedBox(height: 10),
                Text('Risk level: ${result.riskLevel.toUpperCase()}  ·  the app says "likely to fail" at '
                    '${(result.threshold * 100).round()}% or more',
                    textAlign: TextAlign.center, style: theme.textTheme.bodySmall?.copyWith(color: fg)),
              ]),
            ),
          ),
          const SectionTitle('Why this prediction?'),
          Text('The inputs that pushed this prediction the most. Red raises the risk of failing; green lowers it.',
              style: theme.textTheme.bodySmall),
          const SizedBox(height: 8),
          for (final f in top) _FactorTile(factor: f, entered: _entered(f)),
          if (more.isNotEmpty)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              title: const Text('More factors'),
              children: [for (final f in more) _FactorTile(factor: f, entered: _entered(f))],
            ),
          if (result.method.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text('Explanation method: ${result.method}.', style: theme.textTheme.bodySmall),
            ),
          const SectionTitle('What this means'),
          Text(
            fail
                ? 'Students with a similar profile often failed in the training data. An adviser could schedule an '
                    'early check-in, offer tutoring, or talk with the family. This is a risk estimate, not a verdict: '
                    'in testing, about 6 in 10 of the students the model flagged actually passed.'
                : 'Students with a similar profile usually passed in the training data. No urgent action is suggested, '
                    'but keep monitoring: the model missed about 4 in 10 failing students during testing.',
            style: theme.textTheme.bodyMedium,
          ),
          const SizedBox(height: 16),
          const DisclaimerBanner(),
        ],
      ),
    );
  }
}

class _FactorTile extends StatelessWidget {
  const _FactorTile({required this.factor, required this.entered});
  final Factor factor;
  final String entered;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = factor.raises ? theme.colorScheme.error : Colors.green.shade600;
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 4),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Row(children: [
          CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.15),
            child: Icon(factor.raises ? Icons.arrow_upward : Icons.arrow_downward, color: color),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(factor.label, style: theme.textTheme.titleSmall),
              Text('Entered: $entered', style: theme.textTheme.bodySmall),
              const SizedBox(height: 2),
              Text(factor.raises ? 'Raises the risk' : 'Lowers the risk',
                  style: theme.textTheme.bodySmall?.copyWith(color: color, fontWeight: FontWeight.w600)),
              const SizedBox(height: 6),
              LinearProgressIndicator(value: factor.share.clamp(0.0, 1.0), color: color,
                  backgroundColor: color.withValues(alpha: 0.12)),
            ]),
          ),
          const SizedBox(width: 12),
          Text('${(factor.share * 100).round()}%', style: theme.textTheme.labelLarge),
        ]),
      ),
    );
  }
}
