import 'package:flutter/material.dart';
import 'package:gomate/config/theme.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';

class AboutUsScreen extends StatefulWidget {
  const AboutUsScreen({super.key});

  @override
  State<AboutUsScreen> createState() => _AboutUsScreenState();
}

class _AboutUsScreenState extends State<AboutUsScreen> {
  String _version = "";

  @override
  void initState() {
    super.initState();
    _getVersionInfo();
  }

  Future<void> _getVersionInfo() async {
    try {
      final packageInfo = await PackageInfo.fromPlatform();
      setState(() {
        _version = "${packageInfo.version} (${packageInfo.buildNumber})";
      });
    } catch (e) {
      setState(() {
        _version = "1.0.1";
      });
    }
  }

  Future<void> _launchUrl(String url) async {
    try {
      await launchUrl(Uri.parse(url));
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text("Could not open $url")),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("About GoMate"),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // App Logo and Branding
              Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withOpacity(0.1),
                ),
                child: Column(
                  children: [
                    Image.asset(
                      "assets/images/gomate-logo-o.png",
                      height: 80,
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      "Connecting Drivers & Passengers",
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                        color: Colors.black87,
                      ),
                    ),
                  ],
                ),
              ),

              Padding(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // About Us Section
                    _buildInfoCard(
                      title: "About GoMate",
                      icon: Icons.info_outline,
                      content: const Text(
                        "GoMate is a revolutionary transportation app designed to make your travel experience seamless and enjoyable. Our mission is to provide safe, reliable, and affordable transportation options for everyone.",
                        style: TextStyle(fontSize: 15, height: 1.5),
                      ),
                    ),

                    // Features Section
                    _buildInfoCard(
                      title: "Our Features",
                      icon: Icons.star_outline,
                      content: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          _buildFeatureItem(
                              "Connect with drivers offering trips"),
                          _buildFeatureItem("Share your ride and split costs"),
                          _buildFeatureItem("Secure mobile payment options"),
                          _buildFeatureItem("Rate your travel experience"),
                          _buildFeatureItem("User-friendly interface"),
                        ],
                      ),
                    ),

                    // Vision Section
                    _buildInfoCard(
                      title: "Our Vision",
                      icon: Icons.visibility_outlined,
                      content: const Text(
                        "To be the leading transportation platform in the region, providing innovative solutions that enhance the travel experience while reducing costs and environmental impact through ride sharing.",
                        style: TextStyle(fontSize: 15, height: 1.5),
                      ),
                    ),

                    // Team Section
                    _buildInfoCard(
                      title: "Our Team",
                      icon: Icons.people_outline,
                      content: Column(
                        children: [
                          Row(
                            children: [
                              _buildTeamMember(
                                name: "MURUNGI ROBERT",
                                role: "Sales Manager",
                                email: "sales@gomate.com",
                              ),
                              const SizedBox(width: 12),
                              _buildTeamMember(
                                name: "Chance David",
                                role: "IT Support",
                                email: "support@gomate.com",
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),

                    // Social Media Links
                    _buildInfoCard(
                      title: "Connect With Us",
                      icon: Icons.share_outlined,
                      content: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                        children: [
                          _buildSocialButton(
                            icon: Icons.language,
                            label: "Website",
                            onTap: () => _launchUrl("https://gomate.com"),
                          ),
                          _buildSocialButton(
                            icon: Icons.facebook,
                            label: "Facebook",
                            onTap: () =>
                                _launchUrl("https://facebook.com/gomateapp"),
                          ),
                          _buildSocialButton(
                            icon: Icons.mail_outline,
                            label: "Email",
                            onTap: () => _launchUrl("mailto:info@gomate.com"),
                          ),
                        ],
                      ),
                    ),

                    // App Version
                    Center(
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 24),
                        child: Text(
                          "Version $_version",
                          style: TextStyle(
                            fontSize: 14,
                            color: Colors.grey[600],
                          ),
                        ),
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

  Widget _buildInfoCard({
    required String title,
    required IconData icon,
    required Widget content,
  }) {
    return Card(
      elevation: 2,
      margin: const EdgeInsets.only(bottom: 20),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  icon,
                  color: AppTheme.primaryOrange,
                  size: 24,
                ),
                const SizedBox(width: 12),
                Text(
                  title,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const Divider(height: 24),
            content,
          ],
        ),
      ),
    );
  }

  Widget _buildFeatureItem(String feature) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            Icons.check_circle,
            size: 16,
            color: Colors.green[600],
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              feature,
              style: const TextStyle(fontSize: 15),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTeamMember({
    required String name,
    required String role,
    required String email,
  }) {
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: Colors.grey[100],
          borderRadius: BorderRadius.circular(8),
        ),
        child: Column(
          children: [
            CircleAvatar(
              radius: 32,
              backgroundColor: AppTheme.primaryOrange.withOpacity(0.2),
              child: Text(
                name.substring(0, 1),
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: AppTheme.primaryOrange,
                ),
              ),
            ),
            const SizedBox(height: 8),
            Text(
              name,
              style: const TextStyle(
                fontWeight: FontWeight.bold,
                fontSize: 14,
              ),
              textAlign: TextAlign.center,
            ),
            Text(
              role,
              style: TextStyle(
                fontSize: 12,
                color: Colors.grey[700],
              ),
            ),
            const SizedBox(height: 4),
            Text(
              email,
              style: TextStyle(
                fontSize: 12,
                color: Colors.blue[700],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildSocialButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return InkWell(
      onTap: onTap,
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: AppTheme.primaryOrange.withOpacity(0.1),
              shape: BoxShape.circle,
            ),
            child: Icon(
              icon,
              color: AppTheme.primaryOrange,
              size: 24,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            label,
            style: const TextStyle(fontSize: 12),
          ),
        ],
      ),
    );
  }
}
