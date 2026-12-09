import 'dart:async';

import 'package:firebase_database/firebase_database.dart';
import 'package:get/get.dart';
import 'package:pickcab_partner/utils/ChatUtil.dart';
import 'package:shared_preferences/shared_preferences.dart';



class ChatListController extends GetxController {
  final String bookingId;

  ChatListController({
    required this.bookingId,
  });

  final RxList<Map<String, dynamic>> conversations =
      <Map<String, dynamic>>[].obs;

  final RxBool isLoading = true.obs;
  final RxString errorMessage = ''.obs;

  StreamSubscription<DatabaseEvent>? _chatListSubscription;

  String loggedInUserId = '';

  @override
  void onInit() {
    super.onInit();
    getChatList();
  }

  // --------------------------------------------------
  // GET CHAT LIST
  // --------------------------------------------------

  Future<void> getChatList() async {
    try {
      print('getChatList called');
      print('Booking ID: $bookingId');

      final prefs = await SharedPreferences.getInstance();

      loggedInUserId = prefs.getString('user_id') ?? '';

      if (loggedInUserId.isEmpty) {
        errorMessage.value = 'User ID is missing';
        isLoading.value = false;
        return;
      }

      isLoading.value = true;
      errorMessage.value = '';

      await _chatListSubscription?.cancel();

      _chatListSubscription = FirebaseDatabase.instance
          .ref(
        '${ChatUtil.NODE_CHAT_LIST}/$loggedInUserId/$bookingId',
      )
          .onValue
          .listen(
            (event) {
          final result = <Map<String, dynamic>>[];

          for (final userSnapshot in event.snapshot.children) {
            final otherUserId = userSnapshot.key;

            final value = userSnapshot.value;

            if (otherUserId == null || value is! Map) {
              continue;
            }

            result.add({
              ...Map<String, dynamic>.from(value),

              'bookingId': bookingId,
              'otherUserId': otherUserId,
            });
          }

          // Sort by latest message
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

          print('Total Chat Lists: ${conversations.length}');

          isLoading.value = false;
          errorMessage.value = '';
        },
        onError: (Object error) {
          print('Chat List Error: $error');

          errorMessage.value = 'Failed to load chat lists';
          isLoading.value = false;
        },
      );
    } catch (e) {
      print('getChatList exception: $e');

      errorMessage.value = 'Something went wrong';
      isLoading.value = false;
    }
  }

  @override
  void onClose() {
    _chatListSubscription?.cancel();
    super.onClose();
  }
}


