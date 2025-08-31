import 'package:flutter/material.dart';
import 'package:skillhive/data/learner_profile.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:skillhive/widgets/remote_asset.dart';

class SearchResults extends StatelessWidget {
  final List<Map<String, dynamic>> searchResults;

  const SearchResults({Key? key, required this.searchResults})
    : super(key: key);

  @override
  Widget build(BuildContext context) {
    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      padding: const EdgeInsets.symmetric(horizontal: 16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 16,
        mainAxisSpacing: 16,
        childAspectRatio: 0.8,
      ),
      itemCount: searchResults.length,
      itemBuilder: (context, index) {
        final result = searchResults[index];
        final title = (result['title'] ?? '').toString();
        final image =
            (result['image'] ??
                    'assets/images/mainpage_pictures/place_holder.png')
                .toString();
        final price = (result['price'] ?? '').toString();
        final tutor = (result['tutor'] ?? '').toString();
        final tutorImage = (result['tutorImage'] ?? '').toString();

        return _buildSearchCard(
          context,
          title,
          price,
          tutor,
          tutorImage,
          image,
          () {},
        );
      },
    );
  }

  Widget _buildSearchCard(
    BuildContext context,
    String title,
    String price,
    String tutor,
    String tutorImage,
    String image,
    VoidCallback onTap,
  ) {
    final backendBase = dotenv.env['API_BASE_URL'] ?? 'http://localhost:3000';

    return Material(
      color: Colors.transparent,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        splashColor: Colors.yellow.withOpacity(0.3),
        child: Card(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          elevation: 4,
          margin: EdgeInsets.zero,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(12),
                  ),
                  child: SizedBox(
                    width: double.infinity,
                    height: double.infinity,
                    child: RemoteAsset(
                      image,
                      width: double.infinity,
                      height: double.infinity,
                      fit: BoxFit.cover,
                      backendBase: backendBase,
                    ),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Text(
                  title,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    fontSize: 14,
                  ),
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8.0),
                child: Text(
                  price,
                  style: const TextStyle(color: Colors.green, fontSize: 12),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(8.0),
                child: Row(
                  children: [
                    ClipOval(
                      child: SizedBox(
                        width: 24,
                        height: 24,
                        child:
                            (tutorImage.isNotEmpty && tutorImage != 'NULL')
                                ? RemoteAsset(
                                  tutorImage,
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.cover,
                                  backendBase: backendBase,
                                )
                                : Image.asset(
                                  learnerProfilePicture,
                                  width: 24,
                                  height: 24,
                                  fit: BoxFit.cover,
                                ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        tutor,
                        style: const TextStyle(fontSize: 12),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
