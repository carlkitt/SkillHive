import 'package:flutter/material.dart';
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
    // Ensure selected list always matches the session count (driven by provider)
    final provider = Provider.of<CartProvider>(context);
    final items = provider.items.isNotEmpty ? provider.items : cartSessions;
    if (selected.length != items.length) {
      selected = List.filled(items.length, false);
    }
    return Scaffold(
      backgroundColor: Color(0xFFF6F6F6),
      appBar: PreferredSize(
        preferredSize: Size.fromHeight(60),
        child: SafeArea(
          child: Container(
            color: Color(0xFFFFC107),
            child: Row(
              children: [
                IconButton(
                  icon: Icon(Icons.arrow_back, color: Colors.black),
                  onPressed: () => Navigator.of(context).pop(),
                ),
                SizedBox(width: 4),
                Text(
                  'HiveCart',
                  style: TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w600,
                    color: Colors.black,
                  ),
                ),
                SizedBox(width: 4),
                Text(
                  '(${items.length})',
                  style: TextStyle(fontSize: 20, color: Colors.black),
                ),
                Spacer(),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      isEditMode = !isEditMode;
                      if (!isEditMode) {
                        selected = List.filled(cartSessions.length, false);
                      }
                    });
                  },
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8.0),
                    child: Text(
                      'Edit',
                      style: TextStyle(
                        fontSize: 18,
                        color: Colors.black,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ),
                IconButton(
                  icon: Icon(Icons.message, color: Colors.black),
                  onPressed: () {
                    // Handle message icon tap
                  },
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
            child: ListView.separated(
              padding: EdgeInsets.all(8),
              itemCount: items.length,
              separatorBuilder: (_, __) => SizedBox(height: 10),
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
                    // ensure session map includes session_id for filtering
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
        ],
      ),
      bottomNavigationBar:
          isEditMode && cartSessions.isNotEmpty
              ? Container(
                color: Colors.white,
                padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                child: Row(
                  children: [
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.grey[200],
                        foregroundColor: Colors.black,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
                      ),
                      onPressed: () {
                        setState(() {
                          bool allSelected = selected.every((v) => v);
                          selected = List.filled(selected.length, !allSelected);
                        });
                      },
                      child: Text('Select All'),
                    ),
                    Spacer(),
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[400],
                        foregroundColor: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(20),
                        ),
                        padding: EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 10,
                        ),
                      ),
                      onPressed:
                          selected.any((v) => v)
                              ? () async {
                                // collect indices to remove
                                final toRemove = <int>[];
                                for (int i = 0; i < selected.length; i++) {
                                  if (selected[i]) toRemove.add(i);
                                }
                                // remove from highest to lowest to keep indices valid
                                toRemove.sort((a, b) => b.compareTo(a));
                                if (provider.items.isNotEmpty) {
                                  for (final i in toRemove) {
                                    await provider.removeAt(i);
                                  }
                                } else {
                                  setState(() {
                                    for (final i in toRemove) {
                                      cartSessions.removeAt(i);
                                    }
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
                      child: Text('Delete'),
                    ),
                  ],
                ),
              )
              : (items.isNotEmpty
                  ? Container(
                    color: Colors.white,
                    padding: EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                    child: Row(
                      children: [
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.red[400],
                            foregroundColor: Colors.white,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 12,
                            ),
                          ),
                          onPressed: () => _confirmClear(context, provider),
                          child: Text('Clear Cart'),
                        ),
                        Spacer(),
                        ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: Colors.amber,
                            foregroundColor: Colors.black,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(20),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: 24,
                              vertical: 12,
                            ),
                          ),
                          onPressed: () => _checkout(context, provider),
                          child: Text('Checkout'),
                        ),
                      ],
                    ),
                  )
                  : null),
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
            title: Text('Clear cart?'),
            content: Text('This will remove all items from your local cart.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text('Clear'),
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
        ).showSnackBar(SnackBar(content: Text('Cart cleared')));
      }
    }
  }

  Future<void> _checkout(BuildContext context, CartProvider provider) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text('Proceed to checkout?'),
            content: Text('This will clear your local cart after checkout.'),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(false),
                child: Text('Cancel'),
              ),
              TextButton(
                onPressed: () => Navigator.of(ctx).pop(true),
                child: Text('Proceed'),
              ),
            ],
          ),
    );
    if (confirm == true) {
      // NOTE: server booking not implemented here. We simply clear local cart to
      // represent a completed checkout. Integrate booking API here if needed.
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
        ).showSnackBar(SnackBar(content: Text('Checkout complete')));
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
    return Card(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      elevation: 0,
      margin: EdgeInsets.zero,
      child: Container(
        constraints: BoxConstraints(minHeight: 120, maxHeight: 140),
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
              width: 90,
              height: 90,
              margin: EdgeInsets.all(10),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                image: DecorationImage(
                  image: NetworkImage(session['image']),
                  fit: BoxFit.cover,
                ),
              ),
            ),
            VerticalDivider(width: 1, thickness: 1, color: Colors.grey[300]),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            session['sessionName'],
                            style: TextStyle(
                              fontWeight: FontWeight.w600,
                              fontSize: 15,
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                        ),
                        // Small 'Caught' badge when a chosen_slot exists
                        if (session['chosen_slot'] != null)
                          Container(
                            margin: EdgeInsets.only(left: 8),
                            padding: EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: Colors.green[700],
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: Text(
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
                        Stack(
                          clipBehavior: Clip.none,
                          children: [
                            Container(
                              width: 32,
                              height: 32,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: Colors.amber,
                                  width: 2,
                                ),
                                color: Colors.grey[200],
                              ),
                              child:
                                  session['tutorPic'] == null
                                      ? Icon(
                                        Icons.person,
                                        size: 20,
                                        color: Colors.grey,
                                      )
                                      : ClipOval(
                                        child: Image.network(
                                          session['tutorPic'],
                                          fit: BoxFit.cover,
                                        ),
                                      ),
                            ),
                            Positioned(
                              right: -2,
                              top: -2,
                              child: Container(
                                padding: EdgeInsets.all(1),
                                decoration: BoxDecoration(
                                  color: Colors.white,
                                  shape: BoxShape.circle,
                                ),
                                child: Icon(
                                  Icons.verified,
                                  color: Colors.amber,
                                  size: 12,
                                ),
                              ),
                            ),
                          ],
                        ),
                        SizedBox(width: 6),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                session['tutorName'],
                                style: TextStyle(
                                  fontWeight: FontWeight.w600,
                                  fontSize: 13,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              // show chosen slot day/time when present
                              if (session['chosen_slot'] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 4.0),
                                  child: Text(
                                    '${session['chosen_slot']['day'] ?? ''} • ${session['chosen_slot']['time'] ?? ''}',
                                    style: TextStyle(
                                      fontSize: 12,
                                      color: Colors.black87,
                                      fontStyle: FontStyle.italic,
                                    ),
                                  ),
                                ),
                              Text(
                                session['course'],
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.black87,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                session['specialization'],
                                style: TextStyle(
                                  fontSize: 10,
                                  color: Colors.black54,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                              Text(
                                session['year'],
                                style: TextStyle(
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
                        Text(
                          '₱${session['price']}',
                          style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 15,
                            color: Colors.black,
                          ),
                        ),
                        Spacer(),
                        SizedBox(
                          height: 28,
                          child: ElevatedButton(
                            style: ElevatedButton.styleFrom(
                              backgroundColor: Colors.amber,
                              foregroundColor: Colors.black,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(20),
                              ),
                              padding: EdgeInsets.symmetric(
                                horizontal: 16,
                                vertical: 0,
                              ),
                              minimumSize: Size(0, 28),
                            ),
                            onPressed: onBook ?? () {},
                            child: Text('Book', style: TextStyle(fontSize: 13)),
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

// (removed unused helper)
