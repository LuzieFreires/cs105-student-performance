import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;

import '../api_client.dart';
import '../widgets.dart';

const _metricNames = {
  'accuracy': 'Accuracy',
  'precision_macro': 'Precision (macro)',
  'recall_macro': 'Recall (macro)',
  'f1_macro': 'F1-score (macro)',
  'precision_fail': 'Precision – Fail class',
  'recall_fail': 'Recall – Fail class (failing students caught)',
  'f1_fail': 'F1-score – Fail class',
  'roc_auc': 'ROC-AUC',
};

/// "About the Model" page. Loads live details from the API and falls back to the copy bundled in the app.
class AboutScreen extends StatefulWidget {
  const AboutScreen({super.key, required this.api});
  final ApiClient api;

  @override
  State<AboutScreen> createState() => _AboutScreenState();
}

class _AboutScreenState extends State<AboutScreen> {
  late Future<(Map<String, dynamic>, bool)> _info = _load();

  Future<(Map<String, dynamic>, bool)> _load() async {
    try {
      return (await widget.api.modelInfo(), true);
    } catch (_) {
      final saved = jsonDecode(await rootBundle.loadString('assets/model_metadata.json')) as Map<String, dynamic>;
      return (saved, false);
    }
  }

  String _fmt(Object? v) {
    if (v is double) return v.toStringAsFixed(v.abs() < 10 ? 3 : 1);
    return '$v';
  }

  @override
  Widget build(BuildContext context) {
    return RefreshIndicator(
      onRefresh: () async {
        setState(() => _info = _load());
        await _info;
      },
      child: FutureBuilder<(Map<String, dynamic>, bool)>(
        future: _info,
        builder: (context, snap) {
          if (!snap.hasData) return const Center(child: CircularProgressIndicator());
          final (info, live) = snap.data!;
          return _content(context, info, live);
        },
      ),
    );
  }

  Widget _content(BuildContext context, Map<String, dynamic> info, bool live) {
    final theme = Theme.of(context);
    final algorithm = (info['algorithm'] ?? info['model_name']) as String;
    final params = Map<String, dynamic>.from(info['best_params'] as Map);
    final test = Map<String, dynamic>.from(info['test_metrics'] as Map);
    final modelB = Map<String, dynamic>.from(info['model_B_test_metrics'] as Map);
    final cv = Map<String, dynamic>.from(info['cv_results_model_A'] as Map);
    final features = (info['top_features_permutation'] as List).cast<Map>();
    final threshold = (info['decision_threshold'] as num).toDouble();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
      children: [
        if (!live)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('Showing the copy saved in the app (server not reachable). Pull down to retry.',
                style: theme.textTheme.bodySmall),
          ),
        const DisclaimerBanner(),
        const SectionTitle('What the app does'),
        const Text('Estimates whether a secondary-school student is likely to FAIL the Portuguese-language course '
            '(final grade below 10 out of 20), using only information available at the start of the year. '
            'It is meant to help advisers decide whom to check in with early.'),
        const SectionTitle('Algorithm'),
        Text('$algorithm (gradient-boosted decision trees), tuned with RandomizedSearchCV '
            '(30 settings, 5-fold stratified cross-validation, optimizing macro-F1).'),
        const SizedBox(height: 6),
        Text('It was chosen because it had the highest cross-validated macro-F1 after tuning. '
            'The comparison included Logistic Regression (baseline), Random Forest, XGBoost and SVM.'),
        const SizedBox(height: 6),
        Text('Decision threshold: ${(threshold * 100).round()}% probability of failing.'),
        const SizedBox(height: 6),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final e in params.entries) Chip(label: Text('${e.key}: ${_fmt(e.value)}'), visualDensity: VisualDensity.compact),
        ]),
        SectionTitle('Test performance (held-out set, ${info['test_size']} students)'),
        Card(
          child: Column(children: [
            for (final e in _metricNames.entries)
              if (test.containsKey(e.key))
                ListTile(dense: true, title: Text(e.value), trailing: Text(_fmt((test[e.key] as num).toDouble()),
                    style: theme.textTheme.titleSmall)),
          ]),
        ),
        const SizedBox(height: 6),
        Text('For comparison, a model that also uses the 1st and 2nd period grades (G1, G2) reached '
            'macro-F1 ${_fmt((modelB['f1_macro'] as num).toDouble())} and ROC-AUC ${_fmt((modelB['roc_auc'] as num).toDouble())}. '
            'It is not used here because those grades only exist later in the year.',
            style: theme.textTheme.bodySmall),
        const SectionTitle('Cross-validation comparison (training set, 5 folds)'),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: DataTable(
            columnSpacing: 18,
            columns: const [
              DataColumn(label: Text('Model')),
              DataColumn(label: Text('Macro-F1'), numeric: true),
              DataColumn(label: Text('Fail recall'), numeric: true),
              DataColumn(label: Text('ROC-AUC'), numeric: true),
            ],
            rows: [
              for (final e in cv.entries)
                DataRow(cells: [
                  DataCell(Text(e.key)),
                  DataCell(Text(_fmt(((e.value as Map)['f1_macro'] as num).toDouble()))),
                  DataCell(Text(_fmt(((e.value as Map)['recall_fail'] as num).toDouble()))),
                  DataCell(Text(_fmt(((e.value as Map)['roc_auc'] as num).toDouble()))),
                ]),
            ],
          ),
        ),
        const SectionTitle('Most important inputs'),
        Text('Permutation importance: how much test ROC-AUC drops when an input is shuffled.', style: theme.textTheme.bodySmall),
        for (final f in features.take(6))
          ListTile(dense: true, leading: const Icon(Icons.bar_chart), title: Text('${f['feature']}'),
              trailing: Text(_fmt((f['importance'] as num).toDouble()))),
        const SectionTitle('Dataset'),
        const Text('Cortez, P. (2008). Student Performance [Dataset]. UCI Machine Learning Repository. '
            'https://doi.org/10.24432/C5TG7T. Portuguese-language course file: 649 students, 30 input attributes. '
            'Licensed under CC BY 4.0.'),
        const SectionTitle('Limitations and fairness'),
        const Text('• The data comes from two schools in Portugal in 2005–2006, so it may not apply to other schools or countries.\n'
            '• Some inputs describe background (school, address, sex, family). Predictions can reflect those groups '
            'rather than the student\'s own effort, so they must never be used to label or punish a student.\n'
            '• Students right at the pass mark (grades 8–11) are the hardest to predict.'),
        const SectionTitle('Privacy'),
        const Text('The app and server do not store any student data. Inputs are sent only to compute the prediction. '
            'Before entering a real person\'s information, get their consent, in line with the Data Privacy Act of 2012 (RA 10173).'),
        const SizedBox(height: 16),
        Text('CS 105 Machine Learning · Final Project', textAlign: TextAlign.center, style: theme.textTheme.bodySmall),
      ],
    );
  }
}
