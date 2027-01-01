import 'dart:typed_data';

import 'package:supabase_flutter/supabase_flutter.dart' show FileOptions;
import '../../../core/services/supabase_service.dart';
import '../../../core/branch_filter.dart';

class AdminSupportService {
  static Future<List<Map<String, dynamic>>> tickets() async {
    final response = await SupabaseService.client
        .from('support_tickets')
        .select()
        .or(BranchFilter.branchOrNull)
        .order('updated_at', ascending: false);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<List<Map<String, dynamic>>> messages(String ticketId) async {
    final response = await SupabaseService.client
        .from('support_messages')
        .select()
        .eq('ticket_id', ticketId)
        .order('created_at', ascending: true);
    return List<Map<String, dynamic>>.from(response);
  }

  static Future<void> reply({
    required String ticketId,
    String? body,
    String? imageUrl,
  }) async {
    await SupabaseService.client.from('support_messages').insert({
      'ticket_id': ticketId,
      'sender': 'support',
      'body': body,
      'image_url': imageUrl,
      'branch_id': BranchFilter.selectedId,
    });
    await SupabaseService.client
        .from('support_tickets')
        .update({'updated_at': DateTime.now().toIso8601String()}).eq('id', ticketId);
  }

  static Future<void> setStatus(String ticketId, String status) async {
    await SupabaseService.client
        .from('support_tickets')
        .update({'status': status, 'updated_at': DateTime.now().toIso8601String()}).eq('id', ticketId);
  }

  static Future<String> uploadImage(Uint8List bytes) async {
    final path = 'support/reply_${DateTime.now().millisecondsSinceEpoch}.png';
    await SupabaseService.client.storage.from('store-images').uploadBinary(
      path,
      bytes,
      fileOptions: const FileOptions(contentType: 'image/png', upsert: true),
    );
    return SupabaseService.client.storage.from('store-images').getPublicUrl(path);
  }
}