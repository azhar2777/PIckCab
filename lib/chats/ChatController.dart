import 'dart:async';
import 'dart:convert';

import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:pickcab_partner/const/custom_notification.dart';
import 'package:pickcab_partner/model/ChatMessage.dart';
import 'package:pickcab_partner/ratings_feedback/RatingFeedback.dart';
import 'package:pickcab_partner/utils/ChatUtil.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

import '../const/const.dart';
import '../utils/firebase_util.dart';
import 'package:firebase_database/firebase_database.dart';

class ChatScreenController extends GetxController {
  static ChatScreenController get to => Get.find();
  final Map<String, dynamic> bookingData;
  String receiverId;
  String receiverName;
  String receiverImage;
  String receiverMobile;

  final inputController = TextEditingController();
  var loggedInuserid = ''.obs;
  var loggedInuserName = ''.obs;
  var loggedInuserMobile = ''.obs;
  var loggedInuserImage = ''.obs;
  final Rxn<DatabaseReference> refMessage = Rxn<DatabaseReference>();
  // final Rxn<DatabaseReference> refReceiverBookingMessage = Rxn<DatabaseReference>();

  final RxList<Map<String, dynamic>> messages = <Map<String, dynamic>>[].obs;

  final RxBool isLoadingMessages = true.obs;
  final RxString messageError = ''.obs;

  StreamSubscription<DatabaseEvent>? _messagesSubscription;

  final RxBool isBookingExpanded = false.obs;
  final RxBool isOtherUserOnline = false.obs;
  final RxInt otherUserLastSeen = 0.obs;
  final RxBool isBookingOwner = false.obs;
  final RxBool isSubmitting = false.obs;
  final RxBool isConversationStarted = false.obs;
  final RxString receiverCity = ''.obs;
  final RxString receiverImageUrl = ''.obs;

  // Receiver vars

  StreamSubscription<DatabaseEvent>? _presenceSubscription;

  ChatScreenController(
      {required this.bookingData,
      required this.receiverId,
      required this.receiverName,
      required this.receiverImage,
      required this.receiverMobile});

  @override
  void onInit() {
    getChats();
    super.onInit();
  }


  Future<void> fetchOthersProfile(String userId) async {
    try {


      final url = Uri.parse("$appurl/user_details?user_id=$userId");
      final response = await http.get(url);

      if (response.statusCode == 200) {
        final jsonData = jsonDecode(response.body);

        if (jsonData["status"] == true) {
          final data = jsonData["user_data"];
          final newUserImage = data["user_image"] != null &&
              data["user_image"].toString().isNotEmpty
              ? "$imageurl/${data["user_image"]}"
              : "";

          receiverImageUrl.value = newUserImage;
          final userCity = jsonData["user_city"];
          final userCar = jsonData["user_car"];
          final bool hasCity = _hasCity(userCity);
          if(hasCity){
            receiverCity.value = userCity['city'];
          }
        } else {
          throw Exception(
            jsonData["message"] ?? "Failed to load profile",
          );
        }
      } else {
        throw Exception("Server error: ${response.statusCode}");
      }
    } catch (e) {
      print("Profile fetch error: $e");

      CustomNotification.show(
        title: "Connection Error",
        message: "Failed to load profile. Pull to refresh.",
        isSuccess: false,
      );
    }
  }

  bool _hasValue(dynamic value) {
    if (value == null) return false;
    if (value is String) return value.trim().isNotEmpty;
    if (value is List) return value.isNotEmpty;
    if (value is Map) {
      if (value.isEmpty) return false;
      // If it's a single object map (like {"city": ""}), check if any non-null non-empty value exists
      return value.values.any((v) => v != null && v.toString().trim().isNotEmpty);
    }
    return true;
  }

  bool _hasCity(dynamic userCity) {
    if (!_hasValue(userCity)) return false;
    if (userCity is Map) {
      final cityStr = (userCity["city"] ?? userCity["city_name"] ?? userCity["name"])
          ?.toString()
          .trim();
      return cityStr != null && cityStr.isNotEmpty;
    }
    return true;
  }

