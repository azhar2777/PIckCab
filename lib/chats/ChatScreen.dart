import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:pickcab_partner/chats/ChatController.dart';
import 'package:pickcab_partner/const/const.dart';
import 'package:pickcab_partner/home/home_screen.dart';
import 'package:pickcab_partner/includes/header.dart';
import 'dart:math' as math;
import '../utils/ChatUtil.dart';

class ChatScreen extends StatefulWidget {
  final Map<String, dynamic> bookingData;
  final String receiverId;
  final String receiverMobile;
  final String receiverName;
  final String receiverImage;

  const ChatScreen({
    super.key,
    required this.bookingData,
    required this.receiverId,
    required this.receiverMobile,
    required this.receiverName,
    required this.receiverImage,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  // Use Get.find() if controller is initialized elsewhere,
  // or put it securely with a unique tag if necessary.
  late final ChatScreenController controller;

  @override
  void initState() {
    super.initState();
    // controller = Get.put(ChatScreenController(), tag: widget.tripId);
    controller = Get.put(
      ChatScreenController(
        bookingData: widget.bookingData,
        receiverId: widget.receiverId,
        receiverName: widget.receiverName,
        receiverImage: widget.receiverImage,
        receiverMobile: widget.receiverMobile,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // appBar: const AppHeader(),
      backgroundColor: const Color(0xFFF8F9FA), // Soft background for contrast
      body: SafeArea(
        child: Column(
          children: [
            // Chat Message List
            Obx(() => Container(
                  decoration: BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      bottom: BorderSide(
                          width: 1, color: Colors.black.withOpacity(0.1)),
                    ),
                    // boxShadow: [
                    //   BoxShadow(
                    //     color: Colors.black.withOpacity(0.1),
                    //     blurRadius: 12,
                    //     offset: const Offset(0, 5),
                    //   ),
                    // ],
                  ),
                  padding: const EdgeInsets.symmetric(
                    horizontal: 12.0,
                    vertical: 4,
                  ),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: controller.openFeedback,
                        child: Container(
                          width: 54,
                          height: 54,
                          padding: const EdgeInsets.all(2),
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xFF6A1B9A),
                          ),
                          child: ClipOval(
                            child: (widget.receiverImage
                                    .toString()
                                    .trim()
                                    .isEmpty)
                                ? _userPlaceholder()
                                : Image.network(
                                    widget.receiverImage.contains("https")
                                        ? widget.receiverImage
                                        : '$imageurl/${widget.receiverImage}',
                                    width: 50,
                                    height: 50,
                                    fit: BoxFit.cover,
                                    cacheWidth: 200,
                                    cacheHeight: 200,
                                    errorBuilder: (context, error, stackTrace) {
                                      return _userPlaceholder();
                                    },
                                  ),
                          ),
                        ),
                      ),
                      SizedBox(
                        width: 10,
                      ),
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.bookingData['user_name'] ??
                                widget.bookingData['mobile'] ??
                                'PickCab user',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 16,
                            ),
                          ),
                          Text(
                            controller.receiverCity.value.isNotEmpty
                                ? controller.receiverCity.value
                                : '',
                            style: const TextStyle(fontSize: 12),
                          ),
                        ],
                      ),
                    ],
                  ),
                )),
            // Assign Booking Card
            Obx(
              () => controller.isBookingOwner.value
                  ? _buildAssignBookingCard(
                      onAssign: () {
                        controller.assignBooking();
                      },
                    )
                  : Container(),
            ),
            Expanded(
              child: Obx(() {
                if (controller.isLoadingMessages.value) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: Color(0xFF6A1B9A),
                    ),
                  );
                }

                if (controller.messageError.value.isNotEmpty) {
                  return Center(
                    child: Text(controller.messageError.value),
                  );
                }

                if (controller.messages.isEmpty) {
                  return const Center(
                    child: Text('Start your conversation'),
                  );
                }

                return ListView.builder(
                  reverse: true,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 12,
                  ),
                  itemCount: controller.messages.length,
                  itemBuilder: (context, index) {
                    final message = controller.messages[index];

                    final senderId = message['senderId']?.toString() ?? '';

                    final isMe = senderId == controller.loggedInuserid.value;

                    final messageBody = message['message']?.toString() ?? '';

                    final timestamp = message['timestamp']?.toString() ?? '';

                    return _buildMessageBubble(
                      message: messageBody,
                      time: timestamp.isNotEmpty
                          ? ChatUtil.getMessageDate(
                              timestamp,
                              timeOnly: true,
                            )
                          : '',
                      isMe: isMe,
                    );
                  },
                );
              }),
            ),

            // Modern Chat Input Bar
            _buildChatInput(onSend: controller.createChatMessage),

            // Container(
            //   padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            //   decoration: BoxDecoration(
            //     color: Colors.white,
            //     boxShadow: [
            //       BoxShadow(
            //         color: Colors.black.withOpacity(0.05),
            //         offset: const Offset(0, -2),
            //         blurRadius: 8,
            //       ),
            //     ],
            //   ),
            //   child: Row(
            //     crossAxisAlignment: CrossAxisAlignment.end,
            //     children: [
            //       Expanded(
            //         child: TextField(
            //           controller: controller.inputController,
            //           maxLines: 4,
            //           minLines: 1,
            //           textCapitalization: TextCapitalization.sentences,
            //           decoration: InputDecoration(
            //             hintText: "Type a message...",
            //             hintStyle: TextStyle(color: Colors.grey.shade400),
            //             filled: true,
            //             fillColor: const Color(0xFFF1F3F5),
            //             contentPadding: const EdgeInsets.symmetric(
            //               horizontal: 16,
            //               vertical: 10,
            //             ),
            //             border: OutlineInputBorder(
            //               borderRadius: BorderRadius.circular(24),
            //               borderSide: BorderSide.none,
            //             ),
            //             focusedBorder: OutlineInputBorder(
            //               borderRadius: BorderRadius.circular(24),
            //               borderSide: const BorderSide(
            //                 color: Color(0xFF8E24AA),
            //                 width: 1,
            //               ),
            //             ),
            //           ),
            //         ),
            //       ),
            //       const SizedBox(width: 8),
            //       // Send Button with Splash effect & Material design
            //       Material(
            //         color: const Color(0xFF6A1B9A),
            //         borderRadius: BorderRadius.circular(24),
            //         child: InkWell(
            //           borderRadius: BorderRadius.circular(24),
            //           onTap: () {
            //             controller.createChatMessage();
            //           },
            //           child: const Padding(
            //             padding: EdgeInsets.all(12.0),
            //             child: Icon(
            //               Icons.send_rounded,
            //               size: 20,
            //               color: Colors.white,
            //             ),
            //           ),
            //         ),
            //       ),
            //     ],
            //   ),
            // ),
          ],
        ),
      ),
    );
  }

  Widget _userPlaceholder() {
    return Container(
      width: 50,
      height: 50,
      decoration: BoxDecoration(
        color: Colors.grey.withOpacity(0.3),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Center(
        child: Image.asset(
          "assets/images/ic_user_avatar.png",
          fit: BoxFit.contain,
          width: 30,
          height: 30,
        ),
      ),
    );
  }

  Widget _buildMessageBubble({
    required String message,
    required String time,
    required bool isMe,
  }) {
    const primaryColor = Color(0xFF6A1B9A);

    return Padding(
      padding: const EdgeInsets.symmetric(
        horizontal: 10,
        vertical: 3,
      ),
      child: Align(
        alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.78,
          ),
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 10, 6),
            decoration: BoxDecoration(
              color: isMe ? const Color(0xFFEDE1F4) : Colors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(14),
                topRight: const Radius.circular(14),
                bottomLeft: Radius.circular(isMe ? 14 : 3),
                bottomRight: Radius.circular(isMe ? 3 : 14),
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.04),
                  blurRadius: 3,
                  offset: const Offset(0, 1),
                ),
              ],
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    message,
                    style: const TextStyle(
                      color: Color(0xFF252525),
                      fontSize: 15,
                      height: 1.35,
                    ),
                  ),
                ),
                const SizedBox(height: 3),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      time,
                      style: TextStyle(
                        color: Colors.grey.shade600,
                        fontSize: 10,
                      ),
                    ),
                    if (isMe) ...[
                      const SizedBox(width: 4),
                      const Icon(
                        Icons.done_all,
                        size: 15,
                        color: primaryColor,
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildChatInput({
    required VoidCallback onSend,
  }) {
    final booking = widget.bookingData;
    final assignedTo = booking['book_by_name']?.toString() ?? 'N/A';
    // final int bookById = int.tryParse(booking['book_by_id']?.toString() ?? '') ?? 0;
    final bool isBooked = booking.containsKey('book_by_id') &&
        (int.tryParse(booking['book_by_id']?.toString() ?? '') ?? 0) > 0;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            offset: const Offset(0, -2),
            blurRadius: 8,
          ),
        ],
      ),
      child: isBooked
          ? Column(
              children: [
                Text(
                  'Booking assigned',
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 16,
                  ),
                ),
                Text(
                  'This Booking has been assigned to $assignedTo',
                  style: const TextStyle(
                    fontWeight: FontWeight.normal,
                    fontSize: 12,
                  ),
                ),
              ],
            )
          : Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: [
                Expanded(
                  child: TextField(
                    controller: controller.inputController,
                    maxLines: 4,
                    minLines: 1,
                    textCapitalization: TextCapitalization.sentences,
                    decoration: InputDecoration(
                      hintText: "Type a message...",
                      hintStyle: TextStyle(color: Colors.grey.shade400),
                      filled: true,
                      fillColor: const Color(0xFFF1F3F5),
                      contentPadding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: BorderSide.none,
                      ),
                      focusedBorder: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(24),
                        borderSide: const BorderSide(
                          color: Color(0xFF8E24AA),
                          width: 1,
                        ),
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                // Send Button with Splash effect & Material design
                Material(
                  color: const Color(0xFF6A1B9A),
                  borderRadius: BorderRadius.circular(24),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(24),
                    onTap: () {
                      onSend(); // Added () so the function executes on tap
                    },
                    child: Padding(
                      padding: const EdgeInsets.all(12.0),
                      child: Transform.rotate(
                        angle: -math.pi /
                            4, // -45 degrees (tilts upward-right; use math.pi / 4 for +45)
                        child: const Icon(
                          Icons.send,
                          size: 20,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ),
                ),
              ],
            ),
    );
  }

  Widget _buildAssignBookingCard({
    required VoidCallback onAssign,
  }) {
    final booking = widget.bookingData;

    const primaryColor = Color(0xFF6A1B9A);

    String getValue(List<String> keys, [String fallback = '-']) {
      for (final key in keys) {
        final value = booking[key]?.toString().trim() ?? '';
        if (value.isNotEmpty && value != 'null') {
          return value;
        }
      }
      return fallback;
    }

    // final bookingId = getValue(['id', 'booking_id']);
    // final status = getValue(['status'], 'Open');
    // final pickupDate = getValue(['pickup_date']);
    // final pickupTime = getValue(['pickup_time']);
    final bookingId = booking['id'];
    final from = booking['from']?.toString() ?? 'Location not set';
    final to = booking['to']?.toString() ?? 'Location not set';
    final date = booking['date']?.toString() ?? '';
    final time = booking['time']?.toString() ?? '';
    final isTwoWay = booking['isTwoWay'] ?? false;
    final int bookById =
        int.tryParse(booking['book_by_id']?.toString() ?? '') ?? 0;
    final bool isBooked = booking.containsKey('book_by_id') &&
        (int.tryParse(booking['book_by_id']?.toString() ?? '') ?? 0) > 0;

    return Container(
      margin: const EdgeInsets.fromLTRB(12, 10, 12, 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.07),
            blurRadius: 10,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // Always visible header
          InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              setState(() {
                controller.isBookingExpanded.value =
                    !controller.isBookingExpanded.value;
              });
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 14,
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.confirmation_number_outlined,
                    color: primaryColor,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Booking #$bookingId',
                          style: const TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                          ),
                        ),
                        const SizedBox(height: 3),
                        Text(
                          '$from → $to',
                          style: TextStyle(
                            fontSize: 12,
                            color: Colors.grey.shade600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 9,
                      vertical: 4,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.green.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Text(
                      'status',
                      style: const TextStyle(
                        color: Colors.green,
                        fontSize: 11,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(width: 8),
                  AnimatedRotation(
                    turns: controller.isBookingExpanded.value ? 0.5 : 0,
                    duration: const Duration(milliseconds: 250),
                    child: const Icon(
                      Icons.keyboard_arrow_down,
                      color: primaryColor,
                      size: 26,
                    ),
                  ),
                ],
              ),
            ),
          ),

          /*// Expandable booking details
          AnimatedSize(
            duration: const Duration(milliseconds: 300),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: controller.isBookingExpanded.value
                ? Column(
                    children: [
                      Divider(
                        height: 1,
                        color: Colors.grey.shade200,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: Column(
                          children: [
                            // Date and time
                            Row(
                              children: [
                                const Icon(
                                  Icons.calendar_month,
                                  color: primaryColor,
                                  size: 18,
                                ),
                                const SizedBox(width: 8),
                                Text(
                                  '$date @ $time',
                                  style: const TextStyle(
                                    fontSize: 14,
                                    fontWeight: FontWeight.w500,
                                  ),
                                ),
                              ],
                            ),

                            const SizedBox(height: 20),

                            _buildDottedRoute(from, to, isTwoWay),

                            const SizedBox(height: 20),

                            // Assign button
                            SizedBox(
                              width: double.infinity,
                              height: 50,
                              child: ElevatedButton(
                                onPressed: onAssign,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: primaryColor,
                                  foregroundColor: Colors.white,
                                  elevation: 0,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  isBooked ?  'Assigned': 'Assign Booking $isBooked ${booking['book_by_id']}',
                                  style: const TextStyle(
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  )
                : const SizedBox(width: double.infinity),
          ),*/

          // From right
          AnimatedSize(
            duration: const Duration(milliseconds: 350),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: controller.isBookingExpanded.value
                ? ClipRect(
                    child: TweenAnimationBuilder<Offset>(
                      tween: Tween<Offset>(
                        begin: const Offset(1, 0),
                        end: Offset.zero,
                      ),
                      duration: const Duration(milliseconds: 350),
                      curve: Curves.easeOutCubic,
                      builder: (context, offset, child) {
                        return FractionalTranslation(
                          translation: offset,
                          child: child,
                        );
                      },
                      child: Column(
                        children: [
                          Divider(
                            height: 1,
                            color: Colors.grey.shade200,
                          ),
                          Padding(
                            padding: const EdgeInsets.all(16),
                            child: Column(
                              children: [
                                Row(
                                  children: [
                                    const Icon(
                                      Icons.calendar_month,
                                      color: primaryColor,
                                      size: 18,
                                    ),
                                    const SizedBox(width: 8),
                                    Text(
                                      '$date @ $time',
                                      style: const TextStyle(
                                        fontSize: 14,
                                        fontWeight: FontWeight.w500,
                                      ),
                                    ),
                                  ],
                                ),
                                const SizedBox(height: 20),
                                _buildDottedRoute(from, to, isTwoWay),
                                const SizedBox(height: 20),
                                SizedBox(
                                  width: double.infinity,
                                  height: 50,
                                  child: ElevatedButton(
                                    onPressed: onAssign,
                                    style: ElevatedButton.styleFrom(
                                      backgroundColor: primaryColor,
                                      foregroundColor: Colors.white,
                                      elevation: 0,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(12),
                                      ),
                                    ),
                                    child: Text(
                                      isBooked ? 'Assigned' : 'Assign Booking',
                                      style: const TextStyle(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                    ),
                  )
                : const SizedBox(width: double.infinity),
          ),

          // Bottom expand/collapse indicator
          InkWell(
            borderRadius: const BorderRadius.vertical(
              bottom: Radius.circular(16),
            ),
            onTap: () {
              setState(() {
                controller.isBookingExpanded.value =
                    !controller.isBookingExpanded.value;
              });
            },
            child: Container(
              width: double.infinity,
              height: 30,
              decoration: BoxDecoration(
                color: primaryColor.withOpacity(0.08),
                borderRadius: const BorderRadius.vertical(
                  bottom: Radius.circular(16),
                ),
              ),
              child: Icon(
                controller.isBookingExpanded.value
                    ? Icons.keyboard_arrow_up
                    : Icons.keyboard_arrow_down,
                color: primaryColor,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _bookingInfoBox({
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 5,
        vertical: 12,
      ),
      decoration: BoxDecoration(
        color: const Color(0xFFF5F1F8),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            title,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 11,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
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
