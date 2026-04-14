import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../models/meal.dart';
import '../models/meal_plan.dart';
import '../services/database_service.dart';
import '../services/ingredient_price_service.dart';
import '../widgets/ad_banner_widget.dart';
import '../widgets/text_input_dialog.dart';
import '../main.dart';

class ShoppingListScreen extends StatefulWidget {
  final List<Meal> meals;
  final List<ShoppingItem>? shoppingList; // プランモード時に指定
  const ShoppingListScreen({super.key, required this.meals, this.shoppingList});

  @override
  State<ShoppingListScreen> createState() => _ShoppingListScreenState();
}

class _ShoppingListScreenState extends State<ShoppingListScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  late Map<String, bool> _checkedItems;
  late Map<String, int> _ingredientPrices;
  late Map<String, String> _ingredientUnits;
  late List<String> _allIngredients;

  // 冷蔵庫の食材（名前セット）
  Set<String> _fridgeItems = {};
  // 冷蔵庫から使う：true=冷蔵庫から使う（買わない）、false=買う
  Map<String, bool> _useFromFridge = {};

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
    _buildData();
    _loadFridgeItems();
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _buildData() {
    final ingredientMap = <String, int>{};
    final unitMap = <String, String>{};

    if (widget.shoppingList != null) {
      // プランモード: 渡された買い物リストをそのまま使う
      for (final item in widget.shoppingList!) {
        ingredientMap[item.name] = item.price;
        unitMap[item.name] = item.unit;
      }
    } else {
      // スワイプモード: mealsから食材を集計
      final cookingMeals = widget.meals.where((m) => m.type == '自炊').toList();
      for (final meal in cookingMeals) {
        for (final ing in meal.ingredientDetails) {
          if (!ingredientMap.containsKey(ing.name)) {
            ingredientMap[ing.name] = ing.price;
            unitMap[ing.name] = ing.unit;
          }
        }
      }
    }

    _allIngredients = ingredientMap.keys.toList()..sort();
    _ingredientPrices = ingredientMap;
    _ingredientUnits = unitMap;
    _checkedItems = {for (final i in _allIngredients) i: false};
  }

  Future<void> _showPriceEditDialog(String ingredientName) async {
    final controller = TextEditingController(
      text: (_ingredientPrices[ingredientName] ?? 0).toString(),
    );
    await showDialog(
      context: context,
      builder: (_) => AlertDialog(
        title: Text('$ingredientName の価格を修正'),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(
            suffixText: '円',
            labelText: '価格',
          ),
          autofocus: true,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('キャンセル'),
          ),
          ElevatedButton(
            onPressed: () async {
              final price = int.tryParse(controller.text);
              if (price != null && price >= 0) {
                final unit = _ingredientUnits[ingredientName] ?? '';
                await IngredientPriceService().updatePrice(ingredientName, price, unit);
                setState(() => _ingredientPrices[ingredientName] = price);
              }
              if (mounted) Navigator.pop(context);
            },
            child: const Text('保存'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveShoppingList() async {
    final title = await showDialog<String?>(
      context: context,
      builder: (_) => const TextInputDialog(
        title: '買い物リストを保存',
        defaultValue: '',
        hintText: '例: 今週の買い物',
        confirmLabel: '保存',
      ),
    );
    if (title == null || title.trim().isEmpty) return;

    final shoppingItems = _allIngredients.map((name) => ShoppingItem(
      name: name,
      price: _ingredientPrices[name] ?? 0,
      unit: _ingredientUnits[name] ?? '',
      usedInDays: [],
    )).toList();

    await DatabaseService().saveShoppingList(
      widget.meals,
      shoppingItems,
      _ingredientTotal,
      title.trim(),
    );

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('買い物リストを保存しました'), duration: Duration(seconds: 2)),
      );
      Navigator.popUntil(context, (route) => route.isFirst);
    }
  }

  void _shareShoppingList() {
    final toBuy = _toBuyIngredients;
    if (toBuy.isEmpty) return;

    final buffer = StringBuffer();
    buffer.writeln('🛒 買い物リスト\n');
    for (final name in toBuy) {
      final price = _ingredientPrices[name] ?? 0;
      final priceStr = price > 0 ? '（¥$price）' : '';
      buffer.writeln('・$name$priceStr');
    }
    buffer.writeln('\n食材費合計: ¥$_ingredientTotal');
    if (_eatingOutTotal > 0) {
      buffer.writeln('外食費合計: ¥$_eatingOutTotal');
    }
    buffer.writeln('合計: ¥$_grandTotal');
    buffer.writeln('\n#買い物リスト #自炊 #節約 #一人暮らし');

    Share.share(buffer.toString());
  }

  Future<void> _loadFridgeItems() async {
    final items = await DatabaseService().getFridgeItems();
    final fridgeNames = items.map((i) => i.name).toSet();
    setState(() {
      _fridgeItems = fridgeNames;
      // 冷蔵庫にある食材はデフォルトで「冷蔵庫から使う」
      _useFromFridge = {
        for (final name in _allIngredients)
          if (fridgeNames.contains(name)) name: true,
      };
    });
  }

  bool _isInFridge(String name) => _fridgeItems.contains(name);
  bool _usesFridge(String name) => _useFromFridge[name] ?? false;

  // 買うべき食材のみ（冷蔵庫から使わない分）
  List<String> get _toBuyIngredients =>
      _allIngredients.where((i) => !_usesFridge(i)).toList();

  int get _cookingTotal => widget.meals
      .where((m) => m.type == '自炊')
      .fold(0, (sum, m) => sum + m.cost);

  int get _eatingOutTotal => widget.meals
      .where((m) => m.type != '自炊')
      .fold(0, (sum, m) => sum + m.cost);

  // プランモードの場合は食材合計のみ、スワイプモードは料理コスト合計
  int get _grandTotal =>
      widget.shoppingList != null ? _ingredientTotal : _cookingTotal + _eatingOutTotal;

  int get _ingredientTotal {
    return _toBuyIngredients.fold(
        0, (sum, name) => sum + (_ingredientPrices[name] ?? 0));
  }

  int get _checkedCount =>
      _checkedItems.entries.where((e) => e.value && !_usesFridge(e.key)).length;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('買い物リスト'),
        backgroundColor: AppColors.background,
        actions: [
          if (_toBuyIngredients.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareShoppingList,
            ),
          IconButton(
            icon: const Icon(Icons.save_outlined),
            tooltip: '保存',
            onPressed: _saveShoppingList,
          ),
        ],
        bottom: TabBar(
          controller: _tabController,
          labelColor: AppColors.primary,
          unselectedLabelColor: AppColors.textSecondary,
          indicatorColor: AppColors.primary,
          indicatorSize: TabBarIndicatorSize.label,
          labelStyle: const TextStyle(fontWeight: FontWeight.w600),
          tabs: const [
            Tab(text: '🛒 食材リスト'),
            Tab(text: '🍽 メニュー内訳'),
          ],
        ),
      ),
      body: Column(
        children: [
          _buildBudgetSummary(),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildShoppingTab(),
                _buildMenuTab(),
              ],
            ),
          ),
          const AdBannerWidget(),
        ],
      ),
    );
  }

  Widget _buildBudgetSummary() {
    return Container(
      margin: const EdgeInsets.all(16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFFF7A50), AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text('合計予算',
                  style: TextStyle(color: Colors.white70, fontSize: 13)),
              Text(
                '¥$_grandTotal',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 28,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.5,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _summaryChip('🍳 食材費', '¥$_ingredientTotal'),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _summaryChip('🍜 外食費', '¥$_eatingOutTotal'),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _summaryChip(String label, String amount) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label, style: const TextStyle(color: Colors.white, fontSize: 12)),
          Text(amount,
              style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                  fontSize: 13)),
        ],
      ),
    );
  }

  Widget _buildShoppingTab() {
    if (_allIngredients.isEmpty) {
      return const Center(
        child: Text('自炊メニューがありません', style: TextStyle(color: AppColors.textSecondary)),
      );
    }

    final toBuy = _toBuyIngredients;
    final fromFridge = _allIngredients.where(_usesFridge).toList();

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
        // 進捗バー（買うものだけ）
        if (toBuy.isNotEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Row(
              children: [
                Expanded(
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: toBuy.isEmpty ? 0 : _checkedCount / toBuy.length,
                      backgroundColor: AppColors.divider,
                      color: AppColors.accent,
                      minHeight: 6,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  '$_checkedCount/${toBuy.length}',
                  style: const TextStyle(
                    color: AppColors.textSecondary,
                    fontWeight: FontWeight.w600,
                    fontSize: 13,
                  ),
                ),
                const SizedBox(width: 12),
                GestureDetector(
                  onTap: () => setState(() {
                    for (final k in _checkedItems.keys) _checkedItems[k] = false;
                  }),
                  child: const Text(
                    'リセット',
                    style: TextStyle(color: AppColors.primary, fontSize: 13),
                  ),
                ),
              ],
            ),
          ),

        // 買うもの
        if (toBuy.isNotEmpty) ...[
          _sectionHeader('🛒 購入が必要', AppColors.textSecondary),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: toBuy.asMap().entries.map((entry) {
                final ingredient = entry.value;
                final isLast = entry.key == toBuy.length - 1;
                final checked = _checkedItems[ingredient] ?? false;
                final price = _ingredientPrices[ingredient] ?? 0;
                final inFridge = _isInFridge(ingredient);
                return Column(
                  children: [
                    ListTile(
                      onTap: () => setState(() => _checkedItems[ingredient] = !checked),
                      leading: GestureDetector(
                        onTap: () => setState(() => _checkedItems[ingredient] = !checked),
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 200),
                          width: 24,
                          height: 24,
                          decoration: BoxDecoration(
                            color: checked ? AppColors.primary : Colors.transparent,
                            border: Border.all(
                              color: checked ? AppColors.primary : AppColors.divider,
                              width: 2,
                            ),
                            borderRadius: BorderRadius.circular(6),
                          ),
                          child: checked
                              ? const Icon(Icons.check, size: 14, color: Colors.white)
                              : null,
                        ),
                      ),
                      title: Text(
                        ingredient,
                        style: TextStyle(
                          fontSize: 15,
                          decoration: checked ? TextDecoration.lineThrough : null,
                          color: checked ? AppColors.textSecondary : AppColors.textPrimary,
                        ),
                      ),
                      subtitle: () {
                        final unit = _ingredientUnits[ingredient] ?? '';
                        return unit.isNotEmpty
                            ? Text(unit, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary))
                            : null;
                      }(),
                      trailing: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (price > 0)
                            Text(
                              '¥$price',
                              style: TextStyle(
                                color: checked ? AppColors.textSecondary : AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          // 価格修正ボタン
                          GestureDetector(
                            onTap: () => _showPriceEditDialog(ingredient),
                            child: Padding(
                              padding: const EdgeInsets.only(left: 6),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 16,
                                color: checked ? AppColors.divider : AppColors.textSecondary,
                              ),
                            ),
                          ),
                          // 冷蔵庫にある場合、「冷蔵庫から使う」ボタン
                          if (inFridge) ...[
                            const SizedBox(width: 6),
                            GestureDetector(
                              onTap: () => setState(() => _useFromFridge[ingredient] = true),
                              child: Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: AppColors.primaryLight,
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: const Text(
                                  '冷蔵庫から使う',
                                  style: TextStyle(
                                    fontSize: 11,
                                    color: AppColors.primary,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ],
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

        // 冷蔵庫から使うもの
        if (fromFridge.isNotEmpty) ...[
          const SizedBox(height: 16),
          _sectionHeader('❄️ 冷蔵庫から使う', AppColors.textSecondary),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: fromFridge.asMap().entries.map((entry) {
                final ingredient = entry.value;
                final isLast = entry.key == fromFridge.length - 1;
                return Column(
                  children: [
                    ListTile(
                      leading: Container(
                        width: 24,
                        height: 24,
                        decoration: BoxDecoration(
                          color: AppColors.success.withValues(alpha: 0.15),
                          borderRadius: BorderRadius.circular(6),
                        ),
                        child: const Icon(Icons.kitchen_outlined, size: 14, color: AppColors.success),
                      ),
                      title: Text(
                        ingredient,
                        style: const TextStyle(
                          fontSize: 15,
                          color: AppColors.textSecondary,
                          decoration: TextDecoration.lineThrough,
                        ),
                      ),
                      trailing: GestureDetector(
                        onTap: () => setState(() => _useFromFridge.remove(ingredient)),
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.background,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Text(
                            '購入に変更',
                            style: TextStyle(
                              fontSize: 11,
                              color: AppColors.textSecondary,
                            ),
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
      ],
    );
  }

  Widget _sectionHeader(String title, Color color) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        title,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: color,
          letterSpacing: 0.3,
        ),
      ),
    );
  }

  Widget _buildMenuTab() {
    final isMultiDay = widget.meals.any((m) => m.day > 0);

    if (isMultiDay) {
      // 複数日モード: Day別にグループ表示
      final days = widget.meals.map((m) => m.day).toSet().toList()..sort();
      return ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
        children: days.expand((day) {
          final dayMeals = widget.meals.where((m) => m.day == day).toList();
          return [
            Padding(
              padding: const EdgeInsets.only(top: 12, bottom: 8, left: 4),
              child: Text(
                'Day $day',
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                  color: AppColors.textPrimary,
                ),
              ),
            ),
            ...dayMeals.map((meal) => _buildMealCard(meal)),
          ];
        }).toList(),
      );
    }

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: widget.meals.map(_buildMealCard).toList(),
    );
  }

  Widget _buildMealCard(Meal meal) {
    final isJapanese = meal.type == '自炊';
    final color = isJapanese ? AppColors.primary : AppColors.secondary;
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: color.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  isJapanese ? '🍳 自炊' : '🍜 外食',
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600),
                ),
              ),
              const Spacer(),
              Text(
                '¥${meal.cost}',
                style: TextStyle(
                  color: color,
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            meal.name,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: AppColors.textPrimary,
            ),
          ),
          if (meal.sharedIngredientsNote.isNotEmpty) ...[
            const SizedBox(height: 6),
            Row(
              children: [
                const Icon(Icons.repeat, size: 13, color: AppColors.secondary),
                const SizedBox(width: 4),
                Expanded(
                  child: Text(
                    meal.sharedIngredientsNote,
                    style: const TextStyle(fontSize: 12, color: AppColors.secondary),
                  ),
                ),
              ],
            ),
          ],
          if (isJapanese && meal.ingredientDetails.isNotEmpty) ...[
            const SizedBox(height: 10),
            ...meal.ingredientDetails.map((ing) => Padding(
              padding: const EdgeInsets.only(bottom: 4),
              child: Row(
                children: [
                  const Icon(Icons.circle, size: 5, color: AppColors.textSecondary),
                  const SizedBox(width: 8),
                  Expanded(child: Text(ing.name, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
                  if (ing.price > 0)
                    Text('¥${ing.price}', style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                ],
              ),
            )),
          ],
        ],
      ),
    );
  }
}
