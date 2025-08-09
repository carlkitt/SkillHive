import 'package:flutter/material.dart';
import 'widgets/user_profile_section.dart';
import 'widgets/section_title.dart';
import 'widgets/horizontal_list.dart';
import 'widgets/shop_item.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class ShopScreen extends StatefulWidget {
  const ShopScreen({Key? key}) : super(key: key);

  @override
  State<ShopScreen> createState() => _ShopScreenState();
}

class _ShopScreenState extends State<ShopScreen> {
  @override
  Widget build(BuildContext context) {
    Future<String?> getUserIdFromPrefs() async {
      final prefs = await SharedPreferences.getInstance();
      return prefs.getString('user_id');
    }

    Future<Map<String, dynamic>> fetchUserStats(String userId) async {
      final response = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/user/$userId/stats'),
      );
      if (response.statusCode == 200) {
        return jsonDecode(response.body);
      } else {
        throw Exception('Failed to load user stats');
      }
    }

    Future<bool> deductPoints(String userId, int cost) async {
      final response = await http.post(
        Uri.parse(
          '${dotenv.env['API_BASE_URL']}/api/user/$userId/deduct_points',
        ),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({'cost': cost}),
      );
      if (response.statusCode == 200) {
        return true;
      } else {
        return false;
      }
    }

    Future<Map<String, dynamic>> fetchShopAndUserData() async {
      final prefs = await SharedPreferences.getInstance();
      final userId = prefs.getString('user_id');
      if (userId == null) throw Exception('User not logged in');

      final bordersRes = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/shop/borders'),
      );
      final badgesRes = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/shop/badges'),
      );
      final vouchersRes = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/shop/vouchers'),
      );
      final userStats = await fetchUserStats(userId);
      if (bordersRes.statusCode == 200 &&
          badgesRes.statusCode == 200 &&
          vouchersRes.statusCode == 200) {
        return {
          'borders': jsonDecode(bordersRes.body),
          'badges': jsonDecode(badgesRes.body),
          'vouchers': jsonDecode(vouchersRes.body),
          'userLevel': userStats['level'] ?? 0,
          'userPoints': userStats['points'] ?? 0,
          'userId': userId,
        };
      } else {
        throw Exception('Failed to load shop data');
      }
    }

    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: SafeArea(
        child: FutureBuilder<Map<String, dynamic>>(
          future: fetchShopAndUserData(),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: \\${snapshot.error}'));
            }
            final borders = snapshot.data?['borders'] ?? [];
            final badges = snapshot.data?['badges'] ?? [];
            final vouchers = snapshot.data?['vouchers'] ?? [];
            int userPoints = snapshot.data?['userPoints'] ?? 0;
            int userLevel = snapshot.data?['userLevel'] ?? 0;
            String userId = snapshot.data?['userId'] ?? '';

            void handleBuyItem(int cost) async {
              if (userPoints >= cost) {
                bool success = await deductPoints(userId, cost);
                if (success) {
                  // Refetch user stats to update both points and level
                  final userStats = await fetchUserStats(userId);
                  setState(() {
                    userPoints = userStats['points'] ?? userPoints;
                    userLevel = userStats['level'] ?? userLevel;
                  });
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Purchase successful!')),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Failed to deduct points!')),
                  );
                }
              } else {
                ScaffoldMessenger.of(
                  context,
                ).showSnackBar(SnackBar(content: Text('Not enough points!')));
              }
            }

            return Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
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
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
