import 'package:flutter/material.dart';

class EditFloraFaunaPage extends StatefulWidget {
  const EditFloraFaunaPage({Key? key}) : super(key: key);

  @override
  State<EditFloraFaunaPage> createState() => _EditFloraFaunaPageState();
}

class _EditFloraFaunaPageState extends State<EditFloraFaunaPage>
    with SingleTickerProviderStateMixin {

  late TabController _tabController;

  final Color primaryColor = const Color(0xFF4FBF26);

  List<String> floraList = [
    "Sal Tree",
    "Elephant Grass",
  ];

  List<String> faunaList = [
    "Royal Bengal Tiger",
    "One-horned Rhinoceros",
  ];

  final TextEditingController _controller = TextEditingController();

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  void _addItem() {
    if (_controller.text.trim().isEmpty) return;

    setState(() {
      if (_tabController.index == 0) {
        floraList.add(_controller.text.trim());
      } else {
        faunaList.add(_controller.text.trim());
      }
    });

    _controller.clear();
    Navigator.pop(context);
  }

  void _editItem(int index) {
    _controller.text = _tabController.index == 0
        ? floraList[index]
        : faunaList[index];

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text("Edit Item"),
        content: TextField(
          controller: _controller,
          decoration: const InputDecoration(
            border: OutlineInputBorder(),
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              _controller.clear();
              Navigator.pop(context);
            },
            child: const Text("Cancel"),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: primaryColor,
            ),
            onPressed: () {
              if (_controller.text.trim().isEmpty) return;

              setState(() {
                if (_tabController.index == 0) {
                  floraList[index] = _controller.text.trim();
                } else {
                  faunaList[index] = _controller.text.trim();
                }
              });

              _controller.clear();
              Navigator.pop(context);
            },
            child: const Text("Update"),
          ),
        ],
      ),
    );
  }

  void _deleteItem(int index) {
    setState(() {
      if (_tabController.index == 0) {
        floraList.removeAt(index);
      } else {
        faunaList.removeAt(index);
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text("Edit Flora & Fauna"),
        backgroundColor: primaryColor,
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(50),
          child: Container(
            color: Colors.white, // TAB BAR BACKGROUND WHITE
            child: TabBar(
              controller: _tabController,
              // Remove the underline
              indicator: BoxDecoration(),
              labelColor: primaryColor,
              unselectedLabelColor: Colors.grey,
              tabs: const [
                Tab(icon: Icon(Icons.local_florist, color: Color(0xFF4FBF26)), text: "Flora"),
                Tab(icon: Icon(Icons.pets, color: Color(0xFF4FBF26)), text: "Fauna"),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _buildList(floraList),
          _buildList(faunaList),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        backgroundColor: primaryColor,
        onPressed: () {
          showDialog(
            context: context,
            builder: (context) => AlertDialog(
              title: Text(_tabController.index == 0 ? "Add New Flora" : "Add New Fauna"),
              content: TextField(
                controller: _controller,
                decoration: const InputDecoration(
                  hintText: "Enter name",
                  border: OutlineInputBorder(),
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () {
                    _controller.clear();
                    Navigator.pop(context);
                  },
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(backgroundColor: primaryColor),
                  onPressed: _addItem,
                  child: const Text("Add"),
                ),
              ],
            ),
          );
        },
        child: const Icon(Icons.add),
      ),
    );
  }

  Widget _buildList(List<String> list) {
    if (list.isEmpty) {
      return const Center(child: Text("No items added yet"));
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, index) {
        return Card(
          elevation: 3,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          child: ListTile(
            title: Text(
              list[index],
              style: const TextStyle(fontWeight: FontWeight.w500),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.edit, color: Colors.blue),
                  onPressed: () => _editItem(index),
                ),
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.red),
                  onPressed: () => _deleteItem(index),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}