import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import 'package:pickcab_partner/utils/ChatUtil.dart';
import 'package:shared_preferences/shared_preferences.dart';




class ConversationController extends GetxController {
  final RxList<Map<String, dynamic>> conversations =
      <Map<String, dynamic>>[].obs;

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;

  StreamSubscription<DatabaseEvent>? _conversationList;

  final Map<String, StreamSubscription<DatabaseEvent>>
  _bookingConversationSubscriptions = {};

  final Map<String, StreamSubscription<DatabaseEvent>>
  _chatListSubscriptions = {};

  // bookingId -> participant IDs
  final Map<String, Set<String>> _otherUsersByBooking = {};

  // bookingId -> conversation data
  final Map<String, Map<String, dynamic>> _conversationData = {};

  // bookingId -> otherUserId -> chatList data
  final Map<String, Map<String, Map<String, dynamic>>>
  _chatListData = {};

  String loggedInUserId = '';

  // --------------------------------------------------
  // GET CONVERSATION
  // --------------------------------------------------

  Future<void> getConversation() async {
    print('getConversation called');

    final prefs = await SharedPreferences.getInstance();
    final userId = prefs.getString('user_id') ?? '';

    if (userId.isEmpty) {
      errorMessage.value = 'User ID is missing';
      isLoading.value = false;
      return;
    }

    // Prevent duplicate listeners
    if (loggedInUserId == userId && _conversationList != null) {
      return;
    }

    loggedInUserId = userId;

    await _conversationList?.cancel();
    await _cancelConversationSubscriptions();

    conversations.clear();

    isLoading.value = true;
    errorMessage.value = '';

    _conversationList = FirebaseDatabase.instance
        .ref('${ChatUtil.NODE_USER_CONVERSATIONS}/$userId')
        .onValue
        .listen(
      _handleUserConversationIndex,
      onError: (Object error) {
        print('Conversation index error: $error');
        errorMessage.value = 'Failed to load conversations';
        isLoading.value = false;
      },
    );
  }

  // --------------------------------------------------
  // HANDLE USER CONVERSATION INDEX
  // --------------------------------------------------

  void _handleUserConversationIndex(DatabaseEvent event) {
    final snapshot = event.snapshot;

    final Map<String, Set<String>> otherUsersByBooking = {};

    print('Logged In User ID: $loggedInUserId');

    // Extract booking IDs and participant IDs
    for (final bookingSnapshot in snapshot.children) {
      final bookingId = bookingSnapshot.key;

      if (bookingId == null) continue;

      final participantIds = bookingSnapshot.children
          .map((child) => child.key)
          .whereType<String>()
          .where((id) => id != loggedInUserId)
          .toSet();

      otherUsersByBooking[bookingId] = participantIds;

      print('Booking ID: $bookingId');
      print('Participant IDs: $participantIds');
    }

    print('Total Booking Count: ${otherUsersByBooking.length}');

    // Cancel subscriptions for removed bookings
    for (final bookingId
    in _bookingConversationSubscriptions.keys.toList()) {
      if (!otherUsersByBooking.containsKey(bookingId)) {
        _bookingConversationSubscriptions
            .remove(bookingId)
            ?.cancel();

        _conversationData.remove(bookingId);
      }
    }

    for (final bookingId in _chatListSubscriptions.keys.toList()) {
      if (!otherUsersByBooking.containsKey(bookingId)) {
        _chatListSubscriptions
            .remove(bookingId)
            ?.cancel();

        _chatListData.remove(bookingId);
      }
    }

    _otherUsersByBooking
      ..clear()
      ..addAll(otherUsersByBooking);

    // Create listeners for each booking
    for (final bookingId in otherUsersByBooking.keys) {

      // ----------------------------------------------
      // CONVERSATION LISTENER
      // ----------------------------------------------

      if (!_bookingConversationSubscriptions
          .containsKey(bookingId)) {
        _bookingConversationSubscriptions[bookingId] =
            FirebaseDatabase.instance
                .ref('${ChatUtil.NODE_CONVERSATION}/$bookingId')
                .onValue
                .listen((conversationEvent) {
              final value = conversationEvent.snapshot.value;

              _conversationData[bookingId] = value is Map
                  ? Map<String, dynamic>.from(value)
                  : <String, dynamic>{};

              print('Conversation Updated: $bookingId');

              _updateConversations();
            });
      }

      // ----------------------------------------------
      // CHAT LIST LISTENER
      // ----------------------------------------------

      if (!_chatListSubscriptions.containsKey(bookingId)) {
        _chatListSubscriptions[bookingId] =
            FirebaseDatabase.instance
                .ref(
              '${ChatUtil.NODE_CHAT_LIST}/$loggedInUserId/$bookingId',
            )
                .onValue
                .listen((chatListEvent) {
              final value = chatListEvent.snapshot.value;

              if (value is Map) {
                final Map<String, Map<String, dynamic>> users = {};

                value.forEach((key, userData) {
                  if (key != null && userData is Map) {
                    users[key.toString()] =
                    Map<String, dynamic>.from(userData);
                  }
                });

                _chatListData[bookingId] = users;
              } else {
                _chatListData.remove(bookingId);
              }

              print('Chat List Updated: $bookingId');

              _updateConversations();
            });
      }
    }

    _updateConversations();

    isLoading.value = false;
  }

