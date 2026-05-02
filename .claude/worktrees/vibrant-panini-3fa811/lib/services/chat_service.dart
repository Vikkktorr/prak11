import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'encryption_service.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  static String chatIdFor(String a, String b) {
    final ids = [a, b]..sort();
    return '${ids[0]}_${ids[1]}';
  }

  Stream<QuerySnapshot> messagesStream(String otherUid) {
    final me = _auth.currentUser!.uid;
    final chatId = chatIdFor(me, otherUid);
    return _db
        .collection('chats')
        .doc(chatId)
        .collection('messages')
        .orderBy('timestamp', descending: true)
        .snapshots();
  }

  Future<void> sendMessage(String otherUid, String text) async {
    final trimmed = text.trim();
    if (trimmed.isEmpty) return;

    final me = _auth.currentUser!;
    final chatId = chatIdFor(me.uid, otherUid);
    final encrypted = EncryptionService.encryptText(trimmed);
    final now = FieldValue.serverTimestamp();

    final chatRef = _db.collection('chats').doc(chatId);
    await chatRef.set({
      'participants': [me.uid, otherUid],
      'lastMessage': encrypted,
      'lastMessageTime': now,
      'lastSenderId': me.uid,
    }, SetOptions(merge: true));

    await chatRef.collection('messages').add({
      'text': encrypted,
      'senderId': me.uid,
      'timestamp': now,
    });
  }

  Stream<DocumentSnapshot> chatMetaStream(String otherUid) {
    final me = _auth.currentUser!.uid;
    final chatId = chatIdFor(me, otherUid);
    return _db.collection('chats').doc(chatId).snapshots();
  }
}
