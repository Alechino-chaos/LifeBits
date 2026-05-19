import 'package:flutter/material.dart';

import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';
import '../widgets/empty_state.dart';
import '../widgets/info_item_card.dart';
import 'detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    required this.repository,
    super.key,
  });

  final InfoItemRepository repository;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  List<InfoItem> _items = [];
  bool _loading = true;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    _searchController.addListener(_loadItems);
    _loadItems();
  }

  @override
  void dispose() {
    _searchController.removeListener(_loadItems);
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _loadItems() async {
    if (!mounted) {
      return;
    }

    final version = ++_loadVersion;
    setState(() {
      _loading = true;
    });

    final items = await widget.repository.getAll(
      keyword: _searchController.text,
    );

    if (!mounted || version != _loadVersion) {
      return;
    }

    setState(() {
      _items = items;
      _loading = false;
    });
  }

  Future<void> _openDetailScreen(InfoItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DetailScreen(
          itemId: item.id,
          repository: widget.repository,
        ),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadItems();
  }

  @override
  Widget build(BuildContext context) {
    final hasKeyword = _searchController.text.trim().isNotEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('历史记录')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 12),
              child: TextField(
                controller: _searchController,
                textInputAction: TextInputAction.search,
                decoration: InputDecoration(
                  labelText: '搜索',
                  hintText: '搜索标题、备注、地点或原始信息',
                  prefixIcon: const Icon(Icons.search_outlined),
                  suffixIcon: hasKeyword
                      ? IconButton(
                          onPressed: _searchController.clear,
                          tooltip: '清空',
                          icon: const Icon(Icons.close_outlined),
                        )
                      : null,
                ),
              ),
            ),
            Expanded(
              child: RefreshIndicator(
                onRefresh: _loadItems,
                child: _loading
                    ? const Center(child: CircularProgressIndicator())
                    : _items.isEmpty
                        ? ListView(
                            children: [
                              EmptyState(
                                message: hasKeyword ? '没有找到相关记录' : '暂无记录',
                                icon: Icons.search_off_outlined,
                              ),
                            ],
                          )
                        : ListView.builder(
                            padding: const EdgeInsets.fromLTRB(20, 4, 20, 28),
                            itemCount: _items.length,
                            itemBuilder: (context, index) {
                              final item = _items[index];
                              return InfoItemCard(
                                item: item,
                                onTap: () => _openDetailScreen(item),
                              );
                            },
                          ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
