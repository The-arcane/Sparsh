import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:path_provider/path_provider.dart';

import '../../core/providers.dart';
import '../../metrics/metrics.dart';

class InsightsScreen extends ConsumerStatefulWidget {
  const InsightsScreen({super.key, required this.onOpenTest});

  final VoidCallback onOpenTest;

  @override
  ConsumerState<InsightsScreen> createState() => _InsightsScreenState();
}

class _InsightsScreenState extends ConsumerState<InsightsScreen> {
  String _filterParticipant = 'ALL';

  @override
  Widget build(BuildContext context) {
    final trialsAsync = ref.watch(allTrialsProvider);
    final capsAsync = ref.watch(capabilitiesProvider);
    final profile = ref.watch(userProfileProvider);
    final textTheme = Theme.of(context).textTheme;
    final scheme = Theme.of(context).colorScheme;

    return trialsAsync.when(
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, _) => Center(child: Text('Error loading trials: $e')),
      data: (allTrials) {
        final filtered = _filterParticipant == 'ALL'
            ? allTrials
            : allTrials.where((t) => t.participantId == _filterParticipant).toList();

        final baseline = filtered.where((t) => t.blockType == 'baseline').toList();
        final personalised = filtered.where((t) => t.blockType == 'personalised').toList();
        final mAll = RecognitionMetrics.evaluateSession(filtered);
        final mBase = RecognitionMetrics.evaluateSession(baseline);
        final mPers = RecognitionMetrics.evaluateSession(personalised);

        return ListView(
          padding: const EdgeInsets.all(16),
          children: [
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                for (final pid in ['ALL', ...kParticipantIds])
                  ChoiceChip(
                    label: Text(pid),
                    selected: _filterParticipant == pid,
                    onSelected: (_) => setState(() => _filterParticipant = pid),
                  ),
              ],
            ),
            const SizedBox(height: 14),
            if (filtered.isEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('No Genuine Recognition Data Yet', style: textTheme.titleLarge),
                      const SizedBox(height: 8),
                      Text(
                        'Sparsh never fabricates charts or metrics. Complete a Blind Recognition '
                        'Assessment to see accuracy, Wilson 95% confidence intervals, response '
                        'times, confusion analysis, and Information Transfer (bits).',
                        style: textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 16),
                      FilledButton.icon(
                        onPressed: widget.onOpenTest,
                        icon: const Icon(Icons.quiz_rounded),
                        label: const Text('Start Recognition Assessment'),
                      ),
                    ],
                  ),
                ),
              )
            else ...[
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Overall Measured Performance (N = ${mAll.totalTrials} trials)',
                          style: textTheme.titleMedium),
                      const SizedBox(height: 10),
                      _Row('Exact Match', _fmtCi(mAll.exactAccuracyCi)),
                      _Row('Direction Accuracy', _fmtCi(mAll.directionAccuracyCi)),
                      _Row('Urgency Accuracy', _fmtCi(mAll.urgencyAccuracyCi)),
                      _Row('Distance Accuracy', _fmtCi(mAll.distanceAccuracyCi)),
                      _Row('Mean Response Time', '${mAll.meanResponseTimeMs.round()} ms'),
                      _Row('Total Information Transfer',
                          '${mAll.totalInformationTransferBits.toStringAsFixed(2)} bits'),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              if (baseline.isNotEmpty || personalised.isNotEmpty)
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text('Baseline (Block A) vs Personalised (Block B)',
                            style: textTheme.titleMedium),
                        const SizedBox(height: 8),
                        _Row(
                          'Block A Baseline (n=${mBase.totalTrials})',
                          mBase.totalTrials == 0 ? '—' : _fmtCi(mBase.exactAccuracyCi),
                        ),
                        _Row(
                          'Block B Personalised (n=${mPers.totalTrials})',
                          mPers.totalTrials == 0 ? '—' : _fmtCi(mPers.exactAccuracyCi),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Methodological note: Preliminary usability study with sighted '
                          'participants; fixed Baseline→Personalised order may include practice effects.',
                          style: textTheme.bodyMedium,
                        ),
                      ],
                    ),
                  ),
                ),
              const SizedBox(height: 12),
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Direction Confusion Matrix (Accessible Table)',
                          style: textTheme.titleMedium),
                      const SizedBox(height: 8),
                      _AccessibleMatrix(matrix: mAll.directionMatrix),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () async {
                        final csv = RecognitionMetrics.exportCsv(filtered);
                        await Clipboard.setData(ClipboardData(text: csv));
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Copied ${filtered.length} trial rows as CSV.')),
                          );
                        }
                      },
                      icon: const Icon(Icons.copy_rounded),
                      label: const Text('Copy CSV'),
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () async {
                        final csv = RecognitionMetrics.exportCsv(filtered);
                        final dir = await getExternalStorageDirectory() ??
                            await getApplicationDocumentsDirectory();
                        final ts = DateTime.now().millisecondsSinceEpoch;
                        final file = File('${dir.path}/sparsh_study_${_filterParticipant}_$ts.csv');
                        await file.writeAsString(csv);
                        if (context.mounted) {
                          ScaffoldMessenger.of(context).showSnackBar(
                            SnackBar(content: Text('Saved CSV: ${file.path}')),
                          );
                        }
                      },
                      icon: const Icon(Icons.save_alt_rounded),
                      label: const Text('Save CSV File'),
                    ),
                  ),
                ],
              ),
            ],
            const SizedBox(height: 16),
            if (profile.changeLog.isNotEmpty)
              Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Personalisation Change Log', style: textTheme.titleMedium),
                      const SizedBox(height: 8),
                      for (final c in profile.changeLog.reversed.take(5))
                        Padding(
                          padding: const EdgeInsets.only(bottom: 6),
                          child: Text('• ${c.adjustment} — ${c.reason}', style: textTheme.bodyMedium),
                        ),
                    ],
                  ),
                ),
              ),
            const SizedBox(height: 12),
            capsAsync.when(
              loading: () => const SizedBox.shrink(),
              error: (_, _) => const SizedBox.shrink(),
              data: (caps) => Card(
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Tested Device Hardware', style: textTheme.titleMedium),
                      const SizedBox(height: 6),
                      _Row('Device', '${caps.manufacturer} ${caps.model}'),
                      _Row('Android', 'Android ${caps.androidRelease} (API ${caps.sdkInt})'),
                      _Row('Tier', caps.detectedTier.name.toUpperCase(), color: scheme.primary),
                    ],
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  String _fmtCi(WilsonInterval ci) =>
      '${(ci.point * 100).toStringAsFixed(1)}% (${(ci.lower * 100).toStringAsFixed(0)}–${(ci.upper * 100).toStringAsFixed(0)}%)';
}

