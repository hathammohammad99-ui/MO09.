import 'package:flutter/material.dart';

import '../../core/errors.dart';
import '../../core/models.dart';
import '../../core/scope.dart';
import '../../core/theme.dart';
import '../../widgets/common.dart';

/// شاشة التحديات: أنجز المطلوب ثم اضغط لاستلام الخبرة.
class ChallengesScreen extends StatefulWidget {
  const ChallengesScreen({super.key});

  @override
  State<ChallengesScreen> createState() => _ChallengesScreenState();
}

class _ChallengesScreenState extends State<ChallengesScreen> {
  String? _claiming;

  Future<void> _claim(Challenge c) async {
    setState(() => _claiming = c.key);
    final app = AppScope.read(context);
    try {
      final xp = await app.repo.claimChallenge(c.key);
      await app.loadDashboard();
      if (mounted) showMessage(context, 'حصلت على $xp نقطة خبرة!');
    } catch (e) {
      if (mounted) showMessage(context, arabicError(e), error: true);
    } finally {
      if (mounted) setState(() => _claiming = null);
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = AppScope.of(context).dashboard;
    return Scaffold(
      appBar: AppBar(title: const Text('التحديات')),
      body: PageShell(
        child: d == null
            ? const LoadingView()
            : ListView(
                children: [
                  _Section(
                    title: 'تحديات اليوم',
                    items: d.challenges
                        .where((c) => c.period == 'daily')
                        .toList(),
                    claiming: _claiming,
                    onClaim: _claim,
                  ),
                  _Section(
                    title: 'تحديات الأسبوع',
                    items: d.challenges
                        .where((c) => c.period == 'weekly')
                        .toList(),
                    claiming: _claiming,
                    onClaim: _claim,
                  ),
                  _Section(
                    title: 'إنجازات مرة واحدة',
                    items: d.challenges
                        .where((c) => c.period == 'once')
                        .toList(),
                    claiming: _claiming,
                    onClaim: _claim,
                  ),
                ],
              ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section({
    required this.title,
    required this.items,
    required this.claiming,
    required this.onClaim,
  });

  final String title;
  final List<Challenge> items;
  final String? claiming;
  final ValueChanged<Challenge> onClaim;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 14, 4, 8),
          child: Text(title, style: tx(20, weight: 800)),
        ),
        for (final c in items)
          Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _ChallengeCard(
              c: c,
              loading: claiming == c.key,
              onClaim: () => onClaim(c),
            ),
          ),
      ],
    );
  }
}

class _ChallengeCard extends StatelessWidget {
  const _ChallengeCard({
    required this.c,
    required this.loading,
    required this.onClaim,
  });

  final Challenge c;
  final bool loading;
  final VoidCallback onClaim;

  @override
  Widget build(BuildContext context) {
    final shown = c.progress > c.target ? c.target : c.progress;
    return AppCard(
      border: c.complete && !c.claimed ? AppColors.green : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(c.title, style: tx(18, weight: 700))),
              Pill(
                '+${c.reward}',
                color: AppColors.yellowDark,
                icon: Icons.bolt_rounded,
              ),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: BarMeter(
                  value: c.target == 0 ? 0 : shown / c.target,
                  color: c.claimed ? AppColors.muted : AppColors.teal,
                ),
              ),
              const SizedBox(width: 10),
              Text(
                '$shown/${c.target}',
                style: tx(15, weight: 800, color: AppColors.muted),
              ),
            ],
          ),
          if (c.claimed) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                const Icon(Icons.check_circle_rounded, color: AppColors.green),
                const SizedBox(width: 6),
                Text(
                  'تم استلام المكافأة',
                  style: tx(15, weight: 700, color: AppColors.green),
                ),
              ],
            ),
          ] else if (c.complete) ...[
            const SizedBox(height: 12),
            BigButton(
              label: 'استلم المكافأة',
              icon: Icons.card_giftcard_rounded,
              color: AppColors.green,
              darkColor: AppColors.greenDark,
              height: 48,
              loading: loading,
              onPressed: onClaim,
            ),
          ],
        ],
      ),
    );
  }
}
