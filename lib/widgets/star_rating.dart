import 'package:flutter/material.dart';

class StarRating extends StatefulWidget {
  final double initialRating; // Initial rating value
  final ValueChanged<double> onRatingChanged; // Callback for rating change
  final int starCount; // Total number of stars

  const StarRating({
    Key? key,
    required this.initialRating,
    required this.onRatingChanged,
    this.starCount = 5,
  }) : super(key: key);

  @override
  // ignore: library_private_types_in_public_api
  _StarRatingState createState() => _StarRatingState();
}

class _StarRatingState extends State<StarRating> {
  late double rating; // Current rating

  @override
  void initState() {
    super.initState();
    rating = widget.initialRating; // Initialize rating
  }

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.start,
      children: List.generate(widget.starCount, (index) {
        return IconButton(
          icon: Icon(
            index < rating ? Icons.star : Icons.star_border,
            color: Colors.amber,
          ),
          onPressed: () {
            setState(() {
              rating = index + 1.0; // Update rating
            });
            widget.onRatingChanged(rating); // Call the callback
          },
        );
      }),
    );
  }
}
