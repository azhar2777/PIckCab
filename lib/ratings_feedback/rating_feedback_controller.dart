import 'dart:convert';

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';
import 'package:pickcab_partner/const/const.dart';
import 'package:pickcab_partner/const/custom_notification.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:http/http.dart' as http;

// Model updated to match API response
class FeedbackOptions {
  final String id;
  final String rated_user_type;
  final String feedback_text;
  final String is_active; // "0" = pending, etc.


  FeedbackOptions({
    required this.id,
    required this.rated_user_type,
    required this.is_active,
    required this.feedback_text,

  });

  factory FeedbackOptions.fromJson(Map<String, dynamic> json) {
    return FeedbackOptions(
      id: json['id']?.toString() ?? '',
      rated_user_type: json['rated_user_type'] ?? '',
      feedback_text: json['feedback_text'] ?? '',
      is_active: json['is_active']?.toString() ?? '0',
      // submittedAt: no date in API → leave null or parse if added later
    );
  }
}

class RatingFeedbackController extends GetxController {
  final Map<String, dynamic> bookingData;
  final String receiverId;
  RatingFeedbackController({required this.bookingData, required this.receiverId,});
  final RxList<FeedbackOptions> feedbackOptions = <FeedbackOptions>[].obs;

  // static const feedbackOptions = [
  //   'Clear Booking Info',
  //   'Right Booking Rate',
  //   'On-Time Payment',
  //   'Good Behavior',
  // ];

  final RxInt rating = 0.obs;
  final RxList<int> selectedFeedback = <int>[].obs;
  final commentController = TextEditingController();

  bool get canSubmit => rating.value > 0;

  final RxBool hasReviewed = false.obs;
  final RxBool isLoading = true.obs;

  void selectRating(int value) {
    rating.value = value;
  }

  void toggleFeedback(String feedback, String id) {
    if (selectedFeedback.contains(int.parse(id))) {
      selectedFeedback.remove(int.parse(id));
    } else {
      selectedFeedback.add(int.parse(id));
    }
  }

  void submitFeedback() async {
    if(rating.value < 1){
      Get.snackbar(
        "Error",
        "Please rate",
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    if(selectedFeedback.isEmpty){
      Get.snackbar(
        "Error",
        "Please select any one feedback",
        backgroundColor: Colors.orange.shade700,
        colorText: Colors.white,
        duration: const Duration(seconds: 4),
        snackPosition: SnackPosition.BOTTOM,
      );
      return;
    }
    try {
      isLoading.value = true;
      final prefs = await SharedPreferences.getInstance();

      String userId = prefs.getString('user_id') ?? '';
      print(selectedFeedback);
      // var postData = {
      //   'feedback_id': jsonEncode(selectedFeedback.toList()),
      //   'reviewer_id':userId,
      //   'reviewee_id': receiverId,
      //   'reviewed_by': userId == bookingData['user_id'] ? 'creator':'driver',
      //   'rating': rating.value,
      //   'booking_id': bookingData['id']
      // };
      // Use Map<String, dynamic> so integers and lists keep their native types
      final Map<String, dynamic> payload = {
        'feedback_id': selectedFeedback.toList(), // Sends as real JSON array: [2, 1]
        'reviewer_id': userId,
        'reviewee_id': receiverId,
        'reviewed_by': 'creator',
        'rating': 2,
        'booking_id': int.tryParse(bookingData['id'].toString()) ?? bookingData['id'],
      };
      debugPrint("$appurl/feedback/addReview");
      debugPrint("postData $payload ");

      final response = await http.post(
        Uri.parse("$appurl/feedback/addReview"),
        headers: {
          "Content-Type": "application/json",
          "Accept": "application/json",
        },
        body: jsonEncode(payload),
      );

      final jsonData = jsonDecode(response.body);
      print(jsonData);
      if (jsonData["status"] == true) {
        hasReviewed.value = true;
        Get.back();
        Get.snackbar(
          'Success',
          'Feedback Added Successfully',
          backgroundColor: Colors.green.shade100,
          colorText: Colors.green.shade900,
          snackPosition: SnackPosition.BOTTOM,
        );
      }
    } catch (e) {
      debugPrint("error while getting booking details : $e");
    }
    finally{
      isLoading.value = false;
    }

  }

  @override
  void onClose() {
    commentController.dispose();
    super.onClose();
  }

  @override
    void onInit() {
    checkAlreadyReviewed();

      super.onInit();
    }

    Future<void> getFeedback() async {
      final prefs = await SharedPreferences.getInstance();
      isLoading.value = true;
      String userId = prefs.getString('user_id') ?? '';
      try {
        var postData = {
          'rated_user_type': userId == bookingData['user_id'] ? 'creator':'driver',
        };
        debugPrint("$appurl/feedback/getFeedbackOptions");
        debugPrint("postData $postData ");
        final response = await http.post(
          Uri.parse("$appurl/feedback/getFeedbackOptions"),
          headers: {"Content-Type": "application/x-www-form-urlencoded"},
          body: postData,
        );

        final jsonData = jsonDecode(response.body);
        // print(json);
        if (jsonData["status"] == true) {
          final List<dynamic> data = jsonData['feedback_options'] ?? [];
          feedbackOptions.assignAll(
            data.map((item) => FeedbackOptions.fromJson(item)).toList(),
          );
        }
      } catch (e) {
        debugPrint("error while getting booking details : $e");
      }
      finally{
        isLoading.value = false;
      }
    }

  Future<void> checkAlreadyReviewed() async {
    final prefs = await SharedPreferences.getInstance();
    isLoading.value = true;
    String userId = prefs.getString('user_id') ?? '';
    try {
      var postData = {
        'reviewer_id': userId,
        'reviewee_id': receiverId,
        'booking_id': bookingData['id'],
      };
      debugPrint("${appurl}feedback/checkIfUserHasReviewed");
      debugPrint("postData $postData ");
      final response = await http.post(
        Uri.parse("$appurl/feedback/checkIfUserHasReviewed"),
        headers: {"Content-Type": "application/x-www-form-urlencoded"},
        body: postData,
      );

      final jsonData = jsonDecode(response.body);
      print(jsonData);
      if (jsonData["status"] == true) {
        hasReviewed.value = jsonData["hasReviewed"] == true;
        hasReviewed.value = jsonData["hasReviewed"] == true;
        final ratingData = jsonData['data'];
        if(ratingData['rating'] !=null){
          rating.value = int.parse(ratingData['rating']);
        }

        final List<dynamic> reviewOptions = jsonData['reviewOptions'] ?? [];

        for (final item in reviewOptions) {
          final map = Map<String, dynamic>.from(item);
          final id = map['id']?.toString();
          final reviewId = map['review_id']?.toString();
          final feedbackOptionId = map['feedback_option_id']?.toString();

          debugPrint('ID: $id, Review ID: $reviewId, Option ID: $feedbackOptionId');

          if(!selectedFeedback.contains(int.parse(map['feedback_option_id']))){
            selectedFeedback.add(int.parse(map['feedback_option_id']));
          }
          print(selectedFeedback);
        }
      }
    } catch (e) {
      isLoading.value = false;
      print(e);
      debugPrint("error while getting booking details : $e");
    }
    finally{
      getFeedback();
    }
  }
}