  void startConversation() async {
    final prefs = await SharedPreferences.getInstance();
    final rawBundle = prefs.getString("user_profile_data");

    if (rawBundle != null && rawBundle.isNotEmpty) {
      final Map<String, dynamic> bundle = jsonDecode(rawBundle);
      final userData = bundle["user_data"];
      final userCity = bundle["user_city"];
      final userCar = bundle["user_car"];
      // final bool hasCity = _hasCity(userCity);
      final bool hasCar = _hasValue(userCar);
      debugPrint("userData ${userData} userCity $userCity userCar $userCar");

      final String senderId = userData['id'];
      // final String senderId = '9158';
      // receiverId = bookingData['user_id'].toString();
      final String bookingId = bookingData['id'].toString();

      // final String message = inputController.text.trim();
      String userName = userData['user_name'] ?? userData['user_mobile'] ?? '';
      String userMobile = userData['user_mobile'] ?? '';
      String VehicleRegistration = hasCar ? userCar['reg_number'] : 'N/A';
      String message = "Driver Name: $userName\nContact Number: $userMobile \nVehicle registration: $VehicleRegistration";
      sendChatMessage(message, bookingId, senderId);

    }
  }

  void assignBooking() async {
    print("assignBooking");
    if (isSubmitting.value) return;
    isSubmitting.value = true;

    try {
      final DatabaseReference rootRef = FirebaseDatabase.instance.ref();
      Map<String, dynamic> updateBookingData = bookingData;

      final response = await http.post(
        Uri.parse("$appurl/assign_booking"),
        body: {
          "booking_id": bookingData['id'],
          "user_id": receiverId,
        },
      ).timeout(const Duration(seconds: 15));

      final json = jsonDecode(response.body);

      print(json);

      if (json["status"] == true) {
        final userData = json["user_data"];
        // Prepare updated booking data
        final Map<String, dynamic> updatedBookingData = {
          ...bookingData,
          'status': '0',
          'mark_booked': '1',
          'book_by_id': receiverId,
          'book_by_name': userData['user_name'] ?? '',
        };

        // Update Firebase
        debugPrint('${ChatUtil.NODE_CONVERSATION}/${bookingData['id']}/bookingData');
        final Map<String, dynamic> updates = {
          '${ChatUtil.NODE_CONVERSATION}/${bookingData['id']}/bookingData':
              updatedBookingData,
        };

        await rootRef.update(updates);

        // Update local booking data after Firebase succeeds
        bookingData.addAll(updatedBookingData);

        debugPrint("Updated bookingData: $bookingData");

        // Show success notification
        CustomNotification.show(
          title: "Success",
          message: "Booking assigned successfully!",
          isSuccess: true,
        );
      } else {}
    } catch (e) {
      print(e);
    } finally {
      isSubmitting.value = false;
    }
  }

  void listenToUserPresence(String userId) {
    _presenceSubscription?.cancel();

    final ref =
        FirebaseDatabase.instance.ref('${ChatUtil.NODE_USER_STATUS}/$userId');

    _presenceSubscription = ref.onValue.listen((event) {
      final value = event.snapshot.value;

      if (value is Map) {
        isOtherUserOnline.value = value['isOnline'] == true;

        otherUserLastSeen.value =
            int.tryParse(value['lastSeen']?.toString() ?? '0') ?? 0;
      } else {
        isOtherUserOnline.value = false;
        otherUserLastSeen.value = 0;
      }
    });
  }

