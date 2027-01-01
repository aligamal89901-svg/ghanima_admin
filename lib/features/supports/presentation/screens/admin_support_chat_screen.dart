import 'dart:async';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../../../../core/services/supabase_service.dart';
import '../../../../core/theme/app_theme.dart';
import '../../data/admin_support_service.dart';
import 'admin_image_viewer_screen.dart';

class AdminSupportChatScreen extends StatefulWidget {
  final Map<String, dynamic> ticket;

  const AdminSupportChatScreen({super.key, required this.ticket});

  @override
  State<AdminSupportChatScreen> createState() => _AdminSupportChatScreenState();
}

class _AdminSupportChatScreenState extends State<AdminSupportChatScreen> {
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  List<Map<String, dynamic>> _messages = [];
  bool _loading = true;
  bool _sending = false;
  bool _uploading = false;
  String? _pendingImage;
  late bool _open;
  Timer? _poll;
  RealtimeChannel? _channel;

  @override
  void initState() {
    super.initState();
    _open = widget.ticket['status'] == 'open';
    _load();
    _poll = Timer.periodic(const Duration(seconds: 15), (_) => _load());
    _channel = SupabaseService.client
        .channel('admin_support_${widget.ticket['id']}')
        .onPostgresChanges(
          event: PostgresChangeEvent.insert,
          schema: 'public',
          table: 'support_messages',
          filter: PostgresChangeFilter(
            type: PostgresChangeFilterType.eq,
            column: 'ticket_id',
            value: widget.ticket['id'] as String,
          ),
          callback: (_) => _load(),
        )
        .subscribe();
  }

