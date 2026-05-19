import 'package:flutter/material.dart';

import '../models/info_item.dart';
import '../repositories/info_item_repository.dart';
import '../services/ai_extraction_service.dart';
import '../widgets/empty_state.dart';
import '../widgets/info_item_card.dart';
import 'detail_screen.dart';
import 'history_screen.dart';
import 'input_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({
    required this.repository,
    required this.aiExtractionService,
    super.key,
  });

  final InfoItemRepository repository;
  final AiExtractionService aiExtractionService;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<InfoItem> _recentItems = [];
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    _loadRecentItems();
  }

  Future<void> _loadRecentItems() async {
    if (!mounted) {
      return;
    }

    setState(() {
      _loading = true;
    });

    final items = await widget.repository.getRecent();

    if (!mounted) {
      return;
    }

    setState(() {
      _recentItems = items;
      _loading = false;
    });
  }

  Future<void> _openInputScreen() async {
    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => InputScreen(
          repository: widget.repository,
          aiExtractionService: widget.aiExtractionService,
        ),
      ),
    );

    if (saved == true) {
      if (!mounted) {
        return;
      }
      await _loadRecentItems();
    }
  }

  Future<void> _openHistoryScreen() async {
    await Navigator.of(context).push(
      MaterialPageRoute(
        builder: (context) => HistoryScreen(repository: widget.repository),
      ),
    );
    if (!mounted) {
      return;
    }
    await _loadRecentItems();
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
    await _loadRecentItems();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: _loadRecentItems,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '拾光',
                          style: Theme.of(context)
                              .textTheme
                              .headlineLarge
                              ?.copyWith(
                                fontWeight: FontWeight.w800,
                                color: Colors.black87,
                              ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          'LifeBits',
                          style:
                              Theme.of(context).textTheme.titleMedium?.copyWith(
                                    color: colorScheme.primary,
                                    fontWeight: FontWeight.w700,
                                  ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          '把零散信息，整理成清晰提醒',
                          style:
                              Theme.of(context).textTheme.bodyLarge?.copyWith(
                                    color: Colors.black54,
                                  ),
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    onPressed: _openHistoryScreen,
                    tooltip: '历史记录',
                    icon: const Icon(Icons.history_outlined),
                  ),
                ],
              ),
              const SizedBox(height: 28),
              FilledButton.icon(
                onPressed: _openInputScreen,
                icon: const Icon(Icons.auto_awesome_outlined),
                label: const Text('整理一条信息'),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: Text(
                      '最近记录',
                      style: Theme.of(context).textTheme.titleLarge?.copyWith(
                            fontWeight: FontWeight.w800,
                          ),
                    ),
                  ),
                  TextButton.icon(
                    onPressed: _openHistoryScreen,
                    icon: const Icon(Icons.search_outlined),
                    label: const Text('历史记录'),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              if (_loading)
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else if (_recentItems.isEmpty)
                const EmptyState(
                  message: '暂无记录',
                  description: '试着整理一条聊天、通知或快递信息吧',
                )
              else
                for (final item in _recentItems)
                  InfoItemCard(
                    item: item,
                    onTap: () => _openDetailScreen(item),
                  ),
            ],
          ),
        ),
      ),
    );
  }
}
