import 'package:flutter/material.dart';
import '../main.dart';
import '../models/meal_plan.dart';
import '../services/database_service.dart';
import '../widgets/text_input_dialog.dart';
import 'saved_plan_detail_screen.dart';

class SavedPlansScreen extends StatefulWidget {
  const SavedPlansScreen({super.key});

  @override
  State<SavedPlansScreen> createState() => _SavedPlansScreenState();
}

class _SavedPlansScreenState extends State<SavedPlansScreen> {
  List<SavedPlan> _plans = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadPlans();
  }

  Future<void> _loadPlans() async {
    final plans = await DatabaseService().getSavedPlans();
    if (mounted) {
      setState(() {
        _plans = plans;
        _loading = false;
      });
    }
  }

  Future<void> _deletePlan(int id) async {
    await DatabaseService().deleteSavedPlan(id);
    if (mounted) setState(() => _plans.removeWhere((p) => p.id == id));
  }

  String _formatDate(DateTime dt) {
    final m = dt.month.toString();
    final d = dt.day.toString();
    final h = dt.hour.toString().padLeft(2, '0');
    final min = dt.minute.toString().padLeft(2, '0');
    return '$m/$d $h:$min';
  }

  Widget _pillBadge(String text, Color bg, Color textColor) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(100),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          color: textColor,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildRenameDialog(BuildContext ctx, String currentTitle) {
    return TextInputDialog(
      title: 'プラン名を変更',
      defaultValue: currentTitle,
      hintText: 'プラン名',
      confirmLabel: '変更',
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('保存したプラン'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(height: 0.5, color: AppColors.divider),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _plans.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.bookmark_border, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        'まだ保存されたプランはありません',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  itemCount: _plans.length,
                  itemBuilder: (context, index) {
                    final plan = _plans[index];
                    return Container(
                      margin: const EdgeInsets.only(bottom: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(20),
                        boxShadow: const [
                          BoxShadow(
                            color: Color(0x1AFF4D2D),
                            blurRadius: 24,
                            offset: Offset(0, 4),
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(20),
                        child: Dismissible(
                          key: Key('plan_${plan.id}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Colors.red.shade400,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) => _deletePlan(plan.id),
                          child: InkWell(
                            onLongPress: () async {
                              final newTitle = await showDialog<String?>(
                                context: context,
                                builder: (ctx) =>
                                    _buildRenameDialog(ctx, plan.title),
                              );
                              if (newTitle == null ||
                                  newTitle.trim().isEmpty) {
                                return;
                              }
                              await DatabaseService()
                                  .renameSavedPlan(plan.id, newTitle.trim());
                              if (mounted) _loadPlans();
                            },
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) =>
                                      SavedPlanDetailScreen(savedPlan: plan),
                                ),
                              );
                              if (mounted) _loadPlans();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  // タイトル行（レストラン名スタイル）
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          plan.title,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right,
                                          color: Colors.grey, size: 20),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  // 保存日時（住所スタイル）
                                  Text(
                                    _formatDate(plan.createdAt),
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: AppColors.textSecondary,
                                    ),
                                  ),
                                  const SizedBox(height: 10),
                                  // ピル型バッジ
                                  Row(
                                    children: [
                                      _pillBadge(
                                        '${plan.days}日間',
                                        AppColors.primaryLight,
                                        AppColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      _pillBadge(
                                        '合計 ¥${plan.totalCost}',
                                        AppColors.secondaryLight,
                                        AppColors.secondary,
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
