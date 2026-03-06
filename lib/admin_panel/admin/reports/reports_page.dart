import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class ReportsPage extends StatefulWidget {
  const ReportsPage({super.key});

  @override
  State<ReportsPage> createState() => _ReportsPageState();
}

class _ReportsPageState extends State<ReportsPage> {
  final double cardHeight = 100;
  final double cardBorderRadius = 16;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot>(
          stream: FirebaseFirestore.instance.collectionGroup('bookings').snapshots(),
          builder: (context, snapshot) {
            if (snapshot.hasError) return Center(child: Text("Error: ${snapshot.error}"));
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator(color: Colors.green));
            }

            final allDocs = snapshot.data?.docs ?? [];
            
            return SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text("Weekly Trend",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 16),
                  
                  // ===== NEW: BAR CHART STRUCTURE =====
                  _buildBarChart(allDocs),
                  
                  const SizedBox(height: 32),

                  const Text("Booking Stats",
                      style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildBookingStatsGrid(allDocs),
                  
                  const SizedBox(height: 24),

                  const Text("Bookings per Activity",
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 12),
                  _buildActivityBreakdown(allDocs),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  /// Visual Bar Chart for the last 7 days
  Widget _buildBarChart(List<QueryDocumentSnapshot> docs) {
    // 1. Initialize data for last 7 days
    Map<String, int> dailyCounts = {};
    List<DateTime> last7Days = List.generate(7, (i) => DateTime.now().subtract(Duration(days: i))).reversed.toList();
    
    for (var day in last7Days) {
      dailyCounts[DateFormat('E').format(day)] = 0; // e.g., "Mon", "Tue"
    }

    // 2. Fill data from Firebase
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      DateTime? bDate;
      if (data['bookingTimestamp'] != null) {
        bDate = (data['bookingTimestamp'] as Timestamp).toDate();
      } else if (data['date'] != null) {
        try { bDate = DateFormat('yyyy-MM-dd').parse(data['date'].toString()); } catch (_) {}
      }

      if (bDate != null) {
        String dayName = DateFormat('E').format(bDate);
        if (dailyCounts.containsKey(dayName)) {
          dailyCounts[dayName] = dailyCounts[dayName]! + 1;
        }
      }
    }

    int maxCount = dailyCounts.values.isEmpty ? 1 : dailyCounts.values.reduce((a, b) => a > b ? a : b);
    if (maxCount == 0) maxCount = 1;

    return Container(
      height: 200,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(cardBorderRadius),
        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 8)],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: dailyCounts.entries.map((e) {
          double barHeight = (e.value / maxCount) * 120; // Scale height
          return Column(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              Text("${e.value}", style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold)),
              const SizedBox(height: 4),
              AnimatedContainer(
                duration: const Duration(milliseconds: 500),
                width: 25,
                height: barHeight + 5, // Minimum 5 height so it's visible
                decoration: BoxDecoration(
                  color: e.value == maxCount ? Colors.green : Colors.green.withOpacity(0.5),
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(height: 8),
              Text(e.key, style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          );
        }).toList(),
      ),
    );
  }

  /// Booking Stats Grid
  Widget _buildBookingStatsGrid(List<QueryDocumentSnapshot> docs) {
    int today = 0, week = 0, month = 0;
    final now = DateTime.now();

    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      DateTime? bDate;
      if (data['bookingTimestamp'] != null) {
        bDate = (data['bookingTimestamp'] as Timestamp).toDate();
      } else if (data['date'] != null) {
        try { bDate = DateFormat('yyyy-MM-dd').parse(data['date'].toString()); } catch (_) {}
      }

      if (bDate != null) {
        if (bDate.year == now.year && bDate.month == now.month && bDate.day == now.day) today++;
        if (now.difference(bDate).inDays <= 7) week++;
        if (bDate.year == now.year && bDate.month == now.month) month++;
      }
    }

    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: [
        _buildStatRowCard("Today", today.toString(), Colors.green, Icons.today),
        _buildStatRowCard("This Week", week.toString(), Colors.orange, Icons.date_range),
        _buildStatRowCard("This Month", month.toString(), Colors.blue, Icons.calendar_month),
      ],
    );
  }

  /// Activity Breakdown
  Widget _buildActivityBreakdown(List<QueryDocumentSnapshot> docs) {
    Map<String, int> counts = {};
    for (var doc in docs) {
      final data = doc.data() as Map<String, dynamic>;
      if (data.containsKey('activity') && data['activity'] != null) {
        String act = data['activity'].toString();
        counts[act] = (counts[act] ?? 0) + 1;
      }
    }
    if (counts.isEmpty) return const Text("No activity data found.");
    int maxVal = counts.values.reduce((a, b) => a > b ? a : b);

    return Column(
      children: counts.entries.map((e) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 6),
          child: _buildActivityProgressCard(e.key, e.value, e.value / maxVal),
        );
      }).toList(),
    );
  }

  // ===== UI Components =====

  Widget _buildStatRowCard(String label, String value, Color color, IconData icon) {
    return Container(
      width: 155,
      height: 80,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(cardBorderRadius),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 22),
          const SizedBox(width: 8),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: const TextStyle(fontSize: 10, color: Colors.grey)),
                Text(value, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActivityProgressCard(String activity, int value, double progress) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(cardBorderRadius)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(activity, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w500)),
              Text("$value", style: const TextStyle(fontWeight: FontWeight.bold)),
            ],
          ),
          const SizedBox(height: 8),
          LinearProgressIndicator(value: progress, color: Colors.green, minHeight: 6, backgroundColor: Colors.grey[200]),
        ],
      ),
    );
  }
}