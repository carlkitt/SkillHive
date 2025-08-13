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

      // Fetch user inventory
      final inventoryRes = await http.get(
        Uri.parse('${dotenv.env['API_BASE_URL']}/api/inventory/$userId'),
      );
      List userInventory = [];
      if (inventoryRes.statusCode == 200) {
        final invData = jsonDecode(inventoryRes.body);
        // Flatten all categories into one list for easy lookup
        userInventory = [
          ...(invData['borders'] ?? []),
          ...(invData['badges'] ?? []),
          ...(invData['vouchers'] ?? []),
        ];
      }

      // Helper to check if item is owned
      bool isOwned(dynamic item, String category) {
        final itemId = item['id'] ?? item['item_id'];
        return userInventory.any(
          (inv) =>
              (inv['item_id'] == itemId ||
                  inv['item_id'].toString() == itemId.toString()) &&
              (inv['type'] == category || inv['category'] == category),
        );
      }

      // Add 'owned' flag to each shop item
      List borders =
          (jsonDecode(bordersRes.body) as List).map((item) {
            return {...item, 'owned': isOwned(item, 'border')};
          }).toList();
      List badges =
          (jsonDecode(badgesRes.body) as List).map((item) {
            return {...item, 'owned': isOwned(item, 'badge')};
          }).toList();
      List vouchers =
          (jsonDecode(vouchersRes.body) as List).map((item) {
            return {...item, 'owned': isOwned(item, 'voucher')};
          }).toList();

      if (bordersRes.statusCode == 200 &&
          badgesRes.statusCode == 200 &&
          vouchersRes.statusCode == 200) {
        return {
          'borders': borders,
          'badges': badges,
          'vouchers': vouchers,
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

            Future<void> addToInventory(String userId, int itemId) async {
              final response = await http.post(
                Uri.parse('${dotenv.env['API_BASE_URL']}/api/inventory/add'),
                headers: {'Content-Type': 'application/json'},
                body: jsonEncode({'user_id': userId, 'item_id': itemId}),
              );
              print(
                'Add to inventory response: \\nStatus: \\${response.statusCode} \\nBody: \\${response.body}',
              );
            }

            void handleBuyItem(int cost, {int? itemId}) async {
              if (userPoints >= cost) {
                bool success = await deductPoints(userId, cost);
                if (success) {
                  if (itemId != null) {
                    await addToInventory(userId, itemId);
                  }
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
                            print(
                              'Border: \\${border['name']} | owned: \\${border['owned']} | id: \\${border['id'] ?? border['item_id']}',
                            );
                            return ShopItem(
                              title: border['name'].toString(),
                              points: border['cost'].toString(),
                              level: border['level_required'] ?? 0,
                              imagePath: border['image_url'] ?? '',
                              userLevel: userLevel,
                              owned: border['owned'] == true,
                              onTap: () {
                                handleBuyItem(
                                  border['cost'] ?? 0,
                                  itemId: border['id'] ?? border['item_id'],
                                );
                              },
                            );
                          },
                        ),
                        const SectionTitle(title: 'Badges'),
                        HorizontalList(
                          items: badges,
                          itemBuilder: (context, badge) {
                            print(
                              'Badge: \\${badge['name']} | owned: \\${badge['owned']} | id: \\${badge['id'] ?? badge['item_id']}',
                            );
                            return ShopItem(
                              title: badge['name'].toString(),
                              points: badge['cost'].toString(),
                              level: badge['level_required'] ?? 0,
                              imagePath: badge['image_url'] ?? '',
                              userLevel: userLevel,
                              owned: badge['owned'] == true,
                              onTap: () {
                                handleBuyItem(
                                  badge['cost'] ?? 0,
                                  itemId: badge['id'] ?? badge['item_id'],
                                );
                              },
                            );
                          },
                        ),
                        const SectionTitle(title: 'Vouchers'),
                        HorizontalList(
                          items: vouchers,
                          itemBuilder: (context, voucher) {
                            print(
                              'Voucher: \\${voucher['name']} | owned: \\${voucher['owned']} | id: \\${voucher['id'] ?? voucher['item_id']}',
                            );
                            return ShopItem(
                              title: voucher['name'].toString(),
                              points: voucher['cost'].toString(),
                              level: voucher['level_required'] ?? 0,
                              imagePath: voucher['image_url'] ?? '',
                              userLevel: userLevel,
                              owned: voucher['owned'] == true,
                              onTap: () {
                                handleBuyItem(
                                  voucher['cost'] ?? 0,
                                  itemId: voucher['id'] ?? voucher['item_id'],
                                );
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
