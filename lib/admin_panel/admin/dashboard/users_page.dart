import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

class UsersPage extends StatefulWidget {
  const UsersPage({super.key});

  @override
  State<UsersPage> createState() => _UsersPageState();
}

class _UsersPageState extends State<UsersPage> {
  // This map stores the data of the user the admin clicks on
  Map<String, dynamic>? selectedUser; 
  String searchQuery = ""; 

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      // Switching between the searchable list and the detail fields
      body: selectedUser == null ? _buildUserListPage() : _buildUserDetail(),
      
      // FIXED: Unique heroTag to stop the "Multiple Heroes" crash
      floatingActionButton: selectedUser == null ? FloatingActionButton(
        heroTag: "btn_users_list", 
        backgroundColor: const Color(0xFF4FBF26),
        onPressed: () {},
        child: const Icon(Icons.person_search),
      ) : null, // Hide FAB when in detail view
    );
  }

  /// 1. Users List View
  Widget _buildUserListPage() {
    return StreamBuilder<QuerySnapshot>(
      stream: FirebaseFirestore.instance.collection('users').snapshots(),
      builder: (context, snapshot) {
        if (snapshot.hasError) return const Center(child: Text("Error loading data"));
        if (snapshot.connectionState == ConnectionState.waiting) {
          return const Center(child: CircularProgressIndicator(color: Color(0xFF4FBF26)));
        }

        final userDocs = snapshot.data!.docs.where((doc) {
          final data = doc.data() as Map<String, dynamic>;
          final name = (data['full name'] ?? "").toString().toLowerCase();
          return name.contains(searchQuery.toLowerCase());
        }).toList();

        return Column(
          children: [
            Container(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      "Total Users: ${userDocs.length}",
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    onChanged: (value) => setState(() => searchQuery = value),
                    decoration: InputDecoration(
                      hintText: "Search by full name...",
                      prefixIcon: const Icon(Icons.search, color: Color(0xFF4FBF26)),
                      filled: true,
                      fillColor: const Color(0xFFEFF5EB),
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(25),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: ListView.builder(
                padding: const EdgeInsets.symmetric(horizontal: 16),
                itemCount: userDocs.length,
                itemBuilder: (context, index) {
                  final user = userDocs[index].data() as Map<String, dynamic>;
                  return GestureDetector(
                    onTap: () => setState(() => selectedUser = user),
                    child: Container(
                      margin: const EdgeInsets.symmetric(vertical: 8),
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(25),
                        boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
                      ),
                      child: Row(
                        children: [
                          const CircleAvatar(
                            backgroundColor: Color(0xFF4FBF26),
                            child: Icon(Icons.person, color: Colors.black),
                          ),
                          const SizedBox(width: 16),
                          Text(
                            user["fullName"]?.toString() ?? "Unnamed User", 
                            style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        );
      },
    );
  }

  /// 2. User Detail View (Fixed "N/A" issue)
  Widget _buildUserDetail() {
    // We use the local variable 'user' to ensure data is mapped correctly
    final Map<String, dynamic> user = selectedUser!;

    return SingleChildScrollView(
      padding: const EdgeInsets.all(16),
      child: Column(
        children: [
          Align(
            alignment: Alignment.centerLeft,
            child: IconButton(
              onPressed: () => setState(() => selectedUser = null),
              icon: const Icon(Icons.arrow_back, color: Color(0xFF4FBF26)),
            ),
          ),
          const SizedBox(height: 10),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(25),
              boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 6)],
            ),
            child: Column(
              children: [
                const CircleAvatar(
                  radius: 40,
                  backgroundColor: Color(0xFF4FBF26),
                  child: Icon(Icons.person, size: 40, color: Colors.black),
                ),
                const SizedBox(height: 20),
                // FIXED: These fields now pull directly from the 'user' map keys
                _infoField("Full Name", user["fullName"]),
                _infoField("Email", user["email"]),
                _infoField("Date of Birth", user["dob"]),
                _infoField("Age", user["age"]),
                _infoField("Gender", user["gender"]),
                _infoField("Nationality", user["nationality"]),
                _infoField("Contact", user["contact"]),
              ],
            ),
          ),
        ],
      ),
    );
  }

  /// Helper widget for the detail rows
  Widget _infoField(String label, dynamic value) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12.0),
      child: TextFormField(
        // If the value from Firebase is null, it shows "Not Provided"
        initialValue: value?.toString() ?? "Not Provided",
        readOnly: true,
        decoration: InputDecoration(
          labelText: label,
          filled: true,
          fillColor: const Color(0xFFEFF5EB),
          border: OutlineInputBorder(
            borderRadius: BorderRadius.circular(12),
            borderSide: BorderSide.none,
          ),
          contentPadding: const EdgeInsets.symmetric(vertical: 14, horizontal: 12),
        ),
      ),
    );
  }
}