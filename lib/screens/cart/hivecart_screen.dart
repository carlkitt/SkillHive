import 'package:flutter/material.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import '../../data/mock_cart_sessions.dart'; // kept as initial fallback if empty
import 'package:provider/provider.dart';
import '../../providers/cart_provider.dart';
import '../../services/hive_cart_repository.dart';
import 'book_session_sheet.dart'; // <-- Add this import

class HiveCartScreen extends StatefulWidget {
  @override
  _HiveCartScreenState createState() => _HiveCartScreenState();
}

class _HiveCartScreenState extends State<HiveCartScreen> {
  bool isEditMode = false;
  List<bool> selected = [];

  @override
  void initState() {
    super.initState();
    // load provider's cart
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final provider = Provider.of<CartProvider>(context, listen: false);
      provider.load();
    });
  }

  Future<void> _saveFallbackCart() async {
    await HiveCartRepository.save(cartSessions);
  }

  int get selectedCount => selected.where((v) => v).length;

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<CartProvider>(context);
    final items = provider.items.isNotEmpty ? provider.items : cartSessions;
    if (selected.length != items.length) {
      selected = List.filled(items.length, false);
    }

    // Bottom bar sizing
    final double bottomBarHeight = 96.0;
    final double sysInset = MediaQuery.of(context).padding.bottom;
    // Larger safety buffer to avoid clipping on devices with gesture nav / large system insets
    final double extraBuffer = 96.0;
    final double listBottomPadding = bottomBarHeight + sysInset + extraBuffer;

    Widget? bottomBar;
    if (items.isNotEmpty) {
      // build children list based on mode to avoid collection-if/spread complexities
      List<Widget> barChildren;
      if (isEditMode) {
        barChildren = [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.grey.shade200,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed: () {
              setState(() {
                final allSelected = selected.every((v) => v);
                selected = List.filled(selected.length, !allSelected);
              });
            },
            child: const Text('Select All'),
          ),
          const Spacer(),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed:
                selected.any((v) => v)
                    ? () async {
                      final toRemove = <int>[];
                      for (int i = 0; i < selected.length; i++) {
                        if (selected[i]) toRemove.add(i);
                      }
                      toRemove.sort((a, b) => b.compareTo(a));
                      if (provider.items.isNotEmpty) {
                        for (final i in toRemove) {
                          await provider.removeAt(i);
                        }
                      } else {
                        setState(() {
                          for (final i in toRemove) cartSessions.removeAt(i);
                        });
                        await _saveFallbackCart();
                      }
                      setState(() {
                        final len =
                            provider.items.isNotEmpty
                                ? provider.items.length
                                : cartSessions.length;
                        selected = List.filled(len, false);
                        if (len == 0) isEditMode = false;
                      });
                    }
                    : null,
            child: const Text('Delete'),
          ),
        ];
      } else {
        barChildren = [
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red.shade400,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 12),
            ),
            onPressed: () => _confirmClear(context, provider),
            child: const Text('Clear Cart'),
          ),
          const Spacer(),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.amber,
              foregroundColor: Colors.black,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
            ),
            onPressed: () => _checkout(context, provider),
            child: const Text('Checkout'),
          ),
        ];
      }

      bottomBar = SizedBox(
        height: bottomBarHeight + sysInset,
        child: SafeArea(
          top: false,
          child: Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            height: bottomBarHeight,
            child: Row(children: barChildren),
          ),
        ),
      );
    } else {
      bottomBar = null;
    }

    return Scaffold(
      backgroundColor: const Color(0xFFF6F6F6),
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            color: const Color(0xFFFFC107),
            child: Row(
              children: [
                IconButton(
                  icon: const Icon(Icons.arrow_back, color: Colors.black),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                const SizedBox(width: 4),
                const Text(
                  'HiveCart',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                const SizedBox(width: 4),
                Text(
                  '(${items.length})',
                  style: const TextStyle(fontSize: 20, color: Colors.black),
                ),
                const Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      isEditMode = !isEditMode;
                      if (!isEditMode)
                        selected = List.filled(items.length, false);
                    });
                  },
                  child: const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      'Edit',
                      style: TextStyle(fontWeight: FontWeight.w500),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          Divider(height: 1, thickness: 1, color: Colors.grey[300]),
          Expanded(
            child: Padding(
              // outer guard padding
              padding: const EdgeInsets.only(bottom: 8),
              child: ListView.separated(
                padding: EdgeInsets.fromLTRB(8, 8, 8, listBottomPadding),
                itemCount: items.length,
                separatorBuilder: (_, __) => const SizedBox(height: 10),
                itemBuilder: (context, index) {
                  final session = items[index];
                  return CartSessionCard(
                    session: session,
                    isEditMode: isEditMode,
                    selected: selected[index],
                    onSelected: (val) {
                      setState(() {
                        selected[index] = val;
                      });
                    },
                    onDelete: () async {
                      if (provider.items.isNotEmpty) {
                        await provider.removeAt(index);
                        setState(() {
                          selected.removeAt(index);
                        });
                      } else {
                        setState(() {
                          cartSessions.removeAt(index);
                          selected.removeAt(index);
                        });
                        await _saveFallbackCart();
                      }
                    },
                    onBook: () {
                      final wrapped = Map<String, dynamic>.from(session);
                      wrapped['session_id'] =
                          wrapped['session_id'] ??
                          wrapped['id'] ??
                          wrapped['sessionId'];
                      showBookSessionSheet(context, wrapped);
                    },
                  );
                },
              ),
            ),
          ),
        ],
      ),
      bottomNavigationBar: bottomBar,
    );
  }

  Future<void> _confirmClear(
    BuildContext context,
    CartProvider provider,
  ) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Clear cart?'),
            content: const Text(
              'This will remove all items from your local cart.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Clear'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      if (provider.items.isNotEmpty) {
        await provider.clear();
      } else {
        setState(() {
          cartSessions.clear();
          selected = [];
        });
        await HiveCartRepository.save([]);
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Cart cleared')));
      }
    }
  }

  Future<void> _checkout(BuildContext context, CartProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: const Text('Proceed to checkout?'),
            content: const Text(
              'This will clear your local cart after checkout.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: const Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: const Text('Proceed'),
              ),
            ],
          ),
    );

    if (confirm == true) {
      if (provider.items.isNotEmpty) {
        await provider.clear();
      } else {
        setState(() {
          cartSessions.clear();
          selected = [];
        });
        await HiveCartRepository.save([]);
      }
      if (mounted) {
        setState(() {});
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(const SnackBar(content: Text('Checkout complete')));
      }
    }
  }
}