  String formatLastSeen(int timestamp) {
    if (timestamp == 0) return 'Last seen a long time ago';

    // Assuming lastSeen is stored in milliseconds
    final lastSeen = DateTime.fromMillisecondsSinceEpoch(timestamp);
    final difference = DateTime.now().difference(lastSeen);

    if (difference.isNegative) return 'Last seen just now';

    if (difference.inSeconds < 60) {
      return 'Just now';
    } else if (difference.inMinutes < 60) {
      final minutes = difference.inMinutes;
      return '$minutes ${minutes == 1 ? 'minute' : 'minutes'} ago';
    } else if (difference.inHours < 24) {
      final hours = difference.inHours;
      return '$hours ${hours == 1 ? 'hour' : 'hours'} ago';
    } else if (difference.inDays == 1) {
      return 'Yesterday';
    } else if (difference.inDays < 7) {
      final days = difference.inDays;
      return '$days ${days == 1 ? 'day' : 'days'} ago';
    } else {
      return '${lastSeen.day.toString().padLeft(2, '0')}/'
          '${lastSeen.month.toString().padLeft(2, '0')}/'
          '${lastSeen.year}';
    }
  }

  void getConversation() {}

  void getChatMessages() {
    print("getChatMessages");
    _messagesSubscription?.cancel();

    messages.clear();
    isLoadingMessages.value = true;
    messageError.value = '';

    // print('${ChatUtil.NODE_MESSAGES}/${bookingData['id']}/${loggedInuserid.value}');
    final ref = FirebaseDatabase.instance.ref(
        '${ChatUtil.NODE_MESSAGES}/${bookingData['id']}/${loggedInuserid.value}');

    _messagesSubscription = ref.onValue.listen(
      (event) {
        // Check if the node does not exist or has no messages yet
        if (!event.snapshot.exists || event.snapshot.children.isEmpty) {
          messages.clear();
          isConversationStarted.value = false;
          isLoadingMessages.value = false;
          debugPrint("Conversation has not begun yet.");
          startConversation();
        }
        final List<Map<String, dynamic>> result = [];

        for (final child in event.snapshot.children) {
          if (child.value is Map) {
            final data = Map<String, dynamic>.from(
              child.value as Map,
            );

            data['messageId'] ??= child.key;
            result.add(data);
          }
        }

        // Newest first because your ListView uses reverse: true.
        result.sort((a, b) {
          final timeA = int.tryParse(
                a['timestamp']?.toString() ?? '0',
              ) ??
              0;

          final timeB = int.tryParse(
                b['timestamp']?.toString() ?? '0',
              ) ??
              0;

          return timeB.compareTo(timeA);
        });

        messages.assignAll(result);
        isLoadingMessages.value = false;
      },
      onError: (Object error) {
        messageError.value = 'Unable to load messages';
        isLoadingMessages.value = false;
        debugPrint('Message listener error: $error');
      },
    );
  }

  Future<void> getChats() async {
    final prefs = await SharedPreferences.getInstance();

    loggedInuserid.value = prefs.getString('user_id') ?? '';
    loggedInuserName.value = prefs.getString('user_name') ?? '';
    loggedInuserImage.value = prefs.getString('user_image') ?? '';
    loggedInuserMobile.value = prefs.getString('mobile_number') ?? '';

    markChatAsRead();

    // print('Booking Data: $bookingData');
    // print('\nReceiver ID: $receiverId');
    // print('\nReceiver Name: $receiverName');
    // print('\nReceiver Image: $receiverImage');
    // print('\nReceiver Mobile: $receiverMobile');
    // print('\nCurrent User ID: ${loggedInuserid.value}');

    // getting receiver Data
    fetchOthersProfile(receiverId);

    if (loggedInuserid.value.isEmpty) {
      debugPrint('Logged-in user ID is missing');
      isLoadingMessages.value = false;
      messageError.value = 'User ID is missing';
      return;
    }

    if (loggedInuserid.value == bookingData['user_id'].toString()) {
      isBookingOwner.value = true;
    }

    getChatMessages();
  }

  Future<int> getUnreadCount(String bookingId) async {
    final DatabaseReference rootRef = FirebaseDatabase.instance.ref();
    final receiverChatRef = rootRef.child(
      '${ChatUtil.NODE_CHAT_LIST}/$receiverId/$bookingId',
    );
    final receiverSnapshot = await receiverChatRef.get();

    final receiverData = receiverSnapshot.value is Map
        ? Map<String, dynamic>.from(receiverSnapshot.value as Map)
        : <String, dynamic>{};

    return int.tryParse(receiverData['unreadCount']?.toString() ?? '0') ?? 0;
  }

