import 'package:cached_network_image/cached_network_image.dart';
import 'package:material_ui/material_ui.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:pickcab_partner/chatlist/ChatListController.dart';
import 'package:pickcab_partner/chats/ChatScreen.dart';
import 'package:pickcab_partner/includes/header.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ChatListScreen extends StatefulWidget {
  final String bookingId;
  final Map<String, dynamic> chatData;

  const ChatListScreen({super.key, required this.bookingId, required this.chatData});

  @override
  State<ChatListScreen> createState() => _ChatListScreenState();
}

class _ChatListScreenState extends State<ChatListScreen> {
  late final ChatListController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.put(ChatListController(bookingId: widget.bookingId));

    controller.getChatList();
  }

  void _openChat(Map<String, dynamic> chatListItem) {
    final chat = widget.chatData;
    final bookingDataValue = chat['bookingData'];
    final bookingData = bookingDataValue is Map
        ? Map<String, dynamic>.from(bookingDataValue)
        : <String, dynamic>{};

    // print("_openChat");
    // print(bookingData);
    Get.to(
          () => ChatScreen(
        bookingData: bookingData,
        receiverId: chatListItem['otherUserId'],
        receiverName: chatListItem['otherUserName'],
        receiverImage: chatListItem['otherUserImage'],
        receiverMobile: chatListItem['otherUserMobile'] ,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppHeader(),
      body: Obx(
        () {
          if (controller.isLoading.value) {
            return const Center(
              child: CircularProgressIndicator(
                color: Color(0xFF6A1B9A),
              ),
            );
          }

          if (controller.errorMessage.value.isNotEmpty) {
            return Center(
              child: Text(controller.errorMessage.value),
            );
          }

          if (controller.conversations.isEmpty) {
            return const Center(
              child: Text('No conversations yet'),
            );
          }

          return ListView.builder(
            padding: EdgeInsets.symmetric(
              horizontal: 6,
            ),
            itemCount: controller.conversations.length,
            itemBuilder: (context, index) {
              final item = controller.conversations[index];

              return buildChatListItem(
                item,
                onTap: () => _openChat(item),
              );
            },
          );
        },
      ),
    );
  }

  Widget buildChatListItem(
    Map<String, dynamic> chat, {
    required VoidCallback onTap,
  }) {
    final unreadCount =
        int.tryParse(chat['unreadCount']?.toString() ?? '0') ?? 0;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFE8E5EC)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.06),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _userPlaceholder(chat['otherUserImage']),
              SizedBox(width: 9,),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      chat['otherUserName'],
                      style: const TextStyle(
                        color: Color(0xFF45434A),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    SizedBox(
                      height: 6,
                    ),
                    Text(
                      chat['lastMessage'],
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: const Color(0xFF55515B),
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              if(unreadCount > 0)
                ...[
                  SizedBox(width: 9,),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFF1E6F7),
                      borderRadius: BorderRadius.circular(100),
                    ),
                    child: Text(
                      '${unreadCount > 99 ? '99+' : unreadCount}',
                      style: const TextStyle(
                        color: Color(0xFF6A1B9A),
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ]

            ],
          ),
        ),
      ),
    );
  }

  Widget _userPlaceholder(String imageUrl) {
    return Container(
      height: 40,
      width: 40,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(
          color: Colors.white,
          width: 2,
        ),
      ),
      child: ClipOval(
        child: CachedNetworkImage(
          imageUrl: imageUrl,
          fit: BoxFit.cover,
          placeholder: (context, url) => Container(
            color: Colors.grey.shade200,
            child: const Icon(
              Icons.person,
              color: Colors.grey,
              size: 24,
            ),
          ),
          errorWidget: (context, url, error) => Center(
            child: Image.asset(
              "assets/images/ic_user_avatar.png",
              fit: BoxFit.contain,
              width: 30,
              height: 30,
            ),
          ),
        ),
      ),
    );
  }
}
