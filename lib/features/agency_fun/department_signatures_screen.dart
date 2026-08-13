import 'package:flutter/material.dart';

import '../../core/app_theme.dart';
import '../../core/ui.dart';
import '../fuel/fuel_models.dart';
import '../fuel/fuel_widgets.dart';

class DepartmentSignaturesScreen extends StatefulWidget {
  const DepartmentSignaturesScreen({
    super.key,
    required this.catalog,
    required this.stock,
    required this.onSurpriseClient,
  });

  final List<FuelCatalogItem> catalog;
  final Map<String, bool> stock;
  final Future<void> Function() onSurpriseClient;

  @override
  State<DepartmentSignaturesScreen> createState() =>
      _DepartmentSignaturesScreenState();
}

class _DepartmentSignaturesScreenState
    extends State<DepartmentSignaturesScreen> {
  bool _sendingSurprise = false;

  Future<void> _surpriseClient() async {
    if (_sendingSurprise) return;
    setState(() => _sendingSurprise = true);
    try {
      await widget.onSurpriseClient();
      if (mounted) {
        showActionMessage(
          context,
          'تنبيه العميل المفاجئ وصل للبانتري: قهوة ممتازة وكوبايات الضيوف.',
        );
      }
    } catch (_) {
      if (mounted) {
        showActionMessage(
          context,
          'تنبيه الضيافة معلق لحظة. جرّبه تاني.',
          error: true,
        );
      }
    } finally {
      if (mounted) setState(() => _sendingSurprise = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final byId = {for (final item in widget.catalog) item.id: item};
    return Scaffold(
      appBar: AppBar(
        title: const BidiText('مشروبات الأقسام · Department Signatures'),
        backgroundColor: Colors.transparent,
      ),
      body: GlowBackdrop(
        child: SafeArea(
          top: false,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(18, 8, 18, 38),
            children: [
              const BidiText(
                'كل قسم له ضغطه الخاص، فعملناله بروتوكول نجاة على مقاسه.',
                style: TextStyle(color: AppColors.muted),
              ),
              const SizedBox(height: 20),
              for (final department in _departments) ...[
                _DepartmentHeader(data: department),
                const SizedBox(height: 10),
                for (final itemId in department.itemIds) ...[
                  if (byId[itemId] != null)
                    _SignatureItemCard(
                      item: byId[itemId]!,
                      available: byId[itemId]!.isAvailable(widget.stock),
                      color: department.color,
                      onTap: () => Navigator.pop(context, byId[itemId]!),
                    ),
                  const SizedBox(height: 10),
                ],
                if (department.showSurpriseClient) ...[
                  PremiumGlassCard(
                    blurSigma: 0,
                    accent: AppColors.danger,
                    padding: const EdgeInsets.all(15),
                    child: Row(
                      children: [
                        Container(
                          width: 48,
                          height: 48,
                          decoration: BoxDecoration(
                            borderRadius: BorderRadius.circular(16),
                            color: AppColors.danger.withValues(alpha: 0.15),
                          ),
                          child: const Icon(
                            Icons.campaign_rounded,
                            color: AppColors.danger,
                          ),
                        ),
                        const SizedBox(width: 12),
                        const Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              BidiText(
                                'ميتينج مفاجئ · Surprise Client!',
                                style: TextStyle(fontWeight: FontWeight.w900),
                              ),
                              SizedBox(height: 3),
                              BidiText(
                                'طلب نجدة ضيافة بقهوة ممتازة وكوبايات الضيوف.',
                                style: TextStyle(
                                  color: AppColors.muted,
                                  fontSize: 10,
                                ),
                              ),
                            ],
                          ),
                        ),
                        FilledButton(
                          onPressed: _sendingSurprise ? null : _surpriseClient,
                          style: FilledButton.styleFrom(
                            backgroundColor: AppColors.danger,
                          ),
                          child: _sendingSurprise
                              ? const SizedBox.square(
                                  dimension: 18,
                                  child: CircularProgressIndicator(
                                    strokeWidth: 2,
                                  ),
                                )
                              : const BidiText('بلّغ'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                ],
                const SizedBox(height: 20),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _DepartmentHeader extends StatelessWidget {
  const _DepartmentHeader({required this.data});

  final _DepartmentData data;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: data.color.withValues(alpha: 0.14),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(data.icon, color: data.color),
        ),
        const SizedBox(width: 11),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              BidiText(
                data.title,
                style: const TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              BidiText(
                data.subtitle,
                style: TextStyle(
                  color: data.color,
                  fontSize: 10,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SignatureItemCard extends StatelessWidget {
  const _SignatureItemCard({
    required this.item,
    required this.available,
    required this.color,
    required this.onTap,
  });

  final FuelCatalogItem item;
  final bool available;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Opacity(
      opacity: available ? 1 : 0.46,
      child: PressableScale(
        onTap: available ? onTap : null,
        child: PremiumGlassCard(
          blurSigma: 0,
          accent: color,
          padding: const EdgeInsets.all(11),
          child: Row(
            children: [
              FuelPhoto(
                asset: item.imageAsset,
                width: 84,
                height: 84,
                borderRadius: 18,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BidiText(
                      item.name,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 15,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 5),
                    BidiText(
                      available ? item.description : 'خلصان من المخزون دلوقتي.',
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: available ? AppColors.muted : AppColors.danger,
                        fontSize: 10,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 6),
              Icon(
                available ? Icons.add_circle_rounded : Icons.block_rounded,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _DepartmentData {
  const _DepartmentData({
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.itemIds,
    this.showSurpriseClient = false,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final List<String> itemIds;
  final bool showSurpriseClient;
}

const _departments = <_DepartmentData>[
  _DepartmentData(
    title: 'Account Managers',
    subtitle: 'The Client Buffers · عوازل صدمات العميل',
    icon: Icons.support_agent_rounded,
    color: AppColors.gold,
    itemIds: ['feedback_cooler'],
    showSurpriseClient: true,
  ),
  _DepartmentData(
    title: 'Video Editors',
    subtitle: 'The Render Waiters · مستنيين الريندر',
    icon: Icons.movie_filter_rounded,
    color: AppColors.blue,
    itemIds: ['render_shot', 'heavy_timeline_snack'],
  ),
  _DepartmentData(
    title: 'Media Buyers',
    subtitle: 'The ROAS Hunters · صيادين الأرقام',
    icon: Icons.insights_rounded,
    color: AppColors.success,
    itemIds: ['roi_boost', 'budget_depleted'],
  ),
  _DepartmentData(
    title: 'Content Creators',
    subtitle: 'The Trend Chasers · ورا التريند بخطوة',
    icon: Icons.auto_awesome_motion_rounded,
    color: AppColors.magenta,
    itemIds: ['aesthetic_matcha', 'brainstorming_juice'],
  ),
];
