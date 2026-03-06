import 'package:cnp_navigator/admin_panel/admin/dashboard/edit_flora_fauna_page.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart'; 
import 'manage_faqs_page.dart';
import 'contact_requests_page.dart';
import 'booking_detail_page.dart';
import 'edit_rules_page.dart';
import 'publish_news_page.dart';
import 'users_page.dart';

class DashboardPage extends StatelessWidget {
  const DashboardPage({super.key});

  Map<String, dynamic> _getGreeting() {
    final hour = DateTime.now().hour;
    if (hour < 12) return {"text": "Good Morning"};
    if (hour < 18) return {"text": "Good Afternoon"};
    return {"text": "Good Evening"};
  }

  @override
  Widget build(BuildContext context) {
    final greetingText = _getGreeting()["text"];

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // Greeting
          _buildGreetingHeader(greetingText),
          const SizedBox(height: 16),

          // Metric Cards with Unique Hero Tags
          Row(
            children: [
              Expanded(
                child: _buildCountMetric(
                  "Total Bookings", 
                  FirebaseFirestore.instance.collectionGroup('bookings').snapshots(),
                  const [Color(0xFFE3F2FD), Color(0xFFBBDEFB)],
                  Icons.calendar_month,
                  tag: "hero_bookings",
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCountMetric(
                  "Active Users", 
                  FirebaseFirestore.instance.collection('users').snapshots(),
                  const [Color(0xFFA5D6A7), Color(0xFF81C784)],
                  Icons.people,
                  tag: "hero_active",
                  showDot: true,
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: _buildCountMetric(
                  "New Users", 
                  FirebaseFirestore.instance.collection('users').snapshots(),
                  const [Color(0xFFF3E5F5), Color(0xFFE1BEE7)],
                  Icons.person_add,
                  tag: "hero_new",
                ),
              ),
            ],
          ),

          const SizedBox(height: 24),
          const Text("Recent Bookings", style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),

          // Recent Bookings List
          StreamBuilder<QuerySnapshot>(
            stream: FirebaseFirestore.instance.collectionGroup('bookings').limit(10).snapshots(),
            builder: (context, snapshot) {
              if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
              if (snapshot.connectionState == ConnectionState.waiting) return const Center(child: CircularProgressIndicator());

              final docs = snapshot.data?.docs ?? [];
              return Column(
                children: docs.map((doc) => _buildBookingTile(context, doc.data() as Map<String, dynamic>)).toList(),
              );
            },
          ),

          const SizedBox(height: 24),

          // Navigation Grid with Unique Hero Tags
          _buildNavigationGrid(context),
        ],
      ),
    );
  }

  Widget _buildGreetingHeader(String greeting) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        gradient: LinearGradient(colors: [Colors.green.shade100, Colors.green.shade50]),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(greeting, style: const TextStyle(fontSize: 14, color: Colors.black54)),
            const Text("Admin", style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
          ]),
          const CircleAvatar(backgroundColor: Colors.white, radius: 25, child: Icon(Icons.person, color: Colors.black87)),
        ],
      ),
    );
  }

  Widget _buildCountMetric(String title, Stream<QuerySnapshot> stream, List<Color> colors, IconData icon, {required String tag, bool showDot = false}) {
    return StreamBuilder<QuerySnapshot>(
      stream: stream,
      builder: (context, snapshot) {
        String val = snapshot.hasData ? snapshot.data!.docs.length.toString() : "...";
        return MetricCard(title: title, value: val, colors: colors, icon: icon, showActiveDot: showDot, heroTag: tag);
      },
    );
  }

  Widget _buildBookingTile(BuildContext context, Map<String, dynamic> data) {
    return Card(
      margin: const EdgeInsets.symmetric(vertical: 6),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => BookingDetailPage(booking: data, totalAmount: int.tryParse(data['price']?.toString() ?? "0") ?? 0))),
        leading: const CircleAvatar(backgroundColor: Color(0xFFF4F6F5), child: Icon(Icons.event_note, color: Colors.green)),
        title: Text("${data['activity'] ?? 'Activity'} - ${data['user'] ?? 'Guest'}", style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
        subtitle: Text("${data['date'] ?? ''} | ${data['time'] ?? ''}"),
        trailing: Text("Rs. ${data['price'] ?? 0}", style: const TextStyle(fontWeight: FontWeight.bold, color: Colors.green)),
      ),
    );
  }

  Widget _buildNavigationGrid(BuildContext context) {
    return Column(
      children: [
        Row(children: [
          Expanded(child: _navCard(context, "FAQs", const Color(0xFFFFF3E0), const ManageFAQsPage(), Icons.help_outline, "hero_faqs")),
          const SizedBox(width: 10),
          Expanded(child: _navCard(context, "Mail", const Color(0xFFFFEBEE), const ContactRequestsPage(), Icons.mail_outline, "hero_mail")),
          const SizedBox(width: 10),
          Expanded(child: _navCard(context, "Rules", const Color(0xFFE3F2FD), const EditRulesPage(), Icons.edit, "hero_rules")),
        ]),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: _navCard(context, "News", const Color(0xFFFFF9C4), const PublishNewsPage(), Icons.newspaper, "hero_news")),
          const SizedBox(width: 10),
          Expanded(child: _navCard(context, "Flora", const Color(0xFFE6B7C1), const EditFloraFaunaPage(), Icons.pets, "hero_flora")),
          const SizedBox(width: 10),
          Expanded(child: _navCard(context, "Users", const Color(0xFFD1C4E9), const UsersPage(), Icons.people, "hero_users")),
        ]),
      ],
    );
  }

  Widget _navCard(BuildContext context, String title, Color color, Widget page, IconData icon, String tag) {
    return GestureDetector(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => page)),
      child: Hero(
        tag: tag, // FIXED: Unique tag for each card
        child: Material(
          color: Colors.transparent,
          child: Container(
            height: 85,
            decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(16)),
            child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
              Icon(icon, size: 20),
              const SizedBox(height: 4),
              FittedBox(child: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12))),
            ]),
          ),
        ),
      ),
    );
  }
}

class MetricCard extends StatelessWidget {
  final String title, value, heroTag;
  final List<Color> colors;
  final IconData icon;
  final bool showActiveDot;

  const MetricCard({super.key, required this.title, required this.value, required this.colors, required this.icon, required this.heroTag, this.showActiveDot = false});

  @override
  Widget build(BuildContext context) {
    return Hero(
      tag: heroTag, // FIXED: Unique tag for metric cards
      child: Material(
        color: Colors.transparent,
        child: Container(
          height: 90,
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(borderRadius: BorderRadius.circular(16), gradient: LinearGradient(colors: colors)),
          child: Row(children: [
            Stack(clipBehavior: Clip.none, children: [
              CircleAvatar(radius: 15, backgroundColor: Colors.white, child: Icon(icon, size: 16, color: Colors.black87)),
              if (showActiveDot) Positioned(right: -1, bottom: -1, child: Container(width: 8, height: 8, decoration: BoxDecoration(color: Colors.green, shape: BoxShape.circle, border: Border.all(color: Colors.white, width: 1.5)))),
            ]),
            const SizedBox(width: 6),
            Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.center, children: [
              Text(title, style: const TextStyle(fontSize: 10, color: Colors.black54), overflow: TextOverflow.ellipsis),
              FittedBox(child: Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold))),
            ])),
          ]),
        ),
      ),
    );
  }
}