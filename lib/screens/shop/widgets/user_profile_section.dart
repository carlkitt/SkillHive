import 'package:flutter/material.dart';

class UserProfileSection extends StatelessWidget {
  const UserProfileSection({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      color: Colors.yellow,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Row(
            children: [
              IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () {
                  Navigator.pop(context);
                },
              ),
              Stack(
                alignment: Alignment.center,
                children: [
                  Image.asset(
                    'assets/images/profile_icons/profile_boarder.png',
                    width: 60,
                    height: 60,
                    fit: BoxFit.cover,
                  ),
                  CircleAvatar(
                    radius: 25,
                    backgroundImage: AssetImage(
                      'assets/images/mainpage_pictures/profile_pic.png',
                    ),
                  ),
                  Positioned(
                    top: 4,
                    right: 4,
                    child: Image.asset(
                      'assets/images/profile_icons/badge.png',
                      width: 16,
                      height: 16,
                    ),
                  ),
                ],
              ),
            ],
          ),
          Column(
            children: [
              Image.asset(
                'assets/images/skillhive_logo.png',
                width: 50,
                height: 50,
              ),
            ],
          ),
        ],
      ),
    );
  }
}
