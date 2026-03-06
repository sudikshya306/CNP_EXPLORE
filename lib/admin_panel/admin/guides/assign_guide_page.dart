import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:intl/intl.dart';

class AssignGuidePage extends StatefulWidget {
  const AssignGuidePage({Key? key}) : super(key: key);

  @override
  State<AssignGuidePage> createState() => _AssignGuidePageState();
}

class _AssignGuidePageState extends State<AssignGuidePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Color primaryColor = const Color(0xFF4FBF26);

  // Configuration
  final List<String> timeSlots = ["10:00 AM", "12:00 PM", "2:00 PM", "4:00 PM"];
  final CollectionReference guidesRef = FirebaseFirestore.instance.collection('guides');

  // Controllers
  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _groupController = TextEditingController();
  String _selectedSlot = "10:00 AM";

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    _nameController.dispose();
    _groupController.dispose();
    super.dispose();
  }

  // --- FIREBASE OPERATIONS ---

  Future<void> _addNewGuide(String name) async {
    await guidesRef.add({
      'name': name,
      'assignedVisitors': {for (var t in timeSlots) t: 0},
      'createdAt': FieldValue.serverTimestamp(),
    });
  }

  Future<bool> _updateVisitorCount(String docId, Map<String, dynamic> currentData, String slot, int increment) async {
    int currentCount = currentData[slot] ?? 0;
    
    // Admin business logic: Max 10 per guide per slot
    if (currentCount + increment > 10) return false;
    if (currentCount + increment < 0) return false;

    await guidesRef.doc(docId).update({
      'assignedVisitors.$slot': currentCount + increment,
    });
    return true;
  }

  Future<void> _resetGuide(String docId) async {
    await guidesRef.doc(docId).update({
      'assignedVisitors': {for (var t in timeSlots) t: 0},
    });
  }

  // --- DIALOGS ---

  void _showAddGuideDialog() {
    _nameController.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add New Guide"),
        content: TextField(
          controller: _nameController, // <--- PLACE TO ADD NAME
          decoration: const InputDecoration(
            hintText: "Enter guide's full name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () {
              if (_nameController.text.trim().isNotEmpty) {
                _addNewGuide(_nameController.text.trim());
                Navigator.pop(context);
              }
            },
            child: const Text("Add Guide"),
          ),
        ],
      ),
    );
  }

  void _showAssignDialog(String docId, String name, Map<String, dynamic> assigned) {
    _groupController.clear();
    showDialog(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: Text("Assign to $name"),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              DropdownButtonFormField<String>(
                value: _selectedSlot,
                items: timeSlots.map((s) => DropdownMenuItem(value: s, child: Text(s))).toList(),
                onChanged: (val) => setDialogState(() => _selectedSlot = val!),
                decoration: const InputDecoration(labelText: "Time Slot", border: OutlineInputBorder()),
              ),
              const SizedBox(height: 15),
              TextField(
                controller: _groupController,
                keyboardType: TextInputType.number,
                decoration: const InputDecoration(hintText: "Number of visitors", border: OutlineInputBorder()),
              ),
            ],
          ),
          actions: [
            TextButton(onPressed: () => Navigator.pop(context), child: const Text("Cancel")),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
              onPressed: () async {
                int count = int.tryParse(_groupController.text) ?? 0;
                if (count <= 0) return;
                
                bool success = await _updateVisitorCount(docId, assigned, _selectedSlot, count);
                if (!success && mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text("Guide capacity exceeded! (Max 10)")));
                }
                if (mounted) Navigator.pop(context);
              },
              child: const Text("Assign"),
            ),
          ],
        ),
      ),
    );
  }

  // --- UI TABS ---

  Widget _buildGuideList() {
    return StreamBuilder<QuerySnapshot>(
      stream: guidesRef.orderBy('name').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Error loading guides"));
        if (!snapshot.hasData) return const Center(child: CircularProgressIndicator());

        return ListView.builder(
          padding: const EdgeInsets.all(16),
          itemCount: snapshot.data!.docs.length,
          itemBuilder: (context, index) {
            var doc = snapshot.data!.docs[index];
            var data = doc.data() as Map<String, dynamic>;
            Map<String, dynamic> assigned = data['assignedVisitors'] ?? {};

            return Card(
              margin: const EdgeInsets.only(bottom: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: primaryColor.withOpacity(0.1), child: Icon(Icons.person, color: primaryColor)),
                title: Text(data['name'], style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 8.0),
                  child: Wrap(
                    spacing: 8,
                    children: timeSlots.map((slot) {
                      int count = assigned[slot] ?? 0;
                      return Chip(
                        label: Text("$slot: $count/10", style: const TextStyle(fontSize: 10)),
                        backgroundColor: count >= 10 ? Colors.red.shade50 : Colors.grey.shade100,
                      );
                    }).toList(),
                  ),
                ),
                trailing: PopupMenuButton(
                  itemBuilder: (context) => [
                    const PopupMenuItem(value: 'assign', child: Text("Assign Visitors")),
                    const PopupMenuItem(value: 'reset', child: Text("Reset Shifts")),
                    const PopupMenuItem(value: 'delete', child: Text("Remove Guide", style: TextStyle(color: Colors.red))),
                  ],
                  onSelected: (val) {
                    if (val == 'assign') _showAssignDialog(doc.id, data['name'], assigned);
                    if (val == 'reset') _resetGuide(doc.id);
                    if (val == 'delete') guidesRef.doc(doc.id).delete();
                  },
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildCapacityOverview() {
    return StreamBuilder<QuerySnapshot>(
      stream: guidesRef.snapshots(),
      builder: (context, snapshot) {
        if (!snapshot.hasData) return const SizedBox();
        
        Map<String, int> slotTotals = {for (var t in timeSlots) t: 0};
        for (var doc in snapshot.data!.docs) {
          var assigned = (doc.data() as Map<String, dynamic>)['assignedVisitors'] as Map;
          assigned.forEach((slot, count) => slotTotals[slot] = (slotTotals[slot] ?? 0) + (count as int));
        }

        return ListView(
          padding: const EdgeInsets.all(16),
          children: timeSlots.map((slot) {
            int total = slotTotals[slot] ?? 0;
            int max = snapshot.data!.docs.length * 10;
            double progress = max > 0 ? total / max : 0;

            return Card(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(slot, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(value: progress, backgroundColor: Colors.grey.shade200, color: primaryColor),
                    const SizedBox(height: 5),
                    Text("$total / $max Total Visitors Assigned"),
                  ],
                ),
              ),
            );
          }).toList(),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          SafeArea(
            child: TabBar(
              controller: _tabController,
              labelColor: primaryColor,
              unselectedLabelColor: Colors.grey,
              indicatorColor: primaryColor,
              tabs: const [
                Tab(text: "Management"),
                Tab(text: "Daily Capacity"),
              ],
            ),
          ),
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildGuideList(),
                _buildCapacityOverview(),
              ],
            ),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _showAddGuideDialog,
        backgroundColor: primaryColor,
        child: const Icon(Icons.person_add_alt_1),
      ),
    );
  }
}