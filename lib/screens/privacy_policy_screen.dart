import 'package:flutter/material.dart';
import 'package:gomate/config/theme.dart';

class PrivacyPolicyScreen extends StatefulWidget {
  const PrivacyPolicyScreen({Key? key}) : super(key: key);

  @override
  State<PrivacyPolicyScreen> createState() => _PrivacyPolicyScreenState();
}

class _PrivacyPolicyScreenState extends State<PrivacyPolicyScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Legal Information"),
        elevation: 0,
        bottom: TabBar(
          controller: _tabController,
          indicatorColor: AppTheme.primaryOrange,
          labelColor: AppTheme.primaryOrange,
          unselectedLabelColor: Colors.grey[700],
          tabs: const [
            Tab(text: "Privacy Policy"),
            Tab(text: "Terms & Conditions"),
          ],
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildPrivacyPolicy(),
          _buildTermsAndConditions(),
        ],
      ),
    );
  }

  Widget _buildPrivacyPolicy() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("GoMate Privacy Policy"),
          _buildLastUpdated("Last Updated: June 15, 2023"),
          _buildParagraph(
              "Welcome to GoMate. We respect your privacy and are committed to protecting your personal data. This privacy policy will inform you about how we look after your personal data when you visit our app and tell you about your privacy rights and how the law protects you."),
          _buildSectionTitle("1. Important Information and Who We Are"),
          _buildParagraph(
              "GoMate is a ride-sharing platform operated in Uganda. This privacy policy aims to give you information on how GoMate collects and processes your personal data through your use of this app, in compliance with the Data Protection and Privacy Act, 2019 of Uganda."),
          _buildParagraph(
              "Contact Details: If you have any questions about this privacy policy or our privacy practices, please contact us at:\n\nEmail: privacy@gomate.com\nPhone: +256 704 638871\nAddress: Plot 45, Kampala Road, Kampala, Uganda"),
          _buildSectionTitle("2. Regulatory Compliance"),
          _buildParagraph(
              "GoMate operates under and complies with the following Ugandan regulatory frameworks:"),
          _buildBulletPoint(
              "Data Protection and Privacy Act, 2019 - Which governs how we collect, process, store and protect your personal data"),
          _buildBulletPoint(
              "Computer Misuse Act, 2011 - Which ensures the security of your data and our electronic systems"),
          _buildBulletPoint(
              "Electronic Transactions Act, 2011 - Which regulates electronic communications and transactions on our platform"),
          _buildBulletPoint(
              "Uganda Communications Commission (UCC) regulations - As the primary regulator of communications including mobile applications in Uganda"),
          _buildBulletPoint(
              "National Information Technology Authority Uganda (NITA-U) guidelines - For IT services and data management standards"),
          _buildBulletPoint(
              "Transport Licensing Board regulations - For compliance with transport service requirements"),
          _buildBulletPoint(
              "Ministry of Works and Transport guidelines - For overall transportation infrastructure compliance"),
          _buildSectionTitle("3. The Data We Collect About You"),
          _buildParagraph(
              "We may collect, use, store and transfer different kinds of personal data about you which we have grouped together as follows:"),
          _buildBulletPoint(
              "Identity Data: includes first name, last name, username, title, date of birth, gender, and national identification number (NIN)"),
          _buildBulletPoint(
              "Contact Data: includes billing address, email address, and telephone numbers"),
          _buildBulletPoint("Financial Data: includes payment method details"),
          _buildBulletPoint(
              "Transaction Data: includes details about payments to and from you and details of trips you have booked or offered"),
          _buildBulletPoint(
              "Technical Data: includes internet protocol (IP) address, your login data, browser type and version, device type, operating system, and platform"),
          _buildBulletPoint(
              "Profile Data: includes your username and password, trips booked, trips offered, payment history, your interests, preferences, feedback, and survey responses"),
          _buildBulletPoint(
              "Usage Data: includes information about how you use our app"),
          _buildBulletPoint(
              "Location Data: includes your current and historical location when using the app, which is essential for our services"),
          _buildBulletPoint(
              "Marketing and Communications Data: includes your preferences in receiving marketing from us and our third parties and your communication preferences"),
          _buildSectionTitle("4. How We Use Your Personal Data"),
          _buildParagraph(
              "We will only use your personal data when the law allows us to, in accordance with the Data Protection and Privacy Act, 2019. Most commonly, we will use your personal data in the following circumstances:"),
          _buildBulletPoint("To register you as a new user"),
          _buildBulletPoint(
              "To process and deliver your service, including managing payments"),
          _buildBulletPoint("To manage our relationship with you"),
          _buildBulletPoint(
              "To enable you to participate in our ride-sharing services"),
          _buildBulletPoint(
              "To administer and protect our business and this app"),
          _buildBulletPoint(
              "To deliver relevant app content and advertisements to you"),
          _buildBulletPoint(
              "To use data analytics to improve our app, services, marketing, and user experiences"),
          _buildBulletPoint(
              "To make suggestions and recommendations to you about services that may be of interest to you"),
          _buildBulletPoint(
              "To comply with our legal and regulatory obligations to Ugandan authorities"),
          _buildSectionTitle("5. Data Security"),
          _buildParagraph(
              "We have put in place appropriate security measures to prevent your personal data from being accidentally lost, used or accessed in an unauthorized way, altered or disclosed, in compliance with the Computer Misuse Act, 2011. We limit access to your personal data to those employees, agents, contractors and other third parties who have a business need to know."),
          _buildParagraph(
              "We have put in place procedures to deal with any suspected personal data breach and will notify you and any applicable regulator (including the National Information Technology Authority Uganda) of a breach where we are legally required to do so."),
          _buildSectionTitle("6. Data Retention"),
          _buildParagraph(
              "We will only retain your personal data for as long as necessary to fulfill the purposes we collected it for, including for the purposes of satisfying any legal, accounting, or reporting requirements as prescribed by Ugandan law."),
          _buildSectionTitle("7. Your Legal Rights"),
          _buildParagraph(
              "Under the Data Protection and Privacy Act, 2019 of Uganda, you have rights in relation to your personal data, including the right to:"),
          _buildBulletPoint("Request access to your personal data"),
          _buildBulletPoint("Request correction of your personal data"),
          _buildBulletPoint("Request erasure of your personal data"),
          _buildBulletPoint("Object to processing of your personal data"),
          _buildBulletPoint(
              "Request restriction of processing your personal data"),
          _buildBulletPoint("Request transfer of your personal data"),
          _buildBulletPoint("Right to withdraw consent"),
          _buildParagraph(
              "You can exercise any of these rights by contacting us at privacy@gomate.com. You also have the right to lodge a complaint with the appropriate data protection authority in Uganda if you believe we have not complied with the applicable data protection laws."),
          _buildSectionTitle("8. Third-Party Links"),
          _buildParagraph(
              "This app may include links to third-party websites, plug-ins, and applications. Clicking on those links or enabling those connections may allow third parties to collect or share data about you. We do not control these third-party websites and are not responsible for their privacy statements."),
          _buildSectionTitle("9. Cookies"),
          _buildParagraph(
              "We use cookies and similar tracking technologies to track the activity on our app and hold certain information. Cookies are files with small amount of data which may include an anonymous unique identifier."),
          _buildSectionTitle("10. Changes to the Privacy Policy"),
          _buildParagraph(
              "We may update our Privacy Policy from time to time. We will notify you of any changes by posting the new Privacy Policy on this page and updating the 'Last Updated' date at the top of this Privacy Policy."),
          _buildParagraph(
              "You are advised to review this Privacy Policy periodically for any changes. Changes to this Privacy Policy are effective when they are posted on this page."),
          _buildSectionTitle("11. Contact Us"),
          _buildParagraph(
              "If you have any questions about this Privacy Policy or concerns about our compliance with Ugandan data protection laws, please contact us:"),
          _buildParagraph(
              "By email: privacy@gomate.com\nBy phone: +256 704 638871\nBy mail: Plot 45, Kampala Road, Kampala, Uganda"),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildTermsAndConditions() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSectionHeader("GoMate Terms & Conditions"),
          _buildLastUpdated("Last Updated: June 15, 2023"),
          _buildParagraph(
              "Please read these Terms and Conditions carefully before using the GoMate app operated by GoMate Ltd."),
          _buildParagraph(
              "Your access to and use of the Service is conditioned on your acceptance of and compliance with these Terms. These Terms apply to all visitors, users, and others who access or use the Service."),
          _buildParagraph(
              "By accessing or using the Service, you agree to be bound by these Terms. If you disagree with any part of the terms, then you may not access the Service."),
          _buildSectionTitle("1. Regulatory Compliance"),
          _buildParagraph(
              "GoMate operates in compliance with all applicable Ugandan laws and regulations, including but not limited to:"),
          _buildBulletPoint(
              "The Traffic and Road Safety Act, 1998 (as amended)"),
          _buildBulletPoint("The Data Protection and Privacy Act, 2019"),
          _buildBulletPoint("The Electronic Transactions Act, 2011"),
          _buildBulletPoint("The Computer Misuse Act, 2011"),
          _buildBulletPoint("Transport Licensing Board regulations"),
          _buildBulletPoint("Uganda Revenue Authority (URA) tax regulations"),
          _buildBulletPoint(
              "Uganda Communications Commission (UCC) guidelines on electronic communications"),
          _buildParagraph(
              "We are committed to maintaining all necessary licenses and permits required by Ugandan law for the operation of our services."),
          _buildSectionTitle("2. User Accounts"),
          _buildParagraph(
              "When you create an account with us, you must provide information that is accurate, complete, and current at all times. Failure to do so constitutes a breach of the Terms, which may result in immediate termination of your account on our Service."),
          _buildParagraph(
              "You are responsible for safeguarding the password that you use to access the Service and for any activities or actions under your password."),
          _buildParagraph(
              "You agree not to disclose your password to any third party. You must notify us immediately upon becoming aware of any breach of security or unauthorized use of your account."),
          _buildSectionTitle("3. Service Description"),
          _buildParagraph(
              "GoMate provides a platform for connecting drivers and passengers for ridesharing purposes. Our service includes:"),
          _buildBulletPoint(
              "Finding available trips based on origin and destination"),
          _buildBulletPoint("Booking trips as a passenger"),
          _buildBulletPoint("Offering trips as a driver"),
          _buildBulletPoint("Making and receiving payments for trips"),
          _buildBulletPoint("Rating and reviewing other users"),
          _buildParagraph(
              "We do not guarantee the availability of rides at all times or to all destinations. The availability of rides depends on registered drivers offering trips."),
          _buildSectionTitle("4. User Responsibilities"),
          _buildSectionSubTitle("For All Users:"),
          _buildBulletPoint("Provide accurate personal information"),
          _buildBulletPoint(
              "Maintain the confidentiality of your account information"),
          _buildBulletPoint(
              "Use the service in compliance with all applicable laws and regulations"),
          _buildBulletPoint("Treat other users with respect and courtesy"),
          _buildSectionSubTitle("For Drivers:"),
          _buildBulletPoint(
              "Possess a valid driving license issued by the relevant Ugandan authority"),
          _buildBulletPoint(
              "Maintain appropriate insurance coverage as required by Ugandan law"),
          _buildBulletPoint(
              "Ensure your vehicle meets all safety standards set by the Ministry of Works and Transport"),
          _buildBulletPoint(
              "Comply with all traffic laws and regulations of Uganda while providing services"),
          _buildBulletPoint(
              "Maintain your vehicle in good condition and comply with all vehicle regulations"),
          _buildBulletPoint("Provide accurate information about your trips"),
          _buildBulletPoint("Drive safely and follow traffic rules"),
          _buildBulletPoint("Arrive at the agreed pickup location on time"),
          _buildBulletPoint(
              "Follow the agreed route unless there is a valid reason to deviate"),
          _buildSectionSubTitle("For Passengers:"),
          _buildBulletPoint("Be ready at the agreed pickup location and time"),
          _buildBulletPoint(
              "Notify the driver if there are any changes or delays"),
          _buildBulletPoint("Pay the agreed fare promptly"),
          _buildBulletPoint(
              "Do not bring prohibited items or engage in illegal activities during the trip"),
          _buildSectionTitle("5. Payments and Fees"),
          _buildParagraph(
              "The payment for trips is set by the driver and agreed upon by the passenger before booking."),
          _buildParagraph(
              "GoMate charges a service fee for each completed trip, which is calculated as a percentage of the trip fare. The current service fee is 10% of the trip fare."),
          _buildParagraph(
              "All payments are processed through our secure payment system. We currently support mobile money payments through MTN Mobile Money and Airtel Money, as well as cash payments directly to the driver."),
          _buildParagraph(
              "All transactions on our platform are subject to applicable taxes as per Uganda Revenue Authority (URA) regulations, and we comply with all tax reporting and collection requirements."),
          _buildParagraph(
              "In case of a dispute regarding payment, GoMate's decision shall be final and binding."),
          _buildSectionTitle("6. Cancellation Policy"),
          _buildParagraph(
              "Both drivers and passengers can cancel a trip, but cancellations may affect your user rating and repeated cancellations may result in restrictions on your account."),
          _buildParagraph(
              "If a driver cancels a trip less than 1 hour before the scheduled departure time, they may be subject to a cancellation fee."),
          _buildParagraph(
              "If a passenger cancels a trip less than 1 hour before the scheduled departure time, they may be charged a cancellation fee of up to 50% of the trip fare."),
          _buildSectionTitle("7. Limitation of Liability"),
          _buildParagraph(
              "GoMate provides a platform connecting drivers and passengers. We are not responsible for the actions, behavior, or conduct of any users."),
          _buildParagraph(
              "We do not guarantee the quality, safety, or legality of trips offered or the accuracy of trip listings."),
          _buildParagraph(
              "In no event shall GoMate, its directors, employees, partners, agents, suppliers, or affiliates be liable for any indirect, incidental, special, consequential or punitive damages, including without limitation, loss of profits, data, use, goodwill, or other intangible losses, resulting from your access to or use of or inability to access or use the service."),
          _buildParagraph(
              "This limitation of liability is subject to Ugandan law, and nothing in these terms shall limit your rights as a consumer under Ugandan consumer protection legislation."),
          _buildSectionTitle("8. Dispute Resolution"),
          _buildParagraph(
              "In case of any dispute between users, GoMate will make reasonable efforts to mediate. However, our role is limited to facilitation, and we cannot guarantee resolution of all disputes."),
          _buildParagraph(
              "Any dispute arising out of or relating to these Terms shall be resolved in accordance with the laws of Uganda."),
          _buildParagraph(
              "Any legal claims shall be filed exclusively in the courts of Uganda, and you consent to the personal jurisdiction of such courts."),
          _buildSectionTitle("9. Termination"),
          _buildParagraph(
              "We may terminate or suspend your account immediately, without prior notice or liability, for any reason whatsoever, including without limitation if you breach the Terms."),
          _buildParagraph(
              "Upon termination, your right to use the Service will immediately cease. If you wish to terminate your account, you may simply discontinue using the Service."),
          _buildSectionTitle("10. Changes to Terms"),
          _buildParagraph(
              "We reserve the right, at our sole discretion, to modify or replace these Terms at any time. We will provide notice of any changes by posting the new Terms on the app."),
          _buildParagraph(
              "Your continued use of the Service after any such changes constitutes your acceptance of the new Terms."),
          _buildSectionTitle("11. Governing Law"),
          _buildParagraph(
              "These Terms shall be governed and construed in accordance with the laws of Uganda, without regard to its conflict of law provisions."),
          _buildParagraph(
              "Our failure to enforce any right or provision of these Terms will not be considered a waiver of those rights. If any provision of these Terms is held to be invalid or unenforceable by a court, the remaining provisions of these Terms will remain in effect."),
          _buildSectionTitle("12. Contact Us"),
          _buildParagraph(
              "If you have any questions about these Terms, please contact us:"),
          _buildParagraph(
              "By email: legal@gomate.com\nBy phone: +256 704 638871\nBy mail: Plot 45, Kampala Road, Kampala, Uganda"),
          const SizedBox(height: 20),
        ],
      ),
    );
  }

  Widget _buildSectionHeader(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 22,
          fontWeight: FontWeight.bold,
          color: AppTheme.primaryOrange,
        ),
      ),
    );
  }

  Widget _buildLastUpdated(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 24),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontStyle: FontStyle.italic,
          color: Colors.grey[600],
        ),
      ),
    );
  }

  Widget _buildSectionTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 16, bottom: 8),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildSectionSubTitle(String text) {
    return Padding(
      padding: const EdgeInsets.only(top: 12, bottom: 6),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 16,
          fontWeight: FontWeight.w600,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildParagraph(String text) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(
          fontSize: 15,
          height: 1.5,
          color: Colors.black87,
        ),
      ),
    );
  }

  Widget _buildBulletPoint(String text) {
    return Padding(
      padding: const EdgeInsets.only(left: 16, bottom: 8),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            "• ",
            style: TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.bold,
              color: AppTheme.primaryOrange,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
                color: Colors.black87,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
