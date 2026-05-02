import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'auth_service.dart';
import 'chat_page.dart';
import 'services/chat_service.dart';
import 'services/encryption_service.dart';

class HomePage extends StatefulWidget {
  const HomePage({super.key});

  @override
  State<HomePage> createState() => _HomePageState();
}

class _HomePageState extends State<HomePage> {
  final _auth = AuthService();
  final _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final me = FirebaseAuth.instance.currentUser;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Чаты'),
        actions: [
          IconButton(
            icon: const Icon(Icons.logout),
            tooltip: 'Выйти',
            onPressed: () async {
              await _auth.signOut();
              if (context.mounted) {
                Navigator.pushReplacementNamed(context, '/login');
              }
            },
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            color: Colors.blue.shade50,
            child: Row(
              children: [
                const CircleAvatar(child: Icon(Icons.person)),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Вы вошли как: ${me?.email ?? '—'}',
                    style: const TextStyle(fontSize: 14),
                  ),
                ),
              ],
            ),
          ),
          Padding(
            padding: const EdgeInsets.all(12),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) =>
                  setState(() => _query = v.trim().toLowerCase()),
              decoration: InputDecoration(
                hintText: 'Поиск пользователей...',
                prefixIcon: const Icon(Icons.search),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                contentPadding:
                    const EdgeInsets.symmetric(vertical: 0, horizontal: 12),
              ),
            ),
          ),
          Expanded(
            child: StreamBuilder<QuerySnapshot>(
              stream:
                  FirebaseFirestore.instance.collection('users').snapshots(),
              builder: (context, snapshot) {
                if (snapshot.hasError) {
                  return Center(child: Text('Ошибка: ${snapshot.error}'));
                }
                if (!snapshot.hasData) {
                  return const Center(child: CircularProgressIndicator());
                }

                final users = snapshot.data!.docs.where((d) {
                  if (d.id == me?.uid) return false;
                  if (_query.isEmpty) return true;
                  final email =
                      (d.data() as Map<String, dynamic>)['email'] as String? ??
                          '';
                  return email.toLowerCase().contains(_query);
                }).toList();

                if (users.isEmpty) {
                  return const Center(
                    child: Text('Пользователи не найдены'),
                  );
                }

                return ListView.separated(
                  itemCount: users.length,
                  separatorBuilder: (_, __) =>
                      const Divider(height: 1, indent: 72),
                  itemBuilder: (context, index) {
                    final doc = users[index];
                    final data = doc.data() as Map<String, dynamic>;
                    final email = data['email'] as String? ?? '(без email)';
                    return _UserTile(
                      otherUid: doc.id,
                      email: email,
                    );
                  },
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}

class _UserTile extends StatelessWidget {
  final String otherUid;
  final String email;
  const _UserTile({required this.otherUid, required this.email});

  @override
  Widget build(BuildContext context) {
    final chat = ChatService();
    final firstChar = email.isNotEmpty ? email[0].toUpperCase() : '?';

    return StreamBuilder<DocumentSnapshot>(
      stream: chat.chatMetaStream(otherUid),
      builder: (context, snapshot) {
        String preview = 'Нажмите, чтобы написать';
        if (snapshot.hasData && snapshot.data!.exists) {
          final m = snapshot.data!.data() as Map<String, dynamic>;
          final last = m['lastMessage'] as String?;
          if (last != null && last.isNotEmpty) {
            preview = EncryptionService.decryptText(last);
          }
        }
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: Colors.blue.shade100,
            child: Text(firstChar,
                style: const TextStyle(fontWeight: FontWeight.bold)),
          ),
          title: Text(email,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          subtitle: Text(preview,
              maxLines: 1, overflow: TextOverflow.ellipsis),
          onTap: () {
            Navigator.push(
              context,
              MaterialPageRoute(
                builder: (_) => ChatPage(
                  otherUid: otherUid,
                  otherEmail: email,
                ),
              ),
            );
          },
        );
      },
    );
  }
}
