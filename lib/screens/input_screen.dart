import 'package:flutter/material.dart';

import '../repositories/info_item_repository.dart';
import '../services/ai_extraction_service.dart';
import '../services/notification_service.dart';
import 'item_editor_screen.dart';

class InputScreen extends StatefulWidget {
  const InputScreen({
    required this.repository,
    required this.aiExtractionService,
    required this.notificationService,
    super.key,
  });

  final InfoItemRepository repository;
  final AiExtractionService aiExtractionService;
  final NotificationService notificationService;

  @override
  State<InputScreen> createState() => _InputScreenState();
}

class _InputScreenState extends State<InputScreen> {
  final _rawTextController = TextEditingController();
  bool _extracting = false;

  @override
  void dispose() {
    _rawTextController.dispose();
    super.dispose();
  }

  Future<void> _extract() async {
    final rawText = _rawTextController.text.trim();
    if (rawText.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('请先输入或粘贴一段信息')),
      );
      return;
    }

    setState(() {
      _extracting = true;
    });

    final extractedInfo = await widget.aiExtractionService.extract(rawText);

    if (!mounted) {
      return;
    }

    setState(() {
      _extracting = false;
    });

    final saved = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (context) => ItemEditorScreen(
          rawText: rawText,
          extractedInfo: extractedInfo,
          repository: widget.repository,
          notificationService: widget.notificationService,
        ),
      ),
    );

    if (!mounted) {
      return;
    }

    if (saved == true) {
      Navigator.of(context).pop(true);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('整理一条信息')),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 28),
          children: [
            Text(
              '粘贴聊天、通知、快递、会议或账单信息',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    fontWeight: FontWeight.w700,
                  ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _rawTextController,
              minLines: 8,
              maxLines: 14,
              textInputAction: TextInputAction.newline,
              decoration: const InputDecoration(
                hintText: '例如：明天下午三点在图书馆二层开组会，记得带电脑',
                alignLabelWithHint: true,
                labelText: '原始信息',
              ),
            ),
            const SizedBox(height: 20),
            FilledButton.icon(
              onPressed: _extracting ? null : _extract,
              icon: _extracting
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.auto_fix_high_outlined),
              label: Text(_extracting ? '正在整理' : '开始整理'),
            ),
          ],
        ),
      ),
    );
  }
}
