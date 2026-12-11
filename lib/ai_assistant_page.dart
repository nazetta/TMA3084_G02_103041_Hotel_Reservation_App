import 'package:flutter/material.dart';

import 'ai_service.dart';

enum AiStatus { empty, loading, success, error }

class AiAssistantPage extends StatefulWidget {
  const AiAssistantPage({super.key, this.service});

  final AiService? service;

  @override
  State<AiAssistantPage> createState() => _AiAssistantPageState();
}

class _AiAssistantPageState extends State<AiAssistantPage> {
  late final AiService _service;
  final _promptController = TextEditingController();
  AiStatus _status = AiStatus.empty;
  String _answer = '';
  String _error = '';

  @override
  void initState() {
    super.initState();
    _service = widget.service ?? FirebaseAiService();
  }

  @override
  void dispose() {
    _promptController.dispose();
    super.dispose();
  }

  Future<void> _ask() async {
    final prompt = _promptController.text.trim();
    if (prompt.isEmpty) return;

    setState(() => _status = AiStatus.loading);
    try {
      final reply = await _service.ask(prompt);
      if (!mounted) return;
      setState(() {
        _answer = reply;
        _status = AiStatus.success;
      });
    } on AiException catch (e) {
      _fail(e.message);
    } catch (_) {
      _fail('Something went wrong. Please try again.');
    }
  }

  void _fail(String message) {
    if (!mounted) return;
    setState(() {
      _error = message;
      _status = AiStatus.error;
    });
  }

  Widget _buildResult() {
    return switch (_status) {
      AiStatus.empty => const Center(
        child: Text('Ask Gemini about rooms, hotels, or Kota Samarahan.'),
      ),
      AiStatus.loading => const Center(child: CircularProgressIndicator()),
      AiStatus.success => SingleChildScrollView(
        child: Card(
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: SelectableText(_answer),
          ),
        ),
      ),
      AiStatus.error => Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_error, style: const TextStyle(color: Colors.redAccent)),
            const SizedBox(height: 12),
            ElevatedButton(onPressed: _ask, child: const Text('Try again')),
          ],
        ),
      ),
    };
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Hotel AI Assistant')),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _promptController,
              decoration: const InputDecoration(
                labelText: 'Your question',
                hintText: 'e.g. Suggest a quiet room near UNIMAS',
                border: OutlineInputBorder(),
              ),
              maxLines: 2,
            ),
            const SizedBox(height: 12),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton.icon(
                onPressed: _status == AiStatus.loading ? null : _ask,
                icon: const Icon(Icons.auto_awesome),
                label: Text(
                  _status == AiStatus.loading ? 'Asking...' : 'Ask Gemini',
                ),
              ),
            ),
            const SizedBox(height: 16),
            Expanded(child: _buildResult()),
          ],
        ),
      ),
    );
  }
}
