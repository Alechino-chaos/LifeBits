import 'package:flutter/material.dart';

import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';
import '../services/notification_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/info_item_card.dart';
import 'detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({
    required this.repository,
    required this.notificationService,
    this.initialTag,
    super.key,
  });

  final InfoItemRepository repository;
  final NotificationService notificationService;
  final String? initialTag;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _searchController = TextEditingController();
  List<InfoItem> _items = [];
  List<String> _tags = [];
  bool _loading = true;
  String? _selectedType;
  String? _selectedTag;
  bool? _hasAttachment;
  bool? _hasReminder;
  bool _includeArchived = false;
  int _loadVersion = 0;

  @override
  void initState() {
    super.initState();
    _selectedTag = widget.initialTag;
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
      type: _selectedType,
      tag: _selectedTag,
      includeArchived: _includeArchived,
      hasAttachment: _hasAttachment,
      hasReminder: _hasReminder,
    );
    final tags = await widget.repository.getAllTags();

    if (!mounted || version != _loadVersion) {
      return;
    }

    setState(() {
      _items = items;
      _tags = tags;
      _loading = false;
    });
  }

  Future<void> _openDetailScreen(InfoItem item) async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => DetailScreen(
          itemId: item.id,
          repository: widget.repository,
          notificationService: widget.notificationService,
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
    final hasFilters = _selectedType != null ||
        _selectedTag != null ||
        _hasAttachment != null ||
        _hasReminder != null ||
        _includeArchived;

    return Scaffold(
      appBar: AppBar(title: const Text('历史记录')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
              child: Column(
                children: [
                  TextField(
                    controller: _searchController,
                    textInputAction: TextInputAction.search,
                    decoration: InputDecoration(
                      labelText: '搜索',
                      hintText: '搜索标题、备注、地点、标签或原始信息',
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
                  const SizedBox(height: 10),
                  SingleChildScrollView(
                    scrollDirection: Axis.horizontal,
                    child: Row(
                      children: [
                        FilterChip(
                          label: const Text('有附件'),
                          selected: _hasAttachment == true,
                          onSelected: (selected) {
                            setState(() {
                              _hasAttachment = selected ? true : null;
                            });
                            _loadItems();
                          },
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('有提醒'),
                          selected: _hasReminder == true,
                          onSelected: (selected) {
                            setState(() {
                              _hasReminder = selected ? true : null;
                            });
                            _loadItems();
                          },
                        ),
                        const SizedBox(width: 8),
                        FilterChip(
                          label: const Text('含归档'),
                          selected: _includeArchived,
                          onSelected: (selected) {
                            setState(() {
                              _includeArchived = selected;
                            });
                            _loadItems();
                          },
                        ),
                        const SizedBox(width: 8),
                        if (hasFilters)
                          ActionChip(
                            label: const Text('清除筛选'),
                            onPressed: () {
                              setState(() {
                                _selectedType = null;
                                _selectedTag = null;
                                _hasAttachment = null;
                                _hasReminder = null;
                                _includeArchived = false;
                              });
                              _loadItems();
                            },
                          ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 8),
                  Row(
                    children: [
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _selectedType,
                          decoration: const InputDecoration(labelText: '类型'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('全部类型'),
                            ),
                            for (final type in InfoItem.allowedTypes)
                              DropdownMenuItem<String?>(
                                value: type,
                                child: Text(InfoItem.typeLabel(type)),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedType = value;
                            });
                            _loadItems();
                          },
                        ),
                      ),
                      const SizedBox(width: 10),
                      Expanded(
                        child: DropdownButtonFormField<String?>(
                          initialValue: _selectedTag,
                          decoration: const InputDecoration(labelText: '标签'),
                          items: [
                            const DropdownMenuItem<String?>(
                              value: null,
                              child: Text('全部标签'),
                            ),
                            for (final tag in _tags)
                              DropdownMenuItem<String?>(
                                value: tag,
                                child: Text(tag),
                              ),
                          ],
                          onChanged: (value) {
                            setState(() {
                              _selectedTag = value;
                            });
                            _loadItems();
                          },
                        ),
                      ),
                    ],
                  ),
                ],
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
                                message: hasKeyword || hasFilters
                                    ? '没有找到相关记录'
                                    : '暂无记录',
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
