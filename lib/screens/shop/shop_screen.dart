import 'package:flutter/material.dart';
import 'widgets/user_profile_section.dart';
import 'widgets/section_title.dart';
import 'widgets/horizontal_list.dart';
import 'widgets/shop_item.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:skillhive/data/learner_profile.dart';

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

    Future<Map<String, List<dynamic>>> fetchShopData() async {
      final bordersRes = await http.get(
        Uri.parse('http://192.168.31.224:3000/api/shop/borders'),
      );
      final badgesRes = await http.get(
        Uri.parse('http://192.168.31.224:3000/api/shop/badges'),
      );
      final vouchersRes = await http.get(
        Uri.parse('http://192.168.31.224:3000/api/shop/vouchers'),
      );
      if (bordersRes.statusCode == 200 &&
          badgesRes.statusCode == 200 &&
          vouchersRes.statusCode == 200) {
        return {
          'borders': jsonDecode(bordersRes.body),
          'badges': jsonDecode(badgesRes.body),
          'vouchers': jsonDecode(vouchersRes.body),
        };
      } else {
        throw Exception('Failed to load shop data');
      }
    }

    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: SafeArea(
        child: FutureBuilder<Map<String, List<dynamic>>>(
          future: fetchShopData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: \\${snapshot.error}'));
            }
            final borders = snapshot.data?['borders'] ?? [];
            final badges = snapshot.data?['badges'] ?? [];
            final vouchers = snapshot.data?['vouchers'] ?? [];
            return SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const UserProfileSection(),
                  const SectionTitle(title: 'Profile Borders'),
                  HorizontalList(
                    items: borders,
                    itemBuilder: (context, border) {
                      return ShopItem(
                        title: border['name'].toString(),
                        points: border['cost'].toString(),
                        level: border['level_required'] ?? 0,
                        imagePath: border['image_url'] ?? '',
                        userLevel: userLevel,
                        onTap: () {
                          handleBuyItem(border['cost'] ?? 0);
                        },
                      );
                    },
                  ),
                  const SectionTitle(title: 'Badges'),
                  HorizontalList(
                    items: badges,
                    itemBuilder: (context, badge) {
                      return ShopItem(
                        title: badge['name'].toString(),
                        points: badge['cost'].toString(),
                        level: badge['level_required'] ?? 0,
                        imagePath: badge['image_url'] ?? '',
                        userLevel: userLevel,
                        onTap: () {
                          handleBuyItem(badge['cost'] ?? 0);
                        },
                      );
                    },
                  ),
                  const SectionTitle(title: 'Vouchers'),
                  HorizontalList(
                    items: vouchers,
                    itemBuilder: (context, voucher) {
                      return ShopItem(
                        title: voucher['name'].toString(),
                        points: voucher['cost'].toString(),
                        level: voucher['level_required'] ?? 0,
                        imagePath: voucher['image_url'] ?? '',
                        userLevel: userLevel,
                        onTap: () {
                          handleBuyItem(voucher['cost'] ?? 0);
                        },
                      );
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
