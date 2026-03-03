import 'package:flutter/material.dart';

class AssignGuidePage extends StatefulWidget {
  const AssignGuidePage({Key? key}) : super(key: key);

  @override
  State<AssignGuidePage> createState() => _AssignGuidePageState();
}

class Guide {
  String name;
  Map<String, int> assignedVisitors; // visitors per time slot

  Guide({required this.name, required List<String> timeSlots})
      : assignedVisitors = {for (var t in timeSlots) t: 0};
}

class _AssignGuidePageState extends State<AssignGuidePage>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final Color primaryColor = const Color(0xFF4FBF26);

  final List<String> timeSlots = ["10:00 AM", "12:00 PM", "2:00 PM", "4:00 PM"];

  List<Guide> guidesList = [];
  Map<String, int> totalVisitorsPerSlot = {};

  final TextEditingController _controller = TextEditingController();
  final TextEditingController _groupController = TextEditingController();
  String _selectedSlot = "10:00 AM";

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    guidesList = [
      Guide(name: "Ramesh Shrestha", timeSlots: timeSlots),
      Guide(name: "Sita Tamang", timeSlots: timeSlots),
      Guide(name: "Mohan Thapa", timeSlots: timeSlots),
    ];

    for (var slot in timeSlots) {
      totalVisitorsPerSlot[slot] = 0;
    }
  }

  bool assignVisitorsManual(Guide guide, String slot, int groupSize) {
    if ((guide.assignedVisitors[slot] ?? 0) + groupSize > 10) return false;
    if ((totalVisitorsPerSlot[slot] ?? 0) + groupSize > 40) return false;

    guide.assignedVisitors[slot] = (guide.assignedVisitors[slot] ?? 0) + groupSize;
    totalVisitorsPerSlot[slot] = (totalVisitorsPerSlot[slot] ?? 0) + groupSize;
    return true;
  }

  bool assignVisitorsAuto(int groupSize, String slot) {
    for (var guide in guidesList) {
      if (assignVisitorsManual(guide, slot, groupSize)) return true;
    }
    return false;
  }

  void _showAssignDialog(Guide guide) {
    _groupController.clear();
    _selectedSlot = timeSlots[0];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text("Assign Visitors to ${guide.name}"),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            DropdownButtonFormField<String>(
              value: _selectedSlot,
              items: timeSlots
                  .map((slot) => DropdownMenuItem(
                value: slot,
                child: Text(slot),
              ))
                  .toList(),
              onChanged: (val) {
                if (val != null) setState(() => _selectedSlot = val);
              },
              decoration: const InputDecoration(
                border: OutlineInputBorder(),
                labelText: "Select Time Slot",
              ),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _groupController,
              keyboardType: TextInputType.number,
              decoration: const InputDecoration(
                hintText: "Number of visitors",
                border: OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () {
              int groupSize = int.tryParse(_groupController.text.trim()) ?? 0;
              if (groupSize <= 0) return;

              bool success = assignVisitorsManual(guide, _selectedSlot, groupSize);
              if (success) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text("Assigned $groupSize visitors to ${guide.name}")),
                );
                setState(() {});
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text("Capacity exceeded!")),
                );
              }
              Navigator.pop(context);
            },
            child: const Text("Assign"),
          ),
        ],
      ),
    );
  }

  void _showAddGuideDialog() {
    _controller.clear();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Add New Guide"),
        content: TextField(
          controller: _controller,
          decoration: const InputDecoration(
            hintText: "Guide name",
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
            onPressed: () {
              if (_controller.text.trim().isEmpty) return;
              setState(() {
                guidesList.add(Guide(name: _controller.text.trim(), timeSlots: timeSlots));
              });
              Navigator.pop(context);
            },
            child: const Text("Add"),
          ),
        ],
      ),
    );
  }

  Widget _buildGuideList() {
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: guidesList.length,
      itemBuilder: (context, index) {
        Guide guide = guidesList[index];
        return Card(
          elevation: 3,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          child: ListTile(
            leading: Icon(Icons.person_pin, color: primaryColor, size: 32),
            title: Text(guide.name, style: const TextStyle(fontWeight: FontWeight.w500)),
            subtitle: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: timeSlots
                  .map((slot) => Text("$slot → ${guide.assignedVisitors[slot]} / 10"))
                  .toList(),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => _showAssignDialog(guide),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () {
                    setState(() {
                      for (var slot in timeSlots) {
                        totalVisitorsPerSlot[slot] =
                            totalVisitorsPerSlot[slot]! - guide.assignedVisitors[slot]!;
                        guide.assignedVisitors[slot] = 0;
                      }
                    });
                  },
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCapacityOverview() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: timeSlots
          .map((slot) => Card(
        elevation: 3,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        child: ListTile(
          title: Text("$slot → ${totalVisitorsPerSlot[slot]} / 40 visitors"),
          subtitle: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: guidesList
                .map((g) => Text("${g.name} → ${g.assignedVisitors[slot]} / 10"))
                .toList(),
          ),
        ),
      ))
          .toList(),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // NO AppBar here
      body: Column(
        children: [
          Container(
            color: Colors.white, // Tab background
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(), // no underline
              labelColor: primaryColor,
              unselectedLabelColor: Colors.grey,
              tabs: const [
                Tab(icon: Icon(Icons.person_pin), text: "All Guides"),
                Tab(icon: Icon(Icons.group), text: "Capacity"),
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
        backgroundColor: primaryColor,
        child: const Icon(Icons.add),
        onPressed: _showAddGuideDialog,
      ),
    );
  }
}