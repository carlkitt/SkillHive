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
    // Keep the list slightly taller to accommodate card shadows and badges
    const listHeight = 180.0;
    return SizedBox(
      height: listHeight,
      child: ListView.builder(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        physics: const BouncingScrollPhysics(),
        scrollDirection: Axis.horizontal,
        itemCount: items.length,
        itemBuilder: (context, index) {
          // Ensure each item is vertically centered and has consistent spacing
          final child = itemBuilder(context, items[index]);
          return Padding(
            padding: const EdgeInsets.symmetric(vertical: 8.0, horizontal: 0),
            child: Align(alignment: Alignment.centerLeft, child: child),
          );
        },
      ),
    );
  }
}
