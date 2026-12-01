
import 'package:flutter/material.dart';
import 'login_screen.dart';

class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const Color background = Color(0xFF06130E);
  static const Color card = Color(0xFF10231A);
  static const Color green = Color(0xFF16E58A);
  static const Color muted = Color(0xFF91A69A);

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: background,
      appBar: AppBar(
        backgroundColor: background,
        elevation: 0,
        title: const Text(
          'My Profile',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const SizedBox(height: 15),

            // PROFILE AVATAR
            Container(
              height: 105,
              width: 105,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: card,
                border: Border.all(
                  color: green,
                  width: 2,
                ),
              ),
              child: const Icon(
                Icons.person,
                color: green,
                size: 60,
              ),
            ),

            const SizedBox(height: 15),

            const Text(
              'Football Analyst',
              style: TextStyle(
                color: Colors.white,
                fontSize: 21,
                fontWeight: FontWeight.bold,
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              'FootVision AI Member',
              style: TextStyle(
                color: muted,
                fontSize: 13,
              ),
            ),

            const SizedBox(height: 30),

            // ACCOUNT SECTION
            sectionTitle('Account'),

            const SizedBox(height: 12),

            profileTile(
              Icons.person_outline,
              'Edit Profile',
              'Manage your personal information',
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Edit Profile coming soon'),
                  ),
                );
              },
            ),

            profileTile(
              Icons.lock_outline,
              'Change Password',
              'Update your account password',
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Change Password coming soon'),
                  ),
                );
              },
            ),

            const SizedBox(height: 25),

            // SETTINGS
            sectionTitle('Settings'),

            const SizedBox(height: 12),

            profileTile(
              Icons.notifications_outlined,
              'Notifications',
              'Notification preferences',
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Notifications coming soon'),
                  ),
                );
              },
            ),

            profileTile(
              Icons.help_outline,
              'Help & Support',
              'Get help using FootVision AI',
              () {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(
                    content: Text('Help & Support coming soon'),
                  ),
                );
              },
            ),

            profileTile(
              Icons.info_outline,
              'About FootVision AI',
              'Version 1.0.0',
              () {
                showAboutDialog(
                  context: context,
                  applicationName: 'FootVision AI',
                  applicationVersion: '1.0.0',
                  applicationLegalese:
                      'AI-Powered Football Player Performance & Tactical Intelligence System',
                );
              },
            ),

            const SizedBox(height: 30),

            // LOGOUT
            SizedBox(
              width: double.infinity,
              height: 52,
              child: OutlinedButton.icon(
                onPressed: () {
                  showDialog(
                    context: context,
                    builder: (dialogContext) {
                      return AlertDialog(
                        backgroundColor: card,
                        title: const Text(
                          'Logout',
                          style: TextStyle(color: Colors.white),
                        ),
                        content: const Text(
                          'Are you sure you want to logout?',
                          style: TextStyle(color: muted),
                        ),
                        actions: [
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                            },
                            child: const Text(
                              'Cancel',
                              style: TextStyle(color: muted),
                            ),
                          ),
                          TextButton(
                            onPressed: () {
                              Navigator.pop(dialogContext);
                              Navigator.of(context)
                                  .pushAndRemoveUntil(
                                MaterialPageRoute(
                                  builder: (_) =>
                                      const LoginScreen(),
                                ),
                                (route) => false,
                              );
                            },
                            child: const Text(
                              'Logout',
                              style: TextStyle(color: green),
                            ),
                          ),
                        ],
                      );
                    },
                  );
                },
                icon: const Icon(Icons.logout, color: green),
                label: const Text(
                  'Logout',
                  style: TextStyle(
                    color: green,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                style: OutlinedButton.styleFrom(
                  side: const BorderSide(color: green),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(13),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              'FOOTVISION AI • VERSION 1.0.0',
              style: TextStyle(
                color: Colors.white30,
                fontSize: 10,
                letterSpacing: 1.5,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget sectionTitle(String title) {
    return Align(
      alignment: Alignment.centerLeft,
      child: Text(
        title,
        style: const TextStyle(
          color: green,
          fontSize: 16,
          fontWeight: FontWeight.bold,
        ),
      ),
    );
  }

  Widget profileTile(
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      decoration: BoxDecoration(
        color: card,
        borderRadius: BorderRadius.circular(14),
      ),
      child: ListTile(
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 15,
          vertical: 5,
        ),
        leading: Icon(icon, color: green, size: 25),
        title: Text(
          title,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w600,
            fontSize: 14,
          ),
        ),
        subtitle: Text(
          subtitle,
          style: const TextStyle(
            color: muted,
            fontSize: 11,
          ),
        ),
        trailing: const Icon(
          Icons.arrow_forward_ios,
          color: muted,
          size: 14,
        ),
      ),
    );
  }
}