  Future<void> createChatMessage() async {
    final DatabaseReference rootRef = FirebaseDatabase.instance.ref();

    final String senderId = loggedInuserid.value.toString();
    // final String senderId = '9158';
    // receiverId = bookingData['user_id'].toString();
    final String bookingId = bookingData['id'].toString();

    final String message = inputController.text.trim();

    if (senderId == receiverId) {
      Get.snackbar(
        "Error",
        "Sender and Receiver cannot be same",
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }

    if (message.isEmpty) return;

    sendChatMessage(message, bookingId, senderId);

  }

  Future<void> sendChatMessage(String message, String bookingId, String senderId) async{
    final DatabaseReference rootRef = FirebaseDatabase.instance.ref();
    try {
      final int timestamp = DateTime.now().millisecondsSinceEpoch;

      // Generate message reference
      final messageRef = rootRef
          .child(ChatUtil.NODE_MESSAGES)
          .child(bookingId)
          .child(senderId)
          .push();

      final String messageId = messageRef.key!;

      final Map<String, dynamic> messageData = {
        'messageId': messageId,
        'bookingId': bookingId,
        'senderId': senderId,
        'receiverId': receiverId,
        'message': message,
        'timestamp': ServerValue.timestamp,
        'type': 'text',
        'isRead': false,
      };

      final Map<String, dynamic> updates = {};

      // 1. Message  entry.
      // Save message
      updates['${ChatUtil.NODE_MESSAGES}/$bookingId/$senderId/$messageId'] =
          messageData;

      // 1. Message  entry.
      // Save message
      updates['${ChatUtil.NODE_MESSAGES}/$bookingId/$receiverId/$messageId'] =
          messageData;

      // 2. Conversation  entry.
      // Update conversation details
      updates['${ChatUtil.NODE_CONVERSATION}/$bookingId/bookingData'] =
          bookingData;

      updates['${ChatUtil.NODE_CONVERSATION}/$bookingId/senderId'] = senderId;

      updates['${ChatUtil.NODE_CONVERSATION}/$bookingId/receiverId'] =
          receiverId;

      updates['${ChatUtil.NODE_CONVERSATION}/$bookingId/lastMessage'] = message;

      updates['${ChatUtil.NODE_CONVERSATION}/$bookingId/lastMessageTime'] =
          ServerValue.timestamp;

      updates['${ChatUtil.NODE_CONVERSATION}/$bookingId/senderName'] =
          loggedInuserName.value;

      // 3. User Conversation  entry.
      // User conversation indexes
      updates['${ChatUtil.NODE_USER_CONVERSATIONS}/$senderId/$bookingId/${receiverId}'] =
      true;

      updates['${ChatUtil.NODE_USER_CONVERSATIONS}/${receiverId}/$bookingId/$senderId'] =
      true;

      // Read the receiver's existing unread count for this booking.
      int oldUnreadCount = await getUnreadCount(bookingId);

      // 4. Sender's chat list entry.
      updates['${ChatUtil.NODE_CHAT_LIST}/$senderId/$bookingId/$receiverId'] = {
        'conversationId': bookingId,
        'bookingId': bookingId,
        'otherUserId': receiverId,
        'otherUserName': receiverName,
        'otherUserMobile': receiverMobile,
        'otherUserImage': receiverImage,
        'lastMessage': message,
        'messageType': 'text',
        'lastMessageTime': timestamp,
        'lastMessageSenderId': senderId,
        'unreadCount': 0,
      };

      // 5. Receiver's chat list entry.
      updates['${ChatUtil.NODE_CHAT_LIST}/${receiverId}/$bookingId/$senderId'] =
      {
        'conversationId': bookingId,
        'bookingId': bookingId,
        'otherUserId': senderId,
        'otherUserName': loggedInuserName.value,
        'otherUserMobile': loggedInuserMobile.value,
        'otherUserImage': loggedInuserImage.value,
        'lastMessage': message,
        'messageType': 'text',
        'lastMessageTime': timestamp,
        'lastMessageSenderId': senderId,
        'unreadCount': oldUnreadCount + 1,
      };

      // Save everything atomically
      await rootRef.update(updates);

      inputController.clear();
    } catch (e) {
      print('Create chat message error: $e');

      Get.snackbar(
        "Error",
        "Unable to send message. Please try again.",
        backgroundColor: Colors.red,
        colorText: Colors.white,
      );
    }
  }


  Future<void> sendBookingNotification(
      String bookingId, String fcmToken) async {
    try {
      final request = http.MultipartRequest(
        "POST",
        Uri.parse("$appurl/send_chat_notification"),
      );
      request.fields.addAll({
        "booking_id": bookingId,
        "fcm_token": fcmToken,
      });

      final response = await request.send();
      final resp = await response.stream.bytesToString();
      final json = jsonDecode(resp);
      print(json);
    } catch (e) {
      print("Error in sendBookingNotification");
      print(e);
      // CustomNotification.show(
      //   title: "Error",
      //   message: "Check internet",
      //   isSuccess: false,
      // );
    } finally {}
  }

  // Get Conversation
  Stream<List<Map<String, dynamic>>> getUserConversations() {
    final String userId = loggedInuserid.value.toString();
    print("getUserConversations $userId");

    final DatabaseReference userRef = FirebaseDatabase.instance
        .ref(ChatUtil.NODE_USER_CONVERSATIONS)
        .child(userId);

    return userRef.onValue.asyncMap((event) async {
      if (!event.snapshot.exists) {
        return <Map<String, dynamic>>[];
      }

      final userData = Map<dynamic, dynamic>.from(
        event.snapshot.value as Map,
      );

      final List<Map<String, dynamic>> result = [];

      // Get all booking IDs
      for (final bookingEntry in userData.entries) {
        final bookingId = bookingEntry.key.toString();

        final drivers = Map<dynamic, dynamic>.from(
          bookingEntry.value as Map,
        );

        // Get booking conversation
        final conversationSnapshot = await FirebaseDatabase.instance
            .ref(ChatUtil.NODE_CONVERSATION)
            .child(bookingId)
            .get();

        if (!conversationSnapshot.exists) continue;

        final conversation = Map<String, dynamic>.from(
          conversationSnapshot.value as Map,
        );

        // Add separate conversation for each driver
        for (final driverEntry in drivers.entries) {
          final driverId = driverEntry.key.toString();

          result.add({
            ...conversation,
            'bookingId': bookingId,
            'otherUserId': driverId,
          });
        }
      }

      result.sort((a, b) {
        final timeA = a['lastMessageTime'] ?? 0;
        final timeB = b['lastMessageTime'] ?? 0;

        return (timeB as num).compareTo(timeA as num);
      });
      print("getUserConversations ${result.length}");
      return result;
    });
  }

  Future<void> markChatAsRead() async {
    final userId = loggedInuserid.value;
    final bookingId = bookingData['id'].toString();

    if (userId.isEmpty || bookingId.isEmpty) return;

    final database = FirebaseDatabase.instance;

    try {
      // 3. Reset unread count for this booking in chat list
      // Use the same participant-specific entry used by your chat list.
      final chatListRef = database.ref(
        '${ChatUtil.NODE_CHAT_LIST}/$userId/$bookingId/$receiverId',
      );

      await chatListRef.update({
        'unreadCount': 0,
      });

      print('Chat marked as read: $bookingId');
    } catch (e) {
      debugPrint('markChatAsRead error: $e');
    }
  }

  void openFeedback(){
    Get.to(
          () => RatingFeedback(
        bookingData: bookingData,
            receiverId: receiverId,
      ),
    );
  }
}
