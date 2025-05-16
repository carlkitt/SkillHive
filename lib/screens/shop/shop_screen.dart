import 'package:flutter/material.dart';
import 'widgets/user_profile_section.dart';
import 'widgets/section_title.dart';
import 'widgets/horizontal_list.dart';
import 'widgets/shop_item.dart';
import 'widgets/item_tap_handler.dart';
import '../../data/shop_mock_data.dart'; // <-- Add this import

class ShopScreen extends StatelessWidget {
  const ShopScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    const int userLevel = 1;

    // Remove the profileBorders, badges, and vouchers lists here

    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const UserProfileSection(),
              const SectionTitle(title: 'Profile Borders'),
              HorizontalList(
                items:
                    profileBorders.map((border) {
                      // Use imported list
                      return ShopItem(
                        title: border['title'] as String,
                        points: border['points'] as String,
                        level: border['level'] as int,
                        imagePath: border['imagePath'] as String,
                        userLevel: userLevel,
                        onTap: () {
                          handleItemTap(
                            context,
                            border['title'] as String,
                            border['level'] as int,
                            userLevel,
                          );
                        },
                      );
                    }).toList(),
              ),
              const SectionTitle(title: 'Badges'),
              HorizontalList(
                items:
                    badges.map((badge) {
                      // Use imported list
                      return ShopItem(
                        title: badge['title'] as String,
                        points: badge['points'] as String,
                        level: badge['level'] as int,
                        imagePath: badge['imagePath'] as String,
                        userLevel: userLevel,
                        onTap: () {
                          handleItemTap(
                            context,
                            badge['title'] as String,
                            badge['level'] as int,
                            userLevel,
                          );
                        },
                      );
                    }).toList(),
              ),
              const SectionTitle(title: 'Vouchers'),
              HorizontalList(
                items:
                    vouchers.map((voucher) {
                      // Use imported list
                      return ShopItem(
                        title: voucher['title'] as String,
                        points: voucher['points'] as String,
                        level: voucher['level'] as int,
                        imagePath: voucher['imagePath'] as String,
                        userLevel: userLevel,
                        onTap: () {
                          handleItemTap(
                            context,
                            voucher['title'] as String,
                            voucher['level'] as int,
                            userLevel,
                          );
                        },
                      );
                    }).toList(),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