  // --------------------------------------------------
  // UPDATE CONVERSATIONS
  // 1 BOOKING = 1 CARD
  // --------------------------------------------------

  void _updateConversations() {
    final result = <Map<String, dynamic>>[];

    for (final entry in _otherUsersByBooking.entries) {
      final bookingId = entry.key;

      final conversation = _conversationData[bookingId];

      if (conversation == null || conversation.isEmpty) {
        continue;
      }

      final bookingDataValue = conversation['bookingData'];

      final bookingData = bookingDataValue is Map
          ? Map<String, dynamic>.from(bookingDataValue)
          : <String, dynamic>{};

      final chatListUsers = _chatListData[bookingId] ?? {};

      // ----------------------------------------------
      // GET ALL PARTICIPANTS
      // ----------------------------------------------

      final participants = entry.value.map((otherUserId) {
        final chatListEntry = chatListUsers[otherUserId] ?? {};

        return {
          'userId': otherUserId,
          'name': chatListEntry['otherUserName']?.toString() ?? 'User',
          'image': chatListEntry['otherUserImage']?.toString() ?? '',
          'mobile': chatListEntry['otherUserMobile']?.toString() ?? '',
        };
      }).toList();

      // ----------------------------------------------
      // TOTAL DRIVERS
      // ----------------------------------------------

      final driverCount = entry.value.length;

      // ----------------------------------------------
      // TOTAL UNREAD COUNT
      // ----------------------------------------------

      int totalUnreadCount = 0;

      print("chatListUsers ${chatListUsers.entries.length}");

      for (final chatEntry in chatListUsers.entries) {
        if (!entry.value.contains(chatEntry.key)) continue;

        final unreadValue = chatEntry.value['unreadCount'] ??
            chatEntry.value['unread_count'] ??
            chatEntry.value['unreadMessagesCount'] ??
            0;

        totalUnreadCount +=
            int.tryParse(unreadValue.toString()) ?? 0;
      }

      // ----------------------------------------------
      // GET LATEST CHAT LIST DATA
      // ----------------------------------------------

      int latestMessageTime = 0;

      Map<String, dynamic> latestChatEntry = {};

      for (final otherUserId in entry.value) {
        final chatEntry = chatListUsers[otherUserId];

        if (chatEntry == null) continue;

        final time = int.tryParse(
          chatEntry['lastMessageTime']?.toString() ?? '',
        ) ??
            0;

        if (time >= latestMessageTime) {
          latestMessageTime = time;
          latestChatEntry = chatEntry;
        }
      }

      // ----------------------------------------------
      // GET PRIMARY PARTICIPANT
      // ----------------------------------------------

      final firstParticipant =
      participants.isNotEmpty ? participants.first : <String, dynamic>{};

      final name = firstParticipant['name'] ??
          bookingData['user_name']?.toString() ??
          'User';

      final image = firstParticipant['image'] ??
          bookingData['user_image']?.toString() ??
          '';

      final mobile = firstParticipant['mobile'] ??
          bookingData['mobile']?.toString() ??
          '';

      // ----------------------------------------------
      // ONE CARD PER BOOKING
      // ----------------------------------------------

      result.add({
        ...conversation,
        ...latestChatEntry,

        'bookingId': bookingId,
        'conversationId': bookingId,

        'otherUserId': firstParticipant['userId'] ?? '',
        'name': name,
        'userImage': image,
        'otherUserMobile': mobile,

        'bookingData': bookingData,

        // All participants
        'participants': participants,
        'participantIds': entry.value.toList(),

        // Counts
        'driver_count': driverCount,
        'unread_count': totalUnreadCount,

        // Latest message timestamp
        'lastMessageTime': latestMessageTime,
      });
    }

    // ----------------------------------------------
    // SORT BY LATEST MESSAGE
    // ----------------------------------------------

    result.sort((a, b) {
      final timeA = int.tryParse(
        a['lastMessageTime']?.toString() ?? '',
      ) ??
          0;

      final timeB = int.tryParse(
        b['lastMessageTime']?.toString() ?? '',
      ) ??
          0;

      return timeB.compareTo(timeA);
    });

    conversations.assignAll(result);

    print('Total Conversation Cards: ${conversations.length}');

    for (final item in conversations) {
      print(
        'Booking: ${item['bookingId']} | '
            'Drivers: ${item['driver_count']} | '
            'Unread: ${item['unread_count']}',
      );
    }

    isLoading.value = false;
    errorMessage.value = '';
  }

  // --------------------------------------------------
  // CANCEL SUBSCRIPTIONS
  // --------------------------------------------------

  Future<void> _cancelConversationSubscriptions() async {
    for (final subscription
    in _bookingConversationSubscriptions.values) {
      await subscription.cancel();
    }

    for (final subscription in _chatListSubscriptions.values) {
      await subscription.cancel();
    }

    _bookingConversationSubscriptions.clear();
    _chatListSubscriptions.clear();

    _otherUsersByBooking.clear();
    _conversationData.clear();
    _chatListData.clear();
  }

  // --------------------------------------------------
  // CONTROLLER DISPOSE
  // --------------------------------------------------

  @override
  void onClose() {
    _conversationList?.cancel();

    for (final subscription
    in _bookingConversationSubscriptions.values) {
      subscription.cancel();
    }

    for (final subscription in _chatListSubscriptions.values) {
      subscription.cancel();
    }

    super.onClose();
  }
}

