import 'package:flutter/material.dart';
// Use correct relative imports for your folder structure
import '../../../screens/shop/widgets/user_profile_section.dart';
import '../../../screens/shop/widgets/section_title.dart';
import '../../../screens/shop/widgets/horizontal_list.dart';
import '../../../screens/shop/widgets/shop_item.dart';
import '../../../data/shop_mock_data.dart';
import 'package:provider/provider.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';
import '../../../providers/cart_provider.dart';
// ...existing imports...

class ShopScreen extends StatelessWidget {
  const ShopScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[200],
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // User Profile Section
              const UserProfileSection(),
              const SectionTitle(title: 'Profile Borders'),
              HorizontalList(
                items: profileBorders,
                itemBuilder: (context, item) {
                  return ShopItem(
                    title: item['title'] ?? '',
                    points: item['points'] ?? '',
                    level: item['level'] ?? 0,
                    imagePath: item['imagePath'] ?? '',
                    userLevel: 0, // Provide actual userLevel if needed
                    onTap: () async {
                      final provider = Provider.of<CartProvider>(
                        context,
                        listen: false,
                      );
                      await provider.add({
                        'session_id':
                            item['id'] ??
                            DateTime.now().millisecondsSinceEpoch.toString(),
                        'sessionName': item['title'] ?? 'Item',
                        'tutorName': '',
                        'price': item['points'] ?? 0,
                        'image': item['imagePath'] ?? null,
                      });
                      Navigator.pushNamed(context, '/hivecart');
                    },
                  );
                },
              ),
              const SectionTitle(title: 'Badges'),
              HorizontalList(
                items: badges,
                itemBuilder: (context, item) {
                  return ShopItem(
                    title: item['title'] ?? '',
                    points: item['points'] ?? '',
                    level: item['level'] ?? 0,
                    imagePath: item['imagePath'] ?? '',
                    userLevel: 0, // Provide actual userLevel if needed
                    onTap: () {
                      // TODO: Handle item tap
                    },
                  );
                },
              ),
              const SectionTitle(title: 'Vouchers'),
              HorizontalList(
                items: vouchers,
                itemBuilder: (context, item) {
                  return ShopItem(
                    title: item['title'] ?? '',
                    points: item['points'] ?? '',
                    level: item['level'] ?? 0,
                    imagePath: item['imagePath'] ?? '',
                    userLevel: 0, // Provide actual userLevel if needed
                    onTap: () {
                      // TODO: Handle item tap
                    },
                  );
                },
              ),
              const SizedBox(height: 80),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Container(
        height: 60,
        decoration: const BoxDecoration(
          color: Colors.white,
          border: Border(top: BorderSide(color: Colors.black12, width: 1)),
        ),
        child: Row(
          children: [
            Expanded(
              flex: 1,
              child: InkWell(
                onTap: () {
                  // TODO: Start the Buzz action
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      children: [
                        Builder(
                          builder: (context) {
                            final base =
                                dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000';
                            final sep = base.endsWith('/') ? '' : '/';
                            return ImageIcon(
                              NetworkImage(
                                '$base${sep}assets/images/session_icons/start_the_buzz.png',
                              ),
                              color: Colors.black,
                              size: 26,
                            );
                          },
                        ),
                        // overlay badge removed: only backend icon will be shown
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      "Start the Buzz",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 1,
              child: InkWell(
                onTap: () {
                  // TODO: Catch the Skill action
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Stack(
                      alignment: Alignment.center,
                      children: [
                        Builder(
                          builder: (context) {
                            final base =
                                dotenv.env['API_BASE_URL'] ??
                                'http://localhost:3000';
                            final sep = base.endsWith('/') ? '' : '/';
                            return ImageIcon(
                              NetworkImage(
                                '$base${sep}assets/images/session_icons/catch_the_skill.png',
                              ),
                              color: Colors.black,
                              size: 32,
                            );
                          },
                        ),
                        // overlay badge removed: only backend icon will be shown
                      ],
                    ),
                    const SizedBox(height: 2),
                    const Text(
                      "Catch the Skill!",
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.green,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: InkWell(
                onTap: () {
                  // TODO: Navigate to requests or bookings
                },
                child: Container(
                  color: Colors.orange[700],
                  height: double.infinity,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: const [
                      Text(
                        "Requests / Bookings",
                        style: TextStyle(
                          fontSize: 13,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      SizedBox(height: 2),
                      Text(
                        "₱50",
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.white,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// Note: removed unused helper `getUserIdFromPrefs` which was flagged by analyzer.
