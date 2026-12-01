// Logika murni (tanpa import Flutter/SDK) supaya bisa dites dengan `dart run`.

/// `payload.type` system event yang dikirim qismo-api saat room di-resolve
/// (agent, admin, supervisor, maupun bulk resolve).
const resolveConversationPayloadType = 'resolve_conversation';

/// Apakah pesan ini system event "room di-resolve".
///
/// Utamanya dari `payload['type'] == 'resolve_conversation'`. Fallback ke teks
/// ("... marked as resolved by ...", sama seperti widget Android) hanya untuk
/// system event, yaitu pesan custom dari user System, supaya pesan agent/bot
/// yang kebetulan menyebut "as resolved" tidak ikut terdeteksi.
bool isResolveSystemEvent({
  required bool isCustom,
  required String text,
  required String senderName,
  required Map<String, dynamic>? payload,
}) {
  if (!isCustom) return false;
  if (payload?['type'] == resolveConversationPayloadType) return true;
  // qiscus-sdk-api membungkus payload qismo-api: system event sampai ke
  // client sebagai `{type: "custom", ..., payload: {type: ...}}`.
  var inner = payload?['payload'];
  if (inner is Map && inner['type'] == resolveConversationPayloadType) {
    return true;
  }

  var isSystem = senderName.toLowerCase() == 'system';
  return isSystem && text.toLowerCase().contains('as resolved');
}

/// `is_sessional` dari `data` respons initiate_chat.
///
/// qismo-api mengirimnya di `data.is_sessional`, bukan di
/// `data.customer_room` (`widget_view.ex`, `init_chat.json`).
/// `customer_room.is_sessional` tetap dibaca sebagai fallback.
bool readIsSessional(Map<String, dynamic> data) {
  var value = data['is_sessional'];
  if (value is bool) return value;

  var room = data['customer_room'];
  if (room is Map && room['is_sessional'] is bool) {
    return room['is_sessional'] as bool;
  }
  return false;
}

/// Apakah widget harus menandai room aktif sebagai resolved.
///
/// Hanya untuk app sessional: di app non-sessional, pesan berikutnya memang
/// membuka ulang room yang sama, jadi input tetap tampil (sama seperti widget
/// Android).
bool shouldMarkRoomResolved({
  required bool isResolveEvent,
  required bool isSessional,
  required int messageRoomId,
  required int? activeRoomId,
}) {
  return isResolveEvent &&
      isSessional &&
      activeRoomId != null &&
      messageRoomId == activeRoomId;
}

/// Apakah form pesan (`QChatForm`) diganti panel "Start New Chat".
///
/// Hanya untuk room resolved di app sessional: customer harus memulai sesi
/// baru lewat initiateChat(). Di app non-sessional, initiate_chat memang
/// mengembalikan room lama yang resolved (`is_resolved: true`) dan pesan
/// berikutnya membuka ulang room itu, jadi form tetap tampil.
bool shouldHideChatForm({
  required bool isResolved,
  required bool isSessional,
}) {
  return isResolved && isSessional;
}
