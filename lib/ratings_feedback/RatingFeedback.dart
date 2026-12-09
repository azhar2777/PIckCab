// ignore_for_file: file_names

import 'package:material_ui/material_ui.dart';
import 'package:get/get.dart';

import 'rating_feedback_controller.dart';

class RatingFeedback extends StatefulWidget {
  final Map<String, dynamic> bookingData;
  final String receiverId;
  const RatingFeedback({super.key, required this.bookingData, required this.receiverId});

  @override
  State<RatingFeedback> createState() => _RatingFeedbackState();
}

class _RatingFeedbackState extends State<RatingFeedback> {
  static const _primaryColor = Color(0xFF6A1B9A);
  late final RatingFeedbackController controller;

  @override
  void initState() {
    super.initState();
    controller = Get.put(RatingFeedbackController(bookingData: widget.bookingData, receiverId: widget.receiverId));
  }

  @override
  void dispose() {
    Get.delete<RatingFeedbackController>();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF8F7FA),
      appBar: AppBar(
        title: const Text(
          'Rate booking',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        foregroundColor: const Color(0xFF242029),
        elevation: 0,
      ),
      body: SafeArea(
        child: Obx(
              () => controller.isLoading.value ? Center(
                child: SizedBox(
                  // height: 50,
                  // width: 50,
                  child: CircularProgressIndicator(
                    color: Color(0xFF6A1B9A),
                  ),
                ),
              ) : ListView(
            padding: const EdgeInsets.fromLTRB(20, 24, 20, 28),
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 28),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 18,
                      offset: const Offset(0, 6),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    Container(
                      width: 64,
                      height: 64,
                      decoration: BoxDecoration(
                        color: _primaryColor.withValues(alpha: 0.09),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.star_rounded,
                        color: _primaryColor,
                        size: 38,
                      ),
                    ),
                    const SizedBox(height: 18),
                    const Text(
                      'How was your booking?',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 21,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF242029),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Your feedback helps us improve every trip.',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 14, color: Colors.grey.shade600),
                    ),
                    const SizedBox(height: 20),
                    Obx(
                      () => Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: List.generate(5, (index) {
                          final star = index + 1;
                          final isSelected = star <= controller.rating.value;
                          return IconButton(
                            onPressed: () => controller.selectRating(star),
                            tooltip: '$star star${star == 1 ? '' : 's'}',
                            iconSize: 42,
                            padding: const EdgeInsets.symmetric(horizontal: 4),
                            constraints: const BoxConstraints(),
                            icon: Icon(
                              isSelected
                                  ? Icons.star_rounded
                                  : Icons.star_outline_rounded,
                              color: isSelected
                                  ? const Color(0xFFFFB300)
                                  : Colors.grey.shade400,
                            ),
                          );
                        }),
                      ),
                    ),
                    const SizedBox(height: 8),
                    Obx(
                      () => Text(
                        _ratingLabel(controller.rating.value),
                        style: const TextStyle(
                          color: _primaryColor,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 26),
              const Text(
                'What went well?',
                style: TextStyle(
                  fontSize: 17,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF242029),
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose any that apply',
                style: TextStyle(fontSize: 13, color: Colors.grey.shade600),
              ),
              const SizedBox(height: 14),
              Obx(
                () => Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children: controller.feedbackOptions.map((item) {
                    final isSelected = controller.selectedFeedback.contains(int.parse(item.id));
                    return _FeedbackChip(
                      label: item.feedback_text,
                      selected: isSelected,
                      onTap: () => controller.toggleFeedback(item.feedback_text, item.id),
                    );
                  }).toList(),
                ),
              ),
              const SizedBox(height: 26),
              // const Text(
              //   'Add a comment (optional)',
              //   style: TextStyle(
              //     fontSize: 17,
              //     fontWeight: FontWeight.w700,
              //     color: Color(0xFF242029),
              //   ),
              // ),
              // const SizedBox(height: 12),
              // TextField(
              //   controller: controller.commentController,
              //   minLines: 3,
              //   maxLines: 5,
              //   maxLength: 300,
              //   textCapitalization: TextCapitalization.sentences,
              //   decoration: InputDecoration(
              //     hintText: 'Share more about your experience...',
              //     hintStyle: TextStyle(color: Colors.grey.shade500, fontSize: 14),
              //     filled: true,
              //     fillColor: Colors.white,
              //     contentPadding: const EdgeInsets.all(16),
              //     border: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(14),
              //       borderSide: BorderSide(color: Colors.grey.shade200),
              //     ),
              //     enabledBorder: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(14),
              //       borderSide: BorderSide(color: Colors.grey.shade200),
              //     ),
              //     focusedBorder: OutlineInputBorder(
              //       borderRadius: BorderRadius.circular(14),
              //       borderSide: const BorderSide(color: _primaryColor),
              //     ),
              //   ),
              // ),
              // const SizedBox(height: 12),
              Obx(
                () => SizedBox(
                  height: 54,
                  child: ElevatedButton(
                    onPressed: controller.canSubmit && !controller.hasReviewed.value
                        ? controller.submitFeedback
                        : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: _primaryColor,
                      disabledBackgroundColor: Colors.grey.shade300,
                      foregroundColor: Colors.white,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                      elevation: 0,
                    ),
                    child: Text(
                      controller.hasReviewed.value ? 'Already rated' : 'Submit rating',
                      style: TextStyle(
                          fontSize: 16, fontWeight: FontWeight.w700,
                          color: controller.hasReviewed.value ? Colors.red: null
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  String _ratingLabel(int rating) {
    switch (rating) {
      case 1:
        return 'Poor';
      case 2:
        return 'Fair';
      case 3:
        return 'Good';
      case 4:
        return 'Very good';
      case 5:
        return 'Excellent';
      default:
        return 'Tap a star to rate';
    }
  }
}

class _FeedbackChip extends StatelessWidget {
  const _FeedbackChip({
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    const primaryColor = Color(0xFF6A1B9A);

    return Material(
      color: selected ? primaryColor.withValues(alpha: 0.08) : Colors.white,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(24),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(24),
            border: Border.all(
              color: selected ? primaryColor : Colors.grey.shade300,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                selected ? Icons.check_circle : Icons.add_circle_outline,
                size: 18,
                color: selected ? primaryColor : Colors.grey.shade600,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? primaryColor : const Color(0xFF39343F),
                  fontSize: 13,
                  fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
