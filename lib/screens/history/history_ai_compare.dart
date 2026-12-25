part of 'history_screens.dart';

/// "Ask AI what changed" for the two photo sets on the compare screen, and
/// the answer if one was asked before.
class AiCompareCard extends StatefulWidget {
  const AiCompareCard({
    super.key,
    required this.historyId,
    required this.then,
    required this.now,
  });
  final String historyId;
  final HistoryEntry then;
  final HistoryEntry now;

  @override
  State<AiCompareCard> createState() => _AiCompareCardState();
}

class _AiCompareCardState extends State<AiCompareCard> {
  AiCompareQuota? _quota;
  AiCompare? _answer;
  bool _loading = true;
  bool _asking = false;

  @override
  void initState() {
    super.initState();
    unawaited(_load());
  }

  Future<void> _load() async {
    final app = AppScope.read(context);
    AiCompareQuota? quota;
    AiCompare? answer;
    try {
      quota = await app.aiCompare.quota();
      final all = await app.aiCompare.list(widget.historyId);
      answer = all
          .where((c) => c.isFor(widget.then.id, widget.now.id))
          .firstOrNull;
    } catch (_) {
      // Offline: the button still shows; asking needs the network anyway.
    }
    if (!mounted) return;
    setState(() {
      _quota = quota;
      _answer = answer;
      _loading = false;
    });
  }

  Future<void> _ask() async {
    final app = AppScope.read(context);
    final left = _quota?.left;
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        title: Text(app.t('aicmp.confirmTitle')),
        content: Text(
          left == null
              ? app.t('aicmp.confirm')
              : app
                    .t('aicmp.confirmLeft')
                    .replaceAll('{n}', '$left')
                    .replaceAll('{max}', '${_quota!.limit}'),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(c, false),
            child: Text(app.t('aicmp.cancel')),
          ),
          TextButton(
            key: const Key('aicmp-go'),
            onPressed: () => Navigator.pop(c, true),
            child: Text(app.t('aicmp.ask')),
          ),
        ],
      ),
    );
    if (ok != true || !mounted) return;
    setState(() => _asking = true);
    try {
      final c = await app.aiCompare.compare(
        historyId: widget.historyId,
        then: widget.then,
        now: widget.now,
        lang: app.lang,
      );
      final quota = await app.aiCompare.quota();
      if (!mounted) return;
      setState(() {
        _answer = c;
        _quota = quota ?? _quota;
      });
    } on AiCompareLimitException catch (e) {
      if (!mounted) return;
      setState(() => _quota = AiCompareQuota(e.limit, e.limit));
      _tell(context, e.limit == 0 ? 'aicmp.noPlan' : 'aicmp.limit');
    } on AiComparePhotosPendingException {
      if (mounted) _tell(context, 'aicmp.pending');
    } catch (e) {
      if (mounted) _tell(context, _failKey(e));
    } finally {
      if (mounted) setState(() => _asking = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final scheme = Theme.of(context).colorScheme;
    final q = _quota;
    final noPlan = q != null && q.limit == 0;
    final usedUp = q != null && q.limit > 0 && q.left == 0;
    return Card(
      key: const Key('aicmp-card'),
      margin: const EdgeInsets.symmetric(vertical: 8),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Icon(Icons.auto_awesome, color: scheme.primary),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    app.t('aicmp.title'),
                    style: Theme.of(context).textTheme.titleMedium,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            if (_answer == null) Text(app.t('aicmp.help')),
            if (_answer != null) AiCompareAnswer(answer: _answer!),
            const SizedBox(height: 10),
            if (_loading)
              const Center(child: CircularProgressIndicator())
            else if (_asking)
              Column(
                children: [
                  const LinearProgressIndicator(),
                  const SizedBox(height: 6),
                  Text(app.t('aicmp.working'), textAlign: TextAlign.center),
                ],
              )
            else if (noPlan)
              Text(
                app.t('aicmp.noPlan'),
                key: const Key('aicmp-noplan'),
                style: TextStyle(color: scheme.error),
              )
            else ...[
              FilledButton.icon(
                key: const Key('aicmp-ask'),
                onPressed: usedUp ? null : _ask,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  app.t(_answer == null ? 'aicmp.ask' : 'aicmp.askAgain'),
                ),
              ),
              if (q != null)
                Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    usedUp
                        ? app.t('aicmp.limit')
                        : app
                              .t('aicmp.left')
                              .replaceAll('{n}', '${q.left}')
                              .replaceAll('{max}', '${q.limit}'),
                    key: const Key('aicmp-left'),
                    textAlign: TextAlign.center,
                    style: Theme.of(context).textTheme.bodySmall,
                  ),
                ),
            ],
          ],
        ),
      ),
    );
  }
}

