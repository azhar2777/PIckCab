import 'package:material_ui/material_ui.dart';
import 'package:get/get_core/src/get_main.dart';
import 'package:get/get_instance/src/extension_instance.dart';
import 'package:get/get_navigation/src/extension_navigation.dart';
import 'package:get/get_state_manager/src/rx_flutter/rx_obx_widget.dart';
import 'package:pickcab_partner/chatlist/ChatListController.dart';
import 'package:pickcab_partner/chatlist/ChatListScreen.dart';
import 'package:pickcab_partner/chatlist/ConversationController.dart';
import 'package:pickcab_partner/chats/ChatScreen.dart';
import 'package:pickcab_partner/home/home_screen.dart';
import 'package:pickcab_partner/includes/header.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Conversationscreen extends StatefulWidget {
  const Conversationscreen({super.key});

  @override
  State<Conversationscreen> createState() => _ConversationscreenState();
}

class _ConversationscreenState extends State<Conversationscreen> {
  late final ConversationController controller;

  @override
  void initState() {
    super.initState();

    controller = Get.put(ConversationController());


  }



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      appBar: AppHeader(),
      body: Obx(() {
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
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          itemCount: controller.conversations.length,
          itemBuilder: (context, index) {
            final chat = controller.conversations[index];
            return _buildConversationCard(
              chat,
              onTap: () => _openConversation(chat),
            );
          },
        );
      }),
    );
  }

  Widget _buildConversationItem(
    Map<String, dynamic> chat, {
    required VoidCallback onTap,
  })
  {
    final bookingDataValue = chat['bookingData'];
    final bookingData = bookingDataValue is Map
        ? Map<String, dynamic>.from(bookingDataValue)
        : <String, dynamic>{};
    final bookingId = chat['bookingId']?.toString() ?? '';
    final from = bookingData['from']?.toString() ?? 'Location not set';
    final to = bookingData['to']?.toString() ?? 'Location not set';
    final date = bookingData['date']?.toString() ?? '';
    final time = bookingData['time']?.toString() ?? '';
    final schedule =
        [date, time].where((value) => value.isNotEmpty).join(' @ ');
    final lastMessage = chat['lastMessage']?.toString() ?? '';
    final status = bookingData['status']?.toString() ?? 'Open';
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
      child: Column(
        children: [
          
        ],
      ),
    );
  }

  Widget _buildConversationCard(
    Map<String, dynamic> chat, {
    required VoidCallback onTap,
  })
  {
    final bookingDataValue = chat['bookingData'];
    final bookingData = bookingDataValue is Map
        ? Map<String, dynamic>.from(bookingDataValue)
        : <String, dynamic>{};
    final bookingId = chat['bookingId']?.toString() ?? '';
    final from = bookingData['from']?.toString() ?? 'Location not set';
    final to = bookingData['to']?.toString() ?? 'Location not set';
    final date = bookingData['date']?.toString() ?? '';
    final time = bookingData['time']?.toString() ?? '';
    final schedule =
        [date, time].where((value) => value.isNotEmpty).join(' @ ');
    final lastMessage = chat['lastMessage']?.toString() ?? '';
    final status = bookingData['status']?.toString() ?? 'Open';
    // final unreadCount =
    //     int.tryParse(chat['unreadCount']?.toString() ?? '0') ?? 0;
    final unreadCount =
        int.tryParse(chat['unread_count']?.toString() ?? '0') ?? 0;
final driverCount =
        int.tryParse(chat['driver_count']?.toString() ?? '0') ?? 0;

final isTwoWay = bookingData['isTwoWay'] ?? false;
    String bookingUserId = bookingData['user_id']?.toString() ?? '';

    // if(controller.loggedInUserId == bookingUserId){
    //
    // }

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
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(
                    child: Text(
                      'ID: $bookingId',
                      style: const TextStyle(
                        color: Color(0xFF45434A),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  Text(
                    schedule.isEmpty ? 'Conversation' : schedule,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      color: Color(0xFF77737D),
                      fontSize: 10,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 7),
              _buildDottedRoute(from, to, isTwoWay),

              const SizedBox(height: 7),
              Text(
                lastMessage.isEmpty ? 'Start a conversation' : lastMessage,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: lastMessage.isEmpty
                      ? const Color(0xFF9A96A0)
                      : const Color(0xFF55515B),
                  fontSize: 13,
                ),
              ),
              const SizedBox(height: 7),

              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  if (unreadCount > 0)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF1E6F7),
                        borderRadius: BorderRadius.circular(20),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(
                            Icons.chat_bubble,
                            color: Color(0xFF6A1B9A),
                            size: 13,
                          ),
                          const SizedBox(width: 5),
                          Text(
                            '${unreadCount > 99 ? '99+' : unreadCount} unread',
                            style: const TextStyle(
                              color: Color(0xFF6A1B9A),
                              fontSize: 10,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (driverCount > 0 && (controller.loggedInUserId == bookingUserId))
                    ...[
                      SizedBox(width: 10,),
                      Container(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 6,
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFF1E6F7),
                          borderRadius: BorderRadius.circular(20),
                        ),

                        child: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            const Icon(
                              Icons.person,
                              color: Color(0xFF6A1B9A),
                              size: 13,
                            ),
                            const SizedBox(width: 5),
                            Text(
                              '${driverCount > 99 ? '99+' : driverCount} drivers',
                              style: const TextStyle(
                                color: Color(0xFF6A1B9A),
                                fontSize: 10,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ]

                ],
              ),


            ],
          ),
        ),
      ),
    );
  }

  void _openConversation(Map<String, dynamic> chat) async {
    final prefs = await SharedPreferences.getInstance();

    final loggedInUserId = prefs.getString('user_id') ?? '';

    final bookingId = chat['bookingId']?.toString() ?? '';
    final otherUserId = chat['otherUserId']?.toString() ?? '';
    final name = chat['name']?.toString() ?? 'User';
    final bookingDataValue = chat['bookingData'];
    final bookingData = bookingDataValue is Map
        ? Map<String, dynamic>.from(bookingDataValue)
        : <String, dynamic>{};
    final image = chat['userImage']?.toString() ?? '';
    final mobile = chat['otherUserMobile']?.toString() ?? '';

    bookingData['id'] ??= bookingId;
    bookingData['user_id'] ??= otherUserId;
    bookingData['user_name'] ??= name;
    bookingData['user_image'] ??= image;
    bookingData['user_mage'] ??= image;
    bookingData['mobile'] ??= mobile;

    // Get.to(
    //       () => ChatScreen(
    //     bookingData: bookingData,
    //     receiverId: otherUserId,
    //     receiverName: name,
    //     receiverImage: image,
    //     receiverMobile: mobile,
    //   ),
    // );

    if(bookingData['user_id'] == loggedInUserId){
      Get.to(
            () => ChatListScreen(
                chatData: chat,
                bookingId: bookingId,
            ),
      );
    }
    else{
      Get.to(
            () => ChatScreen(
          bookingData: bookingData,
          receiverId: otherUserId,
          receiverName: name,
          receiverImage: image,
          receiverMobile: mobile,
        ),
      );
    }


  }
  Widget _buildDottedRoute(String from, String to, bool isTwoWay) {
    const dotColor = Color(0xFF6A1B9A);
    const double triangleSize = 9.0;
    const double lineHeight = 1.8;

    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  from,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Container(
          width: MediaQuery.of(context).size.width * 0.4,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: [
              // Positioned(
              //   top: -22,
              //   child: Container(
              //     width: 20,
              //     height: 20,
              //     decoration: const BoxDecoration(
              //       color: dotColor,
              //       shape: BoxShape.circle,
              //     ),
              //     child: Center(
              //       child: Icon(
              //         isTwoWay ? Icons.sync_alt : Icons.arrow_forward,
              //         color: Colors.white,
              //         size: 12,
              //       ),
              //     ),
              //   ),
              // ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final available = constraints.maxWidth - (triangleSize * 1.2);
                  final dotCount = (available / 6).floor().clamp(8, 100);
                  return Padding(
                    padding: EdgeInsets.symmetric(horizontal: triangleSize),
                    child: Row(
                      children: List.generate(
                        dotCount,
                            (_) => Expanded(
                          child: Container(
                            margin: const EdgeInsets.symmetric(horizontal: 1.2),
                            height: lineHeight,
                            color: dotColor.withOpacity(0.9),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3),
                color: Colors.white,
                child: Text(
                  isTwoWay ? "Round Trip" : "One Way",
                  style: const TextStyle(
                    fontSize: 10.5,
                    fontWeight: FontWeight.w600,
                    color: Colors.black87,
                  ),
                ),
              ),
              if (isTwoWay)
                Positioned(
                  left: -1,
                  child: Triangle(
                    color: dotColor.withOpacity(0.9),
                    size: triangleSize,
                    left: true,
                  ),
                ),
              Positioned(
                right: -1,
                child: Triangle(
                  color: dotColor.withOpacity(0.9),
                  size: triangleSize,
                  left: false,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 4),
        Expanded(
          child: Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Flexible(
                child: Text(
                  to,
                  style: const TextStyle(
                      fontWeight: FontWeight.bold, fontSize: 12),
                ),
              ),
            ],
          ),
        ),
        const SizedBox(width: 8),
      ],
    );
  }
}
