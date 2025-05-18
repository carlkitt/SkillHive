import 'package:flutter/material.dart';

// Accept a generic type for items, defaulting to dynamic
class HorizontalList extends StatelessWidget {
  final List items;
  final Widget Function(BuildContext, dynamic) itemBuilder;

  const HorizontalList({
    Key? key,
    required this.items,
    required this.itemBuilder,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 170, // Increased height for better card display
      child: ListView.builder(
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (context, index) {
          return itemBuilder(context, items[index]);
        },
      ),
    );
  }
}
