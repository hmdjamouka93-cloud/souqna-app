import 'package:flutter/material.dart';
import '../services/language_service.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../main.dart';
import '../services/auth_service.dart';
import '../services/chat_service.dart';
import 'chat_room_screen.dart';

class ChatsListScreen extends StatefulWidget {
  final bool isAdminView;
  const ChatsListScreen({super.key, this.isAdminView = false});

  @override
  State<ChatsListScreen> createState() => _ChatsListScreenState();
}

class _ChatsListScreenState extends State<ChatsListScreen> {
  final TextEditingController _searchCtrl = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final currentUserId = AuthService.currentUser?.uid;

    return Directionality(
      textDirection: LanguageService.currentLocale.value.languageCode == 'ar' ? TextDirection.rtl : TextDirection.ltr,
      child: Scaffold(
        appBar: AppBar(
          elevation: 0,
          centerTitle: true,
          leading: IconButton(
            icon: Icon(Icons.arrow_back_ios_new, color: AppColors.textPrimary, size: 20),
            onPressed: () => Navigator.pop(context),
          ),
          title: Text(
            LanguageService.tr('الرسائل'),
            style: TextStyle(color: AppColors.textPrimary, fontSize: 18, fontWeight: FontWeight.bold),
          ),
        ),
        body: Column(
          children: [
            if (widget.isAdminView)
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 4),
                child: TextField(
                  controller: _searchCtrl,
                  onChanged: (v) => setState(() => _query = v.trim().toLowerCase()),
                  style: TextStyle(color: AppColors.textPrimary),
                  decoration: InputDecoration(
                    hintText: LanguageService.trCategory('بحث بالاسم أو الرسالة...'),
                    hintStyle: TextStyle(color: AppColors.textSecondary),
                    prefixIcon: Icon(Icons.search, color: AppColors.textSecondary),
                    suffixIcon: _query.isNotEmpty
                        ? IconButton(
                            icon: Icon(Icons.clear, color: AppColors.textSecondary),
                            onPressed: () {
                              _searchCtrl.clear();
                              setState(() => _query = '');
                            },
                          )
                        : null,
                    filled: true,
                    fillColor: AppColors.card,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(12),
                      borderSide: BorderSide.none,
                    ),
                  ),
                ),
              ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: widget.isAdminView ? ChatService.getAllChatsStream() : ChatService.getMyChatsStream(),
                builder: (context, snapshot) {
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator(color: AppColors.accent));
                  }

                  if (snapshot.hasError) {
                    return Center(
                      child: Text(LanguageService.trCategory('حدث خطأ أثناء تحميل الرسائل'),
                          style: TextStyle(color: AppColors.textSecondary)),
                    );
                  }

                  if (!snapshot.hasData || snapshot.data!.docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.chat_bubble_outline, size: 60, color: AppColors.textSecondary),
                          SizedBox(height: 16),
                          Text(LanguageService.trCategory('لا توجد رسائل بعد'),
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 16)),
                        ],
                      ),
                    );
                  }

                  final chats = List<QueryDocumentSnapshot>.from(snapshot.data!.docs);

                  chats.sort((a, b) {
                    final aData = a.data() as Map<String, dynamic>;
                    final bData = b.data() as Map<String, dynamic>;
                    final aTime = aData['lastMessageTime'] as Timestamp?;
                    final bTime = bData['lastMessageTime'] as Timestamp?;
                    if (aTime == null && bTime == null) return 0;
                    if (aTime == null) return 1;
                    if (bTime == null) return -1;
                    return bTime.compareTo(aTime);
                  });

                  // فلترة حسب البحث
                  final filtered = _query.isEmpty
                      ? chats
                      : chats.where((doc) {
                          final d = doc.data() as Map<String, dynamic>;
                          final participants = List<String>.from(d['participants'] ?? []);
                          final usersMap = d['users'] as Map<String, dynamic>? ?? {};
                          final names = participants.map((id) {
                            final u = usersMap[id] as Map<String, dynamic>? ?? {};
                            return (u['name'] ?? '').toString().toLowerCase();
                          }).join(' ');
                          final lastMsg = (d['lastMessage'] ?? '').toString().toLowerCase();
                          return names.contains(_query) || lastMsg.contains(_query);
                        }).toList();

                  if (filtered.isEmpty) {
                    return Center(
                      child: Text(LanguageService.trCategory('لا توجد نتائج'),
                          style: TextStyle(color: AppColors.textSecondary)),
                    );
                  }

                  return ListView.builder(
                    padding: const EdgeInsets.all(8),
                    itemCount: filtered.length,
                    itemBuilder: (context, i) {
                      final chatData = filtered[i].data() as Map<String, dynamic>;
                      final chatId = filtered[i].id;

                      final participants = List<String>.from(chatData['participants'] ?? []);
                      final otherUserId = participants.firstWhere((id) => id != currentUserId, orElse: () => '');

                      final usersMap = chatData['users'] as Map<String, dynamic>? ?? {};
                      final otherUserData = usersMap[otherUserId] as Map<String, dynamic>? ?? {};

                      final otherName = (otherUserData['name'] ?? LanguageService.trCategory('مستخدم')).toString();
                      final otherAvatar = (otherUserData['avatar'] ?? '').toString();
                      final lastMessage = (chatData['lastMessage'] ?? '').toString();

                      return ListTile(
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        leading: CircleAvatar(
                          radius: 26,
                          backgroundColor: AppColors.card,
                          backgroundImage: otherAvatar.isNotEmpty ? NetworkImage(otherAvatar) : null,
                          child: otherAvatar.isEmpty
                              ? const Icon(Icons.person, color: AppColors.accent, size: 30)
                              : null,
                        ),
                        title: Text(
                          otherName,
                          style: TextStyle(color: AppColors.textPrimary, fontWeight: FontWeight.bold, fontSize: 15),
                        ),
                        subtitle: Padding(
                          padding: const EdgeInsets.only(top: 4),
                          child: Text(LanguageService.trCategory(lastMessage),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(color: AppColors.textSecondary, fontSize: 13)),
                        ),
                        trailing: Icon(Icons.arrow_forward_ios, color: AppColors.textSecondary.withValues(alpha: 0.24), size: 14),
                        onTap: () {
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (_) => ChatRoomScreen(
                                chatId: chatId,
                                otherUserName: otherName,
                                otherUserAvatar: otherAvatar,
                              ),
                            ),
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