  @override
  void dispose() {
    _poll?.cancel();
    if (_channel != null) SupabaseService.client.removeChannel(_channel!);
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _load() async {
    try {
      final rows = await AdminSupportService.messages(widget.ticket['id'] as String);
      if (!mounted) return;
      setState(() {
        _messages = rows;
        _loading = false;
      });
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_scroll.hasClients) _scroll.jumpTo(_scroll.position.maxScrollExtent);
      });
    } catch (e) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<Uint8List> _resize(Uint8List bytes) async {
    final codec = await ui.instantiateImageCodec(bytes, targetWidth: 1024);
    final frame = await codec.getNextFrame();
    final data = await frame.image.toByteData(format: ui.ImageByteFormat.png);
    return data!.buffer.asUint8List();
  }

  Future<void> _attach() async {
    if (_uploading || _sending) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 80);
    if (picked == null) return;
    setState(() => _uploading = true);
    try {
      final url = await AdminSupportService.uploadImage(await _resize(await picked.readAsBytes()));
      if (!mounted) return;
      setState(() => _pendingImage = url);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل الإرفاق: $e')));
    } finally {
      if (mounted) setState(() => _uploading = false);
    }
  }

  Future<void> _send() async {
    final body = _input.text.trim();
    if (_sending) return;
    if (body.isEmpty && _pendingImage == null) return;
    setState(() => _sending = true);
    try {
      await AdminSupportService.reply(
        ticketId: widget.ticket['id'] as String,
        body: body.isEmpty ? null : body,
        imageUrl: _pendingImage,
      );
      _input.clear();
      _pendingImage = null;
      await _load();
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('فشل الإرسال: $e')));
    } finally {
      if (mounted) setState(() => _sending = false);
    }
  }

  Future<void> _toggleStatus() async {
    final next = _open ? 'resolved' : 'open';
    await AdminSupportService.setStatus(widget.ticket['id'] as String, next);
    if (!mounted) return;
    setState(() => _open = !_open);
  }

  String _time(String? iso) {
    if (iso == null) return '';
    final d = DateTime.parse(iso).toLocal();
    return '${d.hour.toString().padLeft(2, '0')}:${d.minute.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('محادثة ${widget.ticket['id']}', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 16, fontWeight: FontWeight.w700, color: AppColors.textPrimary)),
            Text(_open ? 'الحالة: مفتوحة' : 'الحالة: مغلقة', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 10.5, color: _open ? const Color(0xFFE8833A) : const Color(0xFF2E9E63))),
          ],
        ),
        actions: [
          TextButton(
            onPressed: _toggleStatus,
            child: Text(_open ? 'إغلاق المحادثة' : 'إعادة فتح', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 12, fontWeight: FontWeight.w700, color: _open ? const Color(0xFF2E9E63) : AppColors.primary)),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: _loading
                ? Center(child: CircularProgressIndicator(color: AppColors.primary))
                : ListView.builder(
                    controller: _scroll,
                    padding: const EdgeInsets.all(16),
                    itemCount: _messages.length,
                    itemBuilder: (context, index) => _bubble(_messages[index]),
                  ),
          ),
          if (_pendingImage != null)
            Container(
              margin: const EdgeInsets.fromLTRB(16, 0, 16, 6),
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.surface,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: AppColors.primary),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Image.network(_pendingImage!, width: 44, height: 44, fit: BoxFit.cover),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text('صورة مرفقة — أضف نصاً إن أردت ثم أرسل.', style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 11, color: AppColors.textSecondary)),
                  ),
                  GestureDetector(
                    onTap: () => setState(() => _pendingImage = null),
                    child: Container(
                      width: 28,
                      height: 28,
                      decoration: BoxDecoration(color: const Color(0xFFD32F2F).withValues(alpha: 0.1), shape: BoxShape.circle),
                      child: const Icon(Icons.close, size: 14, color: Color(0xFFD32F2F)),
                    ),
                  ),
                ],
              ),
            ),
          Container(
            margin: const EdgeInsets.fromLTRB(12, 6, 12, 12),
            padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
            decoration: BoxDecoration(
              color: AppColors.surface,
              borderRadius: BorderRadius.circular(26),
              border: Border.all(color: AppColors.divider),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 12, offset: const Offset(0, 4))],
            ),
            child: Row(
              children: [
                GestureDetector(
                  onTap: _attach,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(color: AppColors.background, shape: BoxShape.circle),
                    child: _uploading
                        ? const Padding(padding: EdgeInsets.all(10), child: CircularProgressIndicator(strokeWidth: 2))
                        : Icon(Icons.attach_file, size: 18, color: AppColors.primary),
                  ),
                ),
                const SizedBox(width: 4),
                Expanded(
                  child: TextField(
                    controller: _input,
                    minLines: 1,
                    maxLines: 3,
                    decoration: InputDecoration(
                      hintText: 'اكتب رد الدعم...',
                      hintStyle: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, color: AppColors.textSecondary),
                      border: InputBorder.none,
                      contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: _sending ? null : _send,
                  child: Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      gradient: LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd),
                      shape: BoxShape.circle,
                    ),
                    child: _sending
                        ? const Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white))
                        : const Icon(Icons.send, size: 17, color: Colors.white),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _bubble(Map<String, dynamic> m) {
    final isSupport = m['sender'] == 'support';
    final image = m['image_url'] as String?;
    final body = m['body'] as String?;
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: isSupport ? CrossAxisAlignment.start : CrossAxisAlignment.end,
        children: [
          Container(
            constraints: BoxConstraints(maxWidth: MediaQuery.of(context).size.width * 0.78),
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              gradient: isSupport
                  ? LinearGradient(colors: [AppColors.primary, AppColors.primaryDark], begin: AlignmentDirectional.topStart, end: AlignmentDirectional.bottomEnd)
                  : null,
              color: isSupport ? null : AppColors.surface,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(18),
                topRight: const Radius.circular(18),
                bottomLeft: Radius.circular(isSupport ? 6 : 18),
                bottomRight: Radius.circular(isSupport ? 18 : 6),
              ),
              border: isSupport ? null : Border.all(color: AppColors.divider),
              boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: 0.05), blurRadius: 10, offset: const Offset(0, 3))],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (image != null && image.isNotEmpty)
                  GestureDetector(
                    onTap: () => Navigator.of(context).push(
                      MaterialPageRoute(builder: (context) => AdminImageViewerScreen(url: image)),
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(12),
                      child: Image.network(image, width: 220, fit: BoxFit.cover),
                    ),
                  ),
                if (body != null && body.isNotEmpty)
                  Padding(
                    padding: EdgeInsets.only(top: image != null && image.isNotEmpty ? 8 : 0),
                    child: Text(
                      body,
                      style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 13, height: 1.6, color: isSupport ? Colors.white : AppColors.textPrimary),
                    ),
                  ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 6),
            child: Text(_time(m['created_at'] as String?), style: TextStyle(fontFamily: AppTextStyles.fontFamily, fontSize: 9.5, color: AppColors.textSecondary)),
          ),
        ],
      ),
    );
  }
}