class CartSessionCard extends StatelessWidget {
  final Map<String, dynamic> session;
  final bool isEditMode;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback onDelete;
  final VoidCallback? onBook;

  const CartSessionCard({
    Key? key,
    required this.session,
    required this.isEditMode,
    required this.selected,
    required this.onSelected,
    required this.onDelete,
    this.onBook,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final sessionName =
        (session['sessionName'] ??
                session['session_name'] ??
                session['title'] ??
                '')
            .toString();
    final tutorName =
        (session['tutorName'] ??
                session['tutor_name'] ??
                session['tutorName'] ??
                '')
            .toString();
    final courseStr = (session['course'] ?? '').toString();
    final specializationStr = (session['specialization'] ?? '').toString();
    final yearStr = (session['year'] ?? '').toString();
    final priceStr = (session['price'] ?? session['cost'] ?? '').toString();
    final imageUrl =
        (session['image'] ?? session['image_url'] ?? session['imageUrl'])
            ?.toString() ??
        '';
    // Resolve tutor picture from multiple possible keys and normalize common path formats
    String? rawTutorPic =
        (session['tutorPic'] ??
                session['tutor_pic'] ??
                session['tutorPicture'] ??
                session['tutor_profile_url'] ??
                session['tutor_profile'] ??
                session['profile_pic_url'] ??
                session['profile_pic'])
            ?.toString();
    String? tutorPic;
    if (rawTutorPic != null) {
      rawTutorPic = rawTutorPic.trim();
      // Normalize Windows backslashes to forward slashes (DB may contain Windows paths)
      rawTutorPic = rawTutorPic.replaceAll('\\', '/');
      // remove leading slash if present
      if (rawTutorPic.startsWith('/')) rawTutorPic = rawTutorPic.substring(1);
      // if the path already contains the assets folder, ensure it starts at 'assets/'
      final idx = rawTutorPic.indexOf('assets/');
      if (idx >= 0) {
        tutorPic = rawTutorPic.substring(idx);
      } else if (rawTutorPic.startsWith('http')) {
        // network URL
        tutorPic = rawTutorPic;
      } else if (rawTutorPic.contains('profile_icons') ||
          rawTutorPic.contains('mainpage_pictures') ||
          rawTutorPic.contains('images/')) {
        // common relative paths: prefix with assets/
        tutorPic = 'assets/' + rawTutorPic.replaceFirst(RegExp(r'^/+'), '');
      } else {
        // default: keep as-is and attempt network first, else treat as asset by prefixing assets/
        if (rawTutorPic.startsWith('http'))
          tutorPic = rawTutorPic;
        else
          tutorPic = 'assets/' + rawTutorPic;
      }

      // Debug: show what final path we're trying to load
      debugPrint('Resolved tutorPic: $tutorPic (raw: $rawTutorPic)');
    }

    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Container(
        // Ensure the card has enough vertical room for image + paddings +
        // button. Setting a slightly larger minHeight prevents the RenderFlex
        // from overflowing on the bottom (observed ~13px overflow).
        constraints: const BoxConstraints(minHeight: 140),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            if (isEditMode)
              Padding(
                padding: const EdgeInsets.only(left: 8.0),
                child: Checkbox(
                  value: selected,
                  onChanged: (val) => onSelected(val ?? false),
                ),
              ),
            Container(
              width: 80,
              height: 80,
              margin: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(8),
                color: Colors.grey.shade100,
              ),
              child:
                  imageUrl.isEmpty
                      ? Icon(Icons.image, color: Colors.grey[400], size: 40)
                      : ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(
                          imageUrl,
                          fit: BoxFit.cover,
                          errorBuilder:
                              (c, e, s) => Icon(
                                Icons.image,
                                color: Colors.grey[400],
                                size: 40,
                              ),
                        ),
                      ),
            ),
            const VerticalDivider(width: 1, thickness: 1, color: Colors.grey),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            sessionName,
                            style: const TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        if (session['chosen_slot'] != null)
                          Container(
                            margin: const EdgeInsets.only(left: 8),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green.shade700,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Text(
                              'Caught',
                              style: TextStyle(
                                color: Colors.white,
                                fontSize: 11,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                      ],
                    ),
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.amber, width: 2),
                            color: Colors.grey.shade200,
                          ),
                          child: Builder(
                            builder: (ctx) {
                              if (tutorPic == null || tutorPic.isEmpty) {
                                return const Icon(
                                  Icons.person,
                                  size: 20,
                                  color: Colors.grey,
                                );
                              }
                              final src = tutorPic;
                              // Asset image
                              if (src.startsWith('assets/')) {
                                final base =
                                    dotenv.env['API_BASE_URL'] ??
                                    'http://localhost:3000';
                                final url = '$base/$src';
                                return ClipOval(
                                  child: Image.network(
                                    url,
                                    width: 32,
                                    height: 32,
                                    fit: BoxFit.cover,
                                    errorBuilder: (c, e, s) {
                                      debugPrint(
                                        'Image.network failed to load: $url -> $e',
                                      );
                                      return ClipOval(
                                        child: Image.asset(
                                          src,
                                          width: 32,
                                          height: 32,
                                          fit: BoxFit.cover,
                                          errorBuilder:
                                              (c2, e2, s2) => const Icon(
                                                Icons.person,
                                                size: 20,
                                                color: Colors.grey,
                                              ),
                                        ),
                                      );
                                    },
                                  ),
                                );
                              }
                              // Network image
                              return ClipOval(
                                child: Image.network(
                                  src,
                                  width: 32,
                                  height: 32,
                                  fit: BoxFit.cover,
                                  errorBuilder: (c, e, s) {
                                    debugPrint(
                                      'Image.network failed to load: $src -> $e',
                                    );
                                    return const Icon(
                                      Icons.person,
                                      size: 20,
                                      color: Colors.grey,
                                    );
                                  },
                                ),
                              );
                            },
                          ),
                        ),
                        const SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                tutorName,
                                style: const TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              if (session['chosen_slot'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    '${session['chosen_slot']['day'] ?? ''} • ${session['chosen_slot']['time'] ?? ''}',
                                    style: const TextStyle(
                                      fontSize: 12,
                                      color: Colors.black87,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              Text(
                                courseStr,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                specializationStr,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                yearStr,
                                style: const TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    Row(
                      children: [
                        Flexible(
                          child: Text(
                            '₱${priceStr}',
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 15,
                              color: Colors.black,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        const SizedBox(width: 8),
                        SizedBox(
                          height: 28,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: const EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 0,
                              ),
                              minimumSize: const Size(0, 28),
                            ),
                            onPressed: onBook ?? () {},
                            child: const Text(
                              'Book',
                              style: TextStyle(fontSize: 13),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
