import 'package:flutter/material.dart';
import 'package:gomate/config/theme.dart';
import 'package:url_launcher/url_launcher.dart';

class HelpAndSupportScreen extends StatelessWidget {
  const HelpAndSupportScreen({super.key});

  Future<void> _launchUrl(String url) async {
    final Uri uri = Uri.parse(url);
    if (!await launchUrl(uri)) {
      throw Exception('Could not launch $url');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Help and Support"),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Header
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppTheme.primaryOrange.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Row(
                  children: [
                    Icon(
                      Icons.support_agent,
                      size: 40,
                      color: AppTheme.primaryOrange,
                    ),
                    SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            "We're here to help",
                            style: TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          SizedBox(height: 4),
                          Text(
                            "Contact our support team for any questions or issues",
                            style: TextStyle(fontSize: 14),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // Contact Cards
              const Text(
                "Contact Us",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildContactCard(
                title: "Sales Team",
                email: "sales@gomate.com",
                contactPerson: "MURUNGI ROBERT",
                phoneNumber: "0787300464",
                icon: Icons.monetization_on,
                color: Colors.green,
                onCallTap: () => _launchUrl("tel:0787300464"),
                onEmailTap: () => _launchUrl("mailto:sales@gomate.com"),
              ),
              const SizedBox(height: 16),
              _buildContactCard(
                title: "IT Support",
                email: "support@gomate.com",
                contactPerson: "Chance David",
                phoneNumber: "0704638871",
                icon: Icons.computer,
                color: Colors.blue,
                onCallTap: () => _launchUrl("tel:0704638871"),
                onEmailTap: () => _launchUrl("mailto:support@gomate.com"),
              ),

              const SizedBox(height: 24),

              // FAQs Section
              const Text(
                "Frequently Asked Questions",
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              _buildFaqItem(
                context,
                question: "How do I find a trip?",
                answer:
                    "You can find trips by tapping on the Find Trips card on the home screen. From there, you can search for trips based on origin and destination locations.",
              ),
              _buildFaqItem(
                context,
                question: "How do I cancel a trip?",
                answer:
                    "You can cancel a trip by visiting your activity tab and selecting the pending trip you wish to cancel. Then tap on the Cancel button.",
              ),
              _buildFaqItem(
                context,
                question: "How do payments work?",
                answer:
                    "Payments are handled securely through our app. You can choose between mobile money or cash payment methods when joining a trip. The driver will receive a prompt to collect payment.",
              ),
              _buildFaqItem(
                context,
                question: "How do I become a driver?",
                answer:
                    "To become a driver, go to your profile page and tap on 'Become a Driver'. You will need to provide your license information and vehicle details.",
              ),
              _buildFaqItem(
                context,
                question: "How do I add a vehicle?",
                answer:
                    "As a driver, you can add vehicles by going to the Manage Vehicles section. Tap on the + button and provide your vehicle details including registration number and photo.",
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildContactCard({
    required String title,
    required String email,
    required String contactPerson,
    required String phoneNumber,
    required IconData icon,
    required Color color,
    required VoidCallback onCallTap,
    required VoidCallback onEmailTap,
  }) {
    return Card(
      elevation: 2,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(8),
                  decoration: BoxDecoration(
                    color: color.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    icon,
                    color: color,
                    size: 24,
                  ),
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
            const SizedBox(height: 12),
            Row(
              children: [
                const Icon(Icons.person, size: 16, color: Colors.grey),
                const SizedBox(width: 8),
                Text(
                  contactPerson,
                  style: const TextStyle(fontSize: 14),
                ),
              ],
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: onEmailTap,
              child: Row(
                children: [
                  const Icon(Icons.email, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    email,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.blue[700],
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 8),
            InkWell(
              onTap: onCallTap,
              child: Row(
                children: [
                  const Icon(Icons.phone, size: 16, color: Colors.grey),
                  const SizedBox(width: 8),
                  Text(
                    phoneNumber,
                    style: TextStyle(
                      fontSize: 14,
                      color: Colors.blue[700],
                      decoration: TextDecoration.underline,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFaqItem(BuildContext context,
      {required String question, required String answer}) {
    return Card(
      elevation: 1,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: ExpansionTile(
        title: Text(
          question,
          style: const TextStyle(
            fontWeight: FontWeight.w600,
            fontSize: 15,
          ),
        ),
        childrenPadding: const EdgeInsets.all(16).copyWith(top: 0),
        expandedCrossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            answer,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[800],
            ),
          ),
        ],
      ),
    );
  }
}
