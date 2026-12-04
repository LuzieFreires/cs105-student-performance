import 'package:flutter/material.dart';

import 'api_client.dart';

const String kDisclaimer = 'For educational purposes only. This model was trained on public data from two '
    'Portuguese secondary schools (2005–2006). It must not be used for real academic decisions about a student.';

class DisclaimerBanner extends StatelessWidget {
  const DisclaimerBanner({super.key});

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: scheme.tertiaryContainer, borderRadius: BorderRadius.circular(12)),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Icon(Icons.school, color: scheme.onTertiaryContainer),
        const SizedBox(width: 10),
        Expanded(child: Text(kDisclaimer, style: TextStyle(color: scheme.onTertiaryContainer))),
      ]),
    );
  }
}

class ErrorCard extends StatelessWidget {
  const ErrorCard({super.key, required this.error});
  final ApiException error;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    return Card(
      color: scheme.errorContainer,
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Icon(Icons.error_outline, color: scheme.onErrorContainer),
            const SizedBox(width: 8),
            Expanded(child: Text(error.message, style: TextStyle(color: scheme.onErrorContainer, fontWeight: FontWeight.w600))),
          ]),
          for (final d in error.details)
            Padding(
              padding: const EdgeInsets.only(left: 32, top: 4),
              child: Text('• $d', style: TextStyle(color: scheme.onErrorContainer)),
            ),
        ]),
      ),
    );
  }
}

class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});
  final String text;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(top: 20, bottom: 8),
        child: Text(text, style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold)),
      );
}
