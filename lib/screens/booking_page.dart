import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'payment_page.dart';

class ActivityInfo {
  final String name;
  final int domestic;
  final int saarc;
  final int tourist;
  final List<String> timeSlots;

  ActivityInfo({
    required this.name,
    required this.domestic,
    required this.saarc,
    required this.tourist,
    required this.timeSlots,
  });
}

final Map<String, ActivityInfo> activityData = {
  "Jeep Safari": ActivityInfo(
    name: "Jeep Safari",
    domestic: 500,
    saarc: 1500,
    tourist: 3500,
    timeSlots: ["6–10 AM", "2–5 PM"],
  ),
  "Bird Watching": ActivityInfo(
    name: "Bird Watching",
    domestic: 3000,
    saarc: 5500,
    tourist: 6500,
    timeSlots: ["6–10 AM", "2–5 PM"],
  ),
  "Elephant Safari": ActivityInfo(
    name: "Elephant Safari",
    domestic: 1650,
    saarc: 4000,
    tourist: 5000,
    timeSlots: ["6–10 AM", "2–5 PM"],
  ),
  "Tharu Cultural Program": ActivityInfo(
    name: "Tharu Cultural Program",
    domestic: 200,
    saarc: 300,
    tourist: 300,
    timeSlots: ["7–8 PM"],
  ),
  "Jungle Walk": ActivityInfo(
    name: "Jungle Walk",
    domestic: 5000,
    saarc: 10000,
    tourist: 12500,
    timeSlots: ["6–10 AM", "2–5 PM"],
  ),
  "Canoe Ride": ActivityInfo(
    name: "Canoe Ride",
    domestic: 500,
    saarc: 600,
    tourist: 700,
    timeSlots: ["6–10 AM", "2–5 PM"],
  ),
  "Tharu Museum": ActivityInfo(
    name: "Tharu Museum",
    domestic: 200,
    saarc: 400,
    tourist: 400,
    timeSlots: [
      "10:00 AM - 11:00 AM",
      "11:00 AM - 12:00 PM",
      "12:00 PM - 1:00 PM",
      "1:00 PM - 2:00 PM",
      "2:00 PM - 3:00 PM",
      "3:00 PM - 4:00 PM",
      "4:00 PM - 5:00 PM",
    ],
  ),
};

class BookingPage extends StatefulWidget {
  final List<String> activityList;
  final String collectionName;

  const BookingPage({
    super.key,
    required this.activityList,
    required this.collectionName,
  });

  @override
  State<BookingPage> createState() => _BookingPageState();
}

class _BookingPageState extends State<BookingPage> {
  String selectedTime = "";
  DateTime? selectedDate;
  int domesticCount = 0, saarcCount = 0, touristCount = 0;
  bool showReview = false, isSaving = false;

  int get totalPersonCount => domesticCount + saarcCount + touristCount;
  final int maxPersons = 10;

  // --- CORE UPDATED LOGIC ---
  Future<void> _saveToFirebase(int total) async {
    setState(() => isSaving = true);
    
    try {
      final User? user = FirebaseAuth.instance.currentUser;
      if (user == null) throw Exception("No user logged in.");

      String formattedDate = DateFormat('yyyy-MM-dd').format(selectedDate!);

      // STEP 1: CROSS-ACTIVITY CONFLICT CHECK
      // Searches all collections named 'bookings' for this user/date/time
      final conflictCheck = await FirebaseFirestore.instance
          .collectionGroup('bookings')
          .where('userId', isEqualTo: user.uid)
          .where('date', isEqualTo: formattedDate)
          .where('time', isEqualTo: selectedTime)
          .get();

      if (!mounted) return;

      if (conflictCheck.docs.isNotEmpty) {
        _showConflictDialog(); 
        setState(() => isSaving = false);
        return;
      }

      // STEP 2: PROCEED TO BOOKING
      final docRef = await FirebaseFirestore.instance.collection(widget.collectionName).add({
        'userId': user.uid,
        'userName': user.displayName ?? user.email?.split('@')[0] ?? "Guest User",
        'activity': widget.activityList.first,
        'date': formattedDate,
        'time': selectedTime,
        'visitorCounts': {
          'domestic': domesticCount,
          'saarc': saarcCount,
          'tourist': touristCount,
        },
        'totalAmount': total,
        'status': 'Pending',
        'bookingTimestamp': FieldValue.serverTimestamp(),
      });

      if (mounted) {
        Navigator.push(
          context,
          MaterialPageRoute(
            builder: (context) => PaymentPage(
              bookingId: docRef.id,
              collectionName: widget.collectionName,
              activityName: widget.activityList.first,
              date: selectedDate!,
              time: selectedTime,
              totalAmount: total,
            ),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text("Error: $e"),
            backgroundColor: Colors.redAccent,
            behavior: SnackBarBehavior.floating,
          ),
        );
      }
    } finally {
      if (mounted) setState(() => isSaving = false);
    }
  }

