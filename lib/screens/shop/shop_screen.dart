import 'package:flutter/material.dart';
import 'widgets/user_profile_section.dart';
import 'widgets/section_title.dart';
import 'widgets/horizontal_list.dart';
import 'widgets/shop_item.dart';
import 'widgets/item_tap_handler.dart';
import '../../data/shop_mock_data.dart'; // <-- Add this import
import 'package:skillhive/data/learner_profile.dart'; // <-- Add this import

class ShopScreen extends StatefulWidget {
  const ShopScreen({Key? key}) : super(key: key);

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  @override
  Widget build(BuildContext context) {
    final int userLevel = learnerProfile.level;
    final int userPoints = learnerProfile.points;

    void handleBuyItem(int cost) {
      if (learnerProfile.points >= cost) {
        setState(() {
          learnerProfile.subtractPoints(cost);
        });
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Purchase successful!')));
      } else {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text('Not enough points!')));
      }
    }

    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Only show the profile section (points now inside it)
              const UserProfileSection(),
              const SectionTitle(title: 'Profile Borders'),
              HorizontalList(
                items: profileBorders,
                itemBuilder: (context, border) {
                  return ShopItem(
                    title: border['title'] as String,
                    points: border['points'] as String,
                    level: border['level'] as int,
                    imagePath: border['imagePath'] as String,
                    userLevel: userLevel,
                    onTap: () {
                      handleBuyItem(int.parse(border['points'] as String));
                    },
                  );
                },
              ),
              const SectionTitle(title: 'Badges'),
              HorizontalList(
                items: badges,
                itemBuilder: (context, badge) {
                  return ShopItem(
                    title: badge['title'] as String,
                    points: badge['points'] as String,
                    level: badge['level'] as int,
                    imagePath: badge['imagePath'] as String,
                    userLevel: userLevel,
                    onTap: () {
                      handleBuyItem(int.parse(badge['points'] as String));
                    },
                  );
                },
              ),
              const SectionTitle(title: 'Vouchers'),
              HorizontalList(
                items: vouchers,
                itemBuilder: (context, voucher) {
                  return ShopItem(
                    title: voucher['title'] as String,
                    points: voucher['points'] as String,
                    level: voucher['level'] as int,
                    imagePath: voucher['imagePath'] as String,
                    userLevel: userLevel,
                    onTap: () {
                      handleBuyItem(int.parse(voucher['points'] as String));
                    },
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
