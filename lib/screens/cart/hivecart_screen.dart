import 'package:flutter/material.dart';
import '../../data/mock_cart_sessions.dart'; // Import the mock data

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
    selected = List.filled(cartSessions.length, false);
  }

  int get selectedCount => selected.where((v) => v).length;

  @override
  Widget build(BuildContext context) {
    // Ensure selected list always matches the session count
    if (selected.length != cartSessions.length) {
      selected = List.filled(cartSessions.length, false);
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
                  '(${cartSessions.length})',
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
              itemCount: cartSessions.length,
              separatorBuilder: (_, __) => SizedBox(height: 10),
              itemBuilder: (context, index) {
                final session = cartSessions[index];
                return CartSessionCard(
                  session: session,
                  isEditMode: isEditMode,
                  selected: selected[index],
                  onSelected: (val) {
                    setState(() {
                      selected[index] = val;
                    });
                  },
                  onDelete: () {
                    setState(() {
                      cartSessions.removeAt(index);
                      selected.removeAt(index);
                    });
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
                              ? () {
                                setState(() {
                                  for (
                                    int i = selected.length - 1;
                                    i >= 0;
                                    i--
                                  ) {
                                    if (selected[i]) {
                                      cartSessions.removeAt(i);
                                      selected.removeAt(i);
                                    }
                                  }
                                  if (cartSessions.isEmpty) isEditMode = false;
                                });
                              }
                              : null,
                      child: Text('Delete'),
                    ),
                  ],
                ),
              )
              : null,
    );
  }
}

class CartSessionCard extends StatelessWidget {
  final Map<String, dynamic> session;
  final bool isEditMode;
  final bool selected;
  final ValueChanged<bool> onSelected;
  final VoidCallback onDelete;

  const CartSessionCard({
    Key? key,
    required this.session,
    required this.isEditMode,
    required this.selected,
    required this.onSelected,
    required this.onDelete,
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
                            onPressed: () {
                              showModalBottomSheet(
                                context: context,
                                isScrollControlled: true,
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.vertical(
                                    top: Radius.circular(18),
                                  ),
                                ),
                                builder: (context) {
                                  return Padding(
                                    padding: const EdgeInsets.only(
                                      left: 16,
                                      right: 16,
                                      top: 16,
                                      bottom: 24,
                                    ),
                                    child: Column(
                                      mainAxisSize: MainAxisSize.min,
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Row(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            Container(
                                              width: 60,
                                              height: 60,
                                              decoration: BoxDecoration(
                                                border: Border.all(
                                                  color: Colors.black,
                                                  width: 2,
                                                ),
                                                borderRadius:
                                                    BorderRadius.circular(8),
                                                color: Colors.white,
                                              ),
                                              child:
                                                  session['image'] != null
                                                      ? ClipRRect(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              6,
                                                            ),
                                                        child: Image.network(
                                                          session['image'],
                                                          fit: BoxFit.cover,
                                                        ),
                                                      )
                                                      : Icon(
                                                        Icons.image,
                                                        size: 40,
                                                        color: Colors.grey,
                                                      ),
                                            ),
                                            SizedBox(width: 12),
                                            Expanded(
                                              child: Column(
                                                crossAxisAlignment:
                                                    CrossAxisAlignment.start,
                                                children: [
                                                  Text(
                                                    session['sessionName'],
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 18,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  SizedBox(height: 2),
                                                  Text(
                                                    session['tutorName'],
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.w600,
                                                      fontSize: 15,
                                                    ),
                                                    maxLines: 1,
                                                    overflow:
                                                        TextOverflow.ellipsis,
                                                  ),
                                                  SizedBox(height: 2),
                                                  Text(
                                                    '₱${session['price']}',
                                                    style: TextStyle(
                                                      fontWeight:
                                                          FontWeight.bold,
                                                      fontSize: 16,
                                                      color: Colors.black,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 12),
                                        Divider(thickness: 1),
                                        SizedBox(height: 4),
                                        Text(
                                          'Available Time',
                                          style: TextStyle(
                                            fontWeight: FontWeight.w600,
                                            fontSize: 14,
                                          ),
                                        ),
                                        SizedBox(height: 8),
                                        Wrap(
                                          spacing: 8,
                                          runSpacing: 8,
                                          children: [
                                            _timeChip(
                                              'Mon, 11:40 AM - 12:40(2)',
                                            ),
                                            _timeChip(
                                              'Tue, 09:00 AM - 10:00 AM (4)',
                                            ),
                                            _timeChip('Fri, 6:00 PM - 7:00 PM'),
                                            _timeChip(
                                              'Thur, 9:00 AM - 10:00 AM',
                                            ),
                                          ],
                                        ),
                                        SizedBox(height: 18),
                                        Divider(thickness: 1),
                                        SizedBox(height: 8),
                                        SizedBox(
                                          width: double.infinity,
                                          child: ElevatedButton(
                                            style: ElevatedButton.styleFrom(
                                              backgroundColor: Colors.amber,
                                              foregroundColor: Colors.black,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(6),
                                              ),
                                              padding: EdgeInsets.symmetric(
                                                vertical: 10,
                                              ),
                                            ),
                                            onPressed: () {
                                              Navigator.of(context).pop();
                                              // Add booking logic here if needed
                                            },
                                            child: Text(
                                              'Book',
                                              style: TextStyle(
                                                fontWeight: FontWeight.bold,
                                                fontSize: 22,
                                                letterSpacing: 2,
                                              ),
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  );
                                },
                              );
                            },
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

// Add this helper widget at the end of the file (outside the class)
Widget _timeChip(String label) {
  return Container(
    padding: EdgeInsets.symmetric(horizontal: 12, vertical: 8),
    decoration: BoxDecoration(
      color: Colors.grey[300],
      borderRadius: BorderRadius.circular(8),
    ),
    child: Text(label, style: TextStyle(fontSize: 13, color: Colors.black87)),
  );
}
