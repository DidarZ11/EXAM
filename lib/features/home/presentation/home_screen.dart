import 'package:material_ui/material_ui.dart';

import '../../../core/config/app_config.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const Scaffold(
      backgroundColor: Color(0xFFF7F7F2),
      body: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DecoratedBox(
              decoration: BoxDecoration(
                color: Color(0xFFC2F657),
                borderRadius: BorderRadius.all(Radius.circular(26)),
              ),
              child: Padding(
                padding: EdgeInsets.all(20),
                child: Icon(
                  Icons.shopping_bag_outlined,
                  size: 52,
                  color: Color(0xFF161918),
                ),
              ),
            ),
            SizedBox(height: 14),
            Text(
              AppConfig.name,
              style: TextStyle(
                fontSize: 44,
                fontWeight: FontWeight.w900,
                letterSpacing: -2,
                color: Color(0xFF161918),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
