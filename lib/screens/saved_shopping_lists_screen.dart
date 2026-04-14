import 'package:flutter/material.dart';
import '../main.dart';
import '../models/meal_plan.dart';
import '../services/database_service.dart';
import '../widgets/text_input_dialog.dart';
import 'shopping_list_screen.dart';

class SavedShoppingListsScreen extends StatefulWidget {
  const SavedShoppingListsScreen({super.key});

  @override
  State<SavedShoppingListsScreen> createState() => _SavedShoppingListsScreenState();
}

class _SavedShoppingListsScreenState extends State<SavedShoppingListsScreen> {
  List<SavedPlan> _lists = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final lists = await DatabaseService().getSavedShoppingLists();
    if (mounted) {
      setState(() {
        _lists = lists;
        _loading = false;
      });
    }
  }

  Future<void> _delete(int id) async {
    await DatabaseService().deleteSavedPlan(id);
    if (mounted) setState(() => _lists.removeWhere((p) => p.id == id));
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
      decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(100)),
      child: Text(
        text,
        style: TextStyle(fontSize: 12, color: textColor, fontWeight: FontWeight.w600),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.background,
        title: const Text('買い物リスト'),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Divider(height: 0.5, color: AppColors.divider),
        ),
      ),
      body: _loading
          ? const Center(child: CircularProgressIndicator(color: AppColors.primary))
          : _lists.isEmpty
              ? const Center(
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(Icons.shopping_cart_outlined, size: 64, color: Colors.grey),
                      SizedBox(height: 16),
                      Text(
                        '保存された買い物リストはありません',
                        style: TextStyle(color: Colors.grey, fontSize: 16),
                      ),
                    ],
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
                  itemCount: _lists.length,
                  itemBuilder: (context, index) {
                    final item = _lists[index];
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
                          key: Key('shopping_${item.id}'),
                          direction: DismissDirection.endToStart,
                          background: Container(
                            color: Colors.red.shade400,
                            alignment: Alignment.centerRight,
                            padding: const EdgeInsets.only(right: 20),
                            child: const Icon(Icons.delete, color: Colors.white),
                          ),
                          onDismissed: (_) => _delete(item.id),
                          child: InkWell(
                            onLongPress: () async {
                              final newTitle = await showDialog<String?>(
                                context: context,
                                builder: (_) => TextInputDialog(
                                  title: 'リスト名を変更',
                                  defaultValue: item.title,
                                  hintText: 'リスト名',
                                  confirmLabel: '変更',
                                ),
                              );
                              if (newTitle == null || newTitle.trim().isEmpty) return;
                              await DatabaseService().renameSavedPlan(item.id, newTitle.trim());
                              if (mounted) _load();
                            },
                            onTap: () async {
                              await Navigator.push(
                                context,
                                MaterialPageRoute(
                                  builder: (_) => ShoppingListScreen(
                                    meals: item.plan.meals,
                                    shoppingList: item.plan.shoppingList,
                                  ),
                                ),
                              );
                              if (mounted) _load();
                            },
                            child: Padding(
                              padding: const EdgeInsets.all(16),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          item.title,
                                          style: const TextStyle(
                                            fontSize: 18,
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textPrimary,
                                            letterSpacing: -0.3,
                                          ),
                                        ),
                                      ),
                                      const Icon(Icons.chevron_right, color: Colors.grey, size: 20),
                                    ],
                                  ),
                                  const SizedBox(height: 6),
                                  Text(
                                    _formatDate(item.createdAt),
                                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                                  ),
                                  const SizedBox(height: 10),
                                  Row(
                                    children: [
                                      _pillBadge(
                                        '${item.plan.shoppingList.length}品目',
                                        AppColors.primaryLight,
                                        AppColors.primary,
                                      ),
                                      const SizedBox(width: 8),
                                      _pillBadge(
                                        '合計 ¥${item.totalCost}',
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