class _Row extends StatelessWidget {
  const _Row(this.label, this.value, {this.color});
  final String label;
  final String value;
  final Color? color;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(label, style: Theme.of(context).textTheme.bodyMedium)),
          Expanded(
            flex: 6,
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: Theme.of(context).textTheme.labelLarge?.copyWith(color: color),
            ),
          ),
        ],
      ),
    );
  }
}

class _AccessibleMatrix extends StatelessWidget {
  const _AccessibleMatrix({required this.matrix});
  final ConfusionMatrixResult matrix;

  @override
  Widget build(BuildContext context) {
    return Table(
      border: TableBorder.all(color: Theme.of(context).dividerColor),
      children: [
        TableRow(
          children: [
            const Padding(padding: EdgeInsets.all(6), child: Text('Act\\Per')),
            for (final l in matrix.labels)
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(l.substring(0, 1).toUpperCase(),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.labelLarge),
              ),
          ],
        ),
        for (var r = 0; r < matrix.labels.length; r++)
          TableRow(
            children: [
              Padding(
                padding: const EdgeInsets.all(6),
                child: Text(matrix.labels[r], style: Theme.of(context).textTheme.labelLarge),
              ),
              for (var c = 0; c < matrix.labels.length; c++)
                Builder(builder: (context) {
                  final count = matrix.counts[r][c];
                  final rowSum = matrix.counts[r].reduce((a, b) => a + b);
                  final ratio = rowSum == 0 ? 0.0 : count / rowSum;
                  final scheme = Theme.of(context).colorScheme;
                  final cellColor = count == 0
                      ? Colors.transparent
                      : (r == c
                          ? scheme.primary.withValues(alpha: (0.15 + ratio * 0.45).clamp(0.15, 0.60))
                          : scheme.error.withValues(alpha: (0.15 + ratio * 0.45).clamp(0.15, 0.60)));
                  return Container(
                    color: cellColor,
                    padding: const EdgeInsets.all(6),
                    child: Text(
                      '$count',
                      textAlign: TextAlign.center,
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                  );
                }),
            ],
          ),
      ],
    );
  }
}