({IconData icon, Color color}) _trendLook(AiTrend t) => switch (t) {
  AiTrend.better => _outcomeLook(HistoryOutcome.better),
  AiTrend.same => _outcomeLook(HistoryOutcome.same),
  AiTrend.worse => _outcomeLook(HistoryOutcome.worse),
  AiTrend.unclear => (icon: Icons.help_outline, color: const Color(0xFF6B6B6B)),
};

/// The AI's answer: summary, each change, what to watch, next step.
class AiCompareAnswer extends StatelessWidget {
  const AiCompareAnswer({super.key, required this.answer});
  final AiCompare answer;

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    final a = answer;
    final bold = Theme.of(context).textTheme.titleSmall;
    return Column(
      key: const Key('aicmp-answer'),
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        if (a.sample)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              app.t('aicmp.sampleLabel'),
              style: TextStyle(color: context.ink(_amber)),
            ),
          ),
        if (!a.isPlant || !a.samePlant)
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Text(
              app.t(a.isPlant ? 'aicmp.notSame' : 'aicmp.notPlant'),
              key: const Key('aicmp-warn'),
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
          ),
        Text(a.summary, key: const Key('aicmp-summary')),
        for (final c in a.changes)
          ListTile(
            contentPadding: EdgeInsets.zero,
            dense: true,
            leading: Icon(
              _trendLook(c.trend).icon,
              color: _trendLook(c.trend).color,
            ),
            title: Text(
              '${app.t('aicmp.part.${c.part.name}')} · '
              '${app.t('aicmp.trend.${c.trend.name}')}',
            ),
            subtitle: Text(c.what),
          ),
        if (a.watch.isNotEmpty) ...[
          const SizedBox(height: 4),
          Text(app.t('aicmp.watch'), style: bold),
          for (final w in a.watch) Text('• $w'),
        ],
        if (a.nextStep.isNotEmpty) ...[
          const SizedBox(height: 6),
          Text(app.t('aicmp.next'), style: bold),
          Text(a.nextStep),
        ],
        const SizedBox(height: 6),
        Text(
          '${app.t('aicmp.confidence')}: ${app.t('aicmp.conf.${a.confidence}')}'
          ' · ${historyDate(app, a.createdAt)}',
          style: Theme.of(context).textTheme.bodySmall,
        ),
        Text(
          app.t('aicmp.disclaimer'),
          style: Theme.of(context).textTheme.bodySmall,
        ),
        // Google Play: AI answers must be easy to flag in the app.
        if (!a.sample)
          Align(
            alignment: AlignmentDirectional.centerStart,
            child: TextButton.icon(
              key: const Key('aicmp-report'),
              icon: const Icon(Icons.flag_outlined, size: 18),
              label: Text(app.t('report.aiButton')),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                showDragHandle: true,
                builder: (_) => ReportSheet(
                  context_: TrustContext.other,
                  ref: 'aicmp:${a.id}',
                  reasons: const ['quality', 'abuse', 'other'],
                  labelPrefix: 'report.ai.',
                  titleKey: 'report.aiTitle',
                  helpKey: 'report.aiHelp',
                ),
              ),
            ),
          ),
      ],
    );
  }
}
