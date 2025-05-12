import 'package:flutter/material.dart';
import 'widgets/user_profile_section.dart';
import 'widgets/section_title.dart';
import 'widgets/horizontal_list.dart';
import 'widgets/shop_item.dart';
import 'widgets/item_tap_handler.dart';

class ShopScreen extends StatelessWidget {
  const ShopScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    const int userLevel = 1;

    final profileBorders = [
      {
        'title': 'Mega Border',
        'points': '800',
        'level': 5,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
      {
        'title': 'Gold Border',
        'points': '500',
        'level': 2,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
      {
        'title': 'Silver Border',
        'points': '300',
        'level': 1,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
      {
        'title': 'Bronze Border',
        'points': '100',
        'level': 1,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
      {
        'title': 'Platinum Border',
        'points': '700',
        'level': 3,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
      {
        'title': 'Diamond Border',
        'points': '600',
        'level': 2,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
      {
        'title': 'Emerald Border',
        'points': '400',
        'level': 2,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
      {
        'title': 'Ruby Border',
        'points': '200',
        'level': 1,
        'imagePath': 'assets/images/profile_icons/profile_boarder.png',
      },
    ];
    final badges = [
      {
        'title': 'Champion Badge',
        'points': '700',
        'level': 3,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
      {
        'title': 'Achiever Badge',
        'points': '400',
        'level': 2,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
      {
        'title': 'Explorer Badge',
        'points': '100',
        'level': 1,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
      {
        'title': 'Adventurer Badge',
        'points': '200',
        'level': 1,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
      {
        'title': 'Warrior Badge',
        'points': '300',
        'level': 1,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
      {
        'title': 'Guardian Badge',
        'points': '500',
        'level': 2,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
      {
        'title': 'Defender Badge',
        'points': '600',
        'level': 2,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
      {
        'title': 'Conqueror Badge',
        'points': '800',
        'level': 3,
        'imagePath': 'assets/images/profile_icons/badge.png',
      },
    ];
    final vouchers = [
      {
        'title': '10% Off',
        'points': '200',
        'level': 1,
        'imagePath': 'assets/images/vouchers/voucher.png',
      },
      {
        'title': '20% Off',
        'points': '300',
        'level': 2,
        'imagePath': 'assets/images/vouchers/voucher.png',
      },
      {
        'title': '30% Off',
        'points': '500',
        'level': 3,
        'imagePath': 'assets/images/vouchers/voucher.png',
      },
      {
        'title': '50% Off',
        'points': '800',
        'level': 4,
        'imagePath': 'assets/images/vouchers/voucher.png',
      },
    ];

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
