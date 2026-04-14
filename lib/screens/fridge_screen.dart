import 'package:flutter/material.dart';
import '../main.dart';
import '../models/fridge_item.dart';
import '../services/database_service.dart';
import '../services/subscription_service.dart';
import 'paywall_screen.dart';

class FridgeScreen extends StatefulWidget {
  const FridgeScreen({super.key});

  @override
  State<FridgeScreen> createState() => _FridgeScreenState();
}

class _FridgeScreenState extends State<FridgeScreen> {
  final DatabaseService _db = DatabaseService();
  List<FridgeItem> _items = [];
  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _loadItems();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    final items = await _db.getFridgeItems();
    setState(() => _items = items);
  }

  Future<void> _addItem() async {
    final name = _controller.text.trim();
    if (name.isEmpty) return;
    await _db.addFridgeItem(name);
    _controller.clear();
    await _loadItems();
  }

  Future<void> _deleteItem(int id) async {
    await _db.deleteFridgeItem(id);
    await _loadItems();
  }

  Future<void> _clearAll() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('冷蔵庫を空にしますか？'),
        content: const Text('登録している全ての食材を削除します。'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('キャンセル')),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('削除', style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (confirmed == true) {
      await _db.clearFridge();
      await _loadItems();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isPremium = SubscriptionService().isPremium;

    // 無料ユーザーにはペイウォールを表示
    if (!isPremium) {
      return Scaffold(
        backgroundColor: AppColors.background,
        appBar: AppBar(
          title: const Text('冷蔵庫の中身'),
          backgroundColor: AppColors.background,
        ),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Container(
                  width: 80,
                  height: 80,
                  decoration: BoxDecoration(
                    color: AppColors.primaryLight,
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.kitchen_outlined, size: 40, color: AppColors.primary),
                ),
                const SizedBox(height: 24),
                const Text(
                  '冷蔵庫機能はプレミアム限定です',
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 12),
                const Text(
                  '冷蔵庫にある食材を登録して、\n買い物リストと連携できます。',
                  style: TextStyle(fontSize: 14, color: AppColors.textSecondary, height: 1.6),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 32),
                SizedBox(
                  width: double.infinity,
                  height: 52,
                  child: ElevatedButton(
                    onPressed: () async {
                      final upgraded = await Navigator.push<bool>(
                        context,
                        MaterialPageRoute(
                          builder: (_) => const PaywallScreen(
                            reason: '冷蔵庫機能はプレミアムプランでご利用いただけます',
                          ),
                        ),
                      );
                      if (upgraded == true && mounted) {
                        setState(() {}); // 再描画でプレミアム画面に切り替え
                      }
                    },
                    child: const Text('プレミアムにアップグレード ✨', style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('冷蔵庫の中身'),
        backgroundColor: AppColors.background,
        actions: [
          if (_items.isNotEmpty)
            TextButton(
              onPressed: _clearAll,
              child: const Text('全削除', style: TextStyle(color: AppColors.danger)),
            ),
        ],
      ),
      body: Column(
        children: [
          // 追加フォーム
          Container(
            margin: const EdgeInsets.fromLTRB(16, 8, 16, 0),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              children: [
                Expanded(
                  child: TextField(
                    controller: _controller,
                    decoration: const InputDecoration(
                      hintText: '食材名を入力（例：鶏むね肉、卵）',
                      hintStyle: TextStyle(color: AppColors.textSecondary, fontSize: 14),
                      border: InputBorder.none,
                      contentPadding: EdgeInsets.zero,
                      isDense: true,
                    ),
                    textInputAction: TextInputAction.done,
                    onSubmitted: (_) => _addItem(),
                  ),
                ),
                GestureDetector(
                  onTap: _addItem,
                  child: Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: AppColors.primary,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.add, color: Colors.white, size: 18),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 12),

          // ヒント
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20),
            child: Row(
              children: [
                const Icon(Icons.info_outline, size: 14, color: AppColors.textSecondary),
                const SizedBox(width: 6),
                const Expanded(
                  child: Text(
                    '買い物リストで冷蔵庫の食材を使うか選択できます',
                    style: TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 8),

          // 食材リスト
          Expanded(
            child: _items.isEmpty
                ? Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.kitchen_outlined, size: 64, color: AppColors.divider),
                        const SizedBox(height: 16),
                        const Text(
                          '冷蔵庫に食材が登録されていません',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 15),
                        ),
                        const SizedBox(height: 8),
                        const Text(
                          '上のフォームから追加してください',
                          style: TextStyle(color: AppColors.textSecondary, fontSize: 13),
                        ),
                      ],
                    ),
                  )
                : ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 32),
                    children: [
                      Container(
                        decoration: BoxDecoration(
                          color: AppColors.surface,
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Column(
                          children: _items.asMap().entries.map((entry) {
                            final item = entry.value;
                            final isLast = entry.key == _items.length - 1;
                            return Column(
                              children: [
                                ListTile(
                                  leading: Container(
                                    width: 36,
                                    height: 36,
                                    decoration: BoxDecoration(
                                      color: AppColors.primaryLight,
                                      borderRadius: BorderRadius.circular(10),
                                    ),
                                    child: const Icon(
                                      Icons.kitchen_outlined,
                                      size: 18,
                                      color: AppColors.primary,
                                    ),
                                  ),
                                  title: Text(
                                    item.name,
                                    style: const TextStyle(
                                      fontSize: 15,
                                      color: AppColors.textPrimary,
                                    ),
                                  ),
                                  trailing: GestureDetector(
                                    onTap: () => item.id != null ? _deleteItem(item.id!) : null,
                                    child: Container(
                                      padding: const EdgeInsets.all(6),
                                      decoration: BoxDecoration(
                                        color: AppColors.background,
                                        borderRadius: BorderRadius.circular(8),
                                      ),
                                      child: const Icon(
                                        Icons.close,
                                        size: 16,
                                        color: AppColors.textSecondary,
                                      ),
                                    ),
                                  ),
                                ),
                                if (!isLast)
                                  Divider(height: 1, indent: 56, color: AppColors.divider),
                              ],
                            );
                          }).toList(),
                        ),
                      ),
                    ],
                  ),
          ),
        ],
      ),
    );
  }
}
