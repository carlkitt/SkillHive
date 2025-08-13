import 'package:flutter/material.dart';
import 'widgets/user_profile_section.dart';
import 'widgets/section_title.dart';
import 'widgets/horizontal_list.dart';
import 'widgets/shop_item.dart';
import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';

class UserInventoryScreen extends StatefulWidget {
  const UserInventoryScreen({Key? key}) : super(key: key);

  @override
  State<UserInventoryScreen> createState() => _UserInventoryScreenState();
}

class _UserInventoryScreenState extends State<UserInventoryScreen> {
  Future<void> setItemOnUse(
    int userId,
    int inventoryId,
    String category,
  ) async {
    // Set all items in this category to on_use = 0, then set the selected one to 1
    final apiBase = dotenv.env['API_BASE_URL'];
    await http.post(
      Uri.parse('$apiBase/api/inventory/set_on_use'),
      headers: {'Content-Type': 'application/json'},
      body: jsonEncode({
        'user_id': userId,
        'inventory_id': inventoryId,
        'category': category,
      }),
    );
    setState(() {}); // Refresh UI
  }

  Future<String?> getUserIdFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('user_id');
  }

  Future<Map<String, dynamic>> fetchUserInventory(String userId) async {
    final response = await http.get(
      Uri.parse('${dotenv.env['API_BASE_URL']}/api/inventory/$userId'),
    );
    if (response.statusCode == 200) {
      return jsonDecode(response.body);
    } else {
      throw Exception('Failed to load user inventory');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: SafeArea(
        child: FutureBuilder<String?>(
          future: getUserIdFromPrefs(),
          builder: (context, userIdSnapshot) {
            if (userIdSnapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            } else if (userIdSnapshot.hasError || userIdSnapshot.data == null) {
              return Center(child: Text('Error: User not logged in'));
            }
            final userId = userIdSnapshot.data!;
            return FutureBuilder<Map<String, dynamic>>(
              future: fetchUserInventory(userId),
              builder: (context, snapshot) {
                if (snapshot.connectionState == ConnectionState.waiting) {
                  return const Center(child: CircularProgressIndicator());
                } else if (snapshot.hasError) {
                  return Center(child: Text('Error: \\${snapshot.error}'));
                }
                List<dynamic> borders = List.from(
                  snapshot.data?['borders'] ?? [],
                );
                List<dynamic> badges = List.from(
                  snapshot.data?['badges'] ?? [],
                );
                final vouchers = snapshot.data?['vouchers'] ?? [];
                // Sort so on_use=1 is first
                borders.sort(
                  (a, b) => (b['on_use'] ?? 0).compareTo(a['on_use'] ?? 0),
                );
                badges.sort(
                  (a, b) => (b['on_use'] ?? 0).compareTo(a['on_use'] ?? 0),
                );
                String defaultImage = 'assets/images/shop_items/default.png';
                return Column(
                  children: [
                    Expanded(
                      child: SingleChildScrollView(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const UserProfileSection(),
                            const SectionTitle(title: 'Your Borders'),
                            HorizontalList(
                              items: borders,
                              itemBuilder: (context, item) {
                                final isActive = (item['on_use'] ?? 0) == 1;
                                return Stack(
                                  children: [
                                    ShopItem(
                                      title:
                                          item['name']?.toString() ?? 'Border',
                                      points: item['cost']?.toString() ?? '',
                                      imagePath:
                                          (item['image_url'] != null &&
                                                  item['image_url']
                                                      .toString()
                                                      .isNotEmpty)
                                              ? item['image_url']
                                              : defaultImage,
                                      userLevel: item['user_level'] ?? 0,
                                      onTap: () {
                                        setItemOnUse(
                                          int.parse(item['user_id'].toString()),
                                          int.parse(
                                            item['inventory_id'].toString(),
                                          ),
                                          'border',
                                        );
                                      },
                                    ),
                                    if (isActive)
                                      Positioned(
                                        top: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Text(
                                            'In Use',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SectionTitle(title: 'Your Badges'),
                            HorizontalList(
                              items: badges,
                              itemBuilder: (context, item) {
                                final isActive = (item['on_use'] ?? 0) == 1;
                                return Stack(
                                  children: [
                                    ShopItem(
                                      title:
                                          item['name']?.toString() ?? 'Badge',
                                      points: item['cost']?.toString() ?? '',
                                      imagePath:
                                          (item['image_url'] != null &&
                                                  item['image_url']
                                                      .toString()
                                                      .isNotEmpty)
                                              ? item['image_url']
                                              : defaultImage,
                                      userLevel: item['user_level'] ?? 0,
                                      onTap: () {
                                        setItemOnUse(
                                          int.parse(item['user_id'].toString()),
                                          int.parse(
                                            item['inventory_id'].toString(),
                                          ),
                                          'badge',
                                        );
                                      },
                                    ),
                                    if (isActive)
                                      Positioned(
                                        top: 0,
                                        right: 0,
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 6,
                                            vertical: 2,
                                          ),
                                          decoration: BoxDecoration(
                                            color: Colors.green,
                                            borderRadius: BorderRadius.circular(
                                              8,
                                            ),
                                          ),
                                          child: const Text(
                                            'In Use',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 10,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ),
                                      ),
                                  ],
                                );
                              },
                            ),
                            const SectionTitle(title: 'Your Vouchers'),
                            HorizontalList(
                              items: vouchers,
                              itemBuilder: (context, item) {
                                return ShopItem(
                                  title: item['name']?.toString() ?? 'Voucher',
                                  points: item['cost']?.toString() ?? '',
                                  // level removed
                                  imagePath:
                                      (item['image_url'] != null &&
                                              item['image_url']
                                                  .toString()
                                                  .isNotEmpty)
                                          ? item['image_url']
                                          : defaultImage,
                                  userLevel: item['user_level'] ?? 0,
                                  onTap: () {},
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
            );
          },
        ),
      ),
    );
  }
}