  // UPDATED DIALOG WITH YOUR SPECIFIC MESSAGE
  void _showConflictDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(15)),
        title: const Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: Colors.red),
            SizedBox(width: 10),
            Text("Unavailable"),
          ],
        ),
        content: const Text("Already booked in that shift. Please choose a different time."),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("OK", style: TextStyle(color: Colors.green, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );
  }

  int calculateGrandTotal() {
    if (widget.activityList.isEmpty) return 0;
    final info = activityData[widget.activityList.first];
    if (info == null) return 0;
    return (domesticCount * info.domestic) + (saarcCount * info.saarc) + (touristCount * info.tourist);
  }

  @override
  Widget build(BuildContext context) {
    final total = calculateGrandTotal();
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6F5),
      appBar: AppBar(
        title: Text("${widget.activityList.first} Booking"),
        backgroundColor: const Color(0xFF4FBF26),
        centerTitle: true,
      ),
      body: isSaving 
          ? const Center(child: CircularProgressIndicator(color: Colors.green))
          : Padding(
              padding: const EdgeInsets.all(16),
              child: showReview ? _buildReview(total) : _buildBookingForm(total),
            ),
    );
  }

  Widget _buildBookingForm(int total) {
    final info = activityData[widget.activityList.first];
    return ListView(
      children: [
        _buildSectionCard("Pricing Rates", children: [
          if (info != null)
            Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              _priceItem("Domestic", info.domestic),
              _priceItem("SAARC", info.saarc),
              _priceItem("Tourist", info.tourist),
            ]),
        ]),
        const SizedBox(height: 16),
        _buildDateCard(),
        const SizedBox(height: 16),
        _buildTimeCard(),
        const SizedBox(height: 16),
        _buildVisitorCard(info),
        const SizedBox(height: 16),
        _buildTotalCard(total),
        const SizedBox(height: 24),
        _buildSubmitButton(total),
      ],
    );
  }

  // --- UI HELPER WIDGETS ---
  Widget _buildSectionCard(String title, {required List<Widget> children}) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardStyle(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
        const Divider(height: 20),
        ...children,
      ]),
    );
  }

  Widget _buildDateCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardStyle(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Select Date", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        InkWell(
          onTap: pickDate,
          child: Container(
            padding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
            decoration: BoxDecoration(border: Border.all(color: Colors.grey.shade400), borderRadius: BorderRadius.circular(8)),
            child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
              Text(selectedDate == null ? "Choose a date" : DateFormat('yyyy-MM-dd').format(selectedDate!)),
              const Icon(Icons.calendar_today, color: Colors.green, size: 20),
            ]),
          ),
        ),
      ]),
    );
  }

  Widget _buildTimeCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardStyle(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Select Time", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        DropdownButtonFormField<String>(
          value: selectedTime.isEmpty ? null : selectedTime,
          decoration: const InputDecoration(border: OutlineInputBorder(), contentPadding: EdgeInsets.symmetric(horizontal: 10)),
          hint: const Text('--- Select ---'),
          items: (activityData[widget.activityList.first]?.timeSlots ?? []).map((t) => DropdownMenuItem(value: t, child: Text(t))).toList(),
          onChanged: (value) => setState(() => selectedTime = value!),
        ),
      ]),
    );
  }

  Widget _buildVisitorCard(ActivityInfo? info) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardStyle(),
      child: Column(children: [
        Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
          const Text("Visitors", style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
          Text("$totalPersonCount / $maxPersons Persons", style: TextStyle(color: totalPersonCount >= maxPersons ? Colors.red : Colors.grey, fontWeight: FontWeight.bold, fontSize: 12)),
        ]),
        const SizedBox(height: 8),
        _counterRow("Domestic", "Rs. ${info?.domestic}", domesticCount, totalPersonCount < maxPersons ? () => setState(() => domesticCount++) : null, () => setState(() => domesticCount--)),
        _counterRow("SAARC", "Rs. ${info?.saarc}", saarcCount, totalPersonCount < maxPersons ? () => setState(() => saarcCount++) : null, () => setState(() => saarcCount--)),
        _counterRow("Tourist", "Rs. ${info?.tourist}", touristCount, totalPersonCount < maxPersons ? () => setState(() => touristCount++) : null, () => setState(() => touristCount--)),
      ]),
    );
  }

  Widget _buildTotalCard(int total) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: _cardStyle(),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text("Total Amount", style: TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Text("Rs. $total", style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.green)),
      ]),
    );
  }

  Widget _buildSubmitButton(int total) {
    bool isValid = total > 0 && selectedDate != null && selectedTime.isNotEmpty && totalPersonCount <= maxPersons;
    return SizedBox(
      width: double.infinity,
      height: 50,
      child: ElevatedButton(
        style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4FBF26), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10))),
        onPressed: isValid ? () => setState(() => showReview = true) : null,
        child: const Text("Continue to Review", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold, fontSize: 16)),
      ),
    );
  }

  Widget _buildReview(int total) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      const Text("Booking Summary", style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
      const SizedBox(height: 20),
      _summaryRow("Activity", widget.activityList.first),
      _summaryRow("Date", DateFormat('yyyy-MM-dd').format(selectedDate!)),
      _summaryRow("Time", selectedTime),
      const Divider(height: 30),
      _summaryRow("Total Persons", "$totalPersonCount"),
      _summaryRow("Total Amount", "Rs. $total"),
      const Spacer(),
      Row(children: [
        Expanded(child: OutlinedButton(onPressed: () => setState(() => showReview = false), child: const Text("Edit"))),
        const SizedBox(width: 16),
        Expanded(
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF4FBF26)),
            onPressed: isSaving ? null : () => _saveToFirebase(total),
            child: const Text("Confirm & Pay", style: TextStyle(color: Colors.black, fontWeight: FontWeight.bold)),
          ),
        ),
      ]),
    ]);
  }

  Widget _priceItem(String l, int p) => Column(children: [Text(l, style: const TextStyle(fontSize: 11, color: Colors.grey)), Text("Rs. $p", style: const TextStyle(fontWeight: FontWeight.bold))]);
  Widget _summaryRow(String l, String v) => Padding(padding: const EdgeInsets.symmetric(vertical: 6), child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Text(l), Text(v, style: const TextStyle(fontWeight: FontWeight.bold))]));
  Widget _counterRow(String l, String p, int c, VoidCallback? add, VoidCallback rem) => Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [Column(crossAxisAlignment: CrossAxisAlignment.start, children: [Text(l), Text(p, style: const TextStyle(fontSize: 10, color: Colors.grey))]), Row(children: [IconButton(icon: const Icon(Icons.remove_circle_outline), onPressed: c > 0 ? rem : null), Text("$c", style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)), IconButton(icon: const Icon(Icons.add_circle_outline), onPressed: add)])]);
  BoxDecoration _cardStyle() => BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]);
  
  Future<void> pickDate() async {
    final d = await showDatePicker(
      context: context, 
      initialDate: DateTime.now(), 
      firstDate: DateTime.now(), 
      lastDate: DateTime.now().add(const Duration(days: 365))
    );
    if (d != null) setState(() => selectedDate = d);
  }
}