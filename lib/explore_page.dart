import 'dart:async';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart'; 
import 'package:cnp_navigator/animal_detail_page.dart';
import 'package:cnp_navigator/database/db_animals.dart';
import 'package:cnp_navigator/screens/rules/rules_page.dart';
import 'package:cnp_navigator/screens/chatbot/chatbot_page.dart';
import '../../shared/common_layout.dart';

class ExplorePage extends StatefulWidget {
  const ExplorePage({super.key});

  @override
  State<ExplorePage> createState() => _ExplorePageState();
}

class _ExplorePageState extends State<ExplorePage> {
  // --- STATE VARIABLES ---
  String? selectedCategory;
  String _searchText = "";
  final TextEditingController _searchController = TextEditingController();
  final AnimalQueryService _queryService = AnimalQueryService();

  late final Stream<List<Animal>> _animalsStream;

  // --- CAROUSEL STATE ---
  final PageController _pageController = PageController();
  int _currentPage = 0;
  Timer? _timer;
  final List<String> _carouselImages = [
    "assets/images/rhino-1.jpg",
    "assets/images/canoe riding.jpg",
    "assets/images/chitwan_swamp.jpg",
    "assets/images/deer.webp",
    "assets/images/jeep safari.jpg",
  ];

  @override
  void initState() {
    super.initState();
    _animalsStream = _queryService.streamAnimals();
    _startAutoSlider();
  }

  void _startAutoSlider() {
    _timer = Timer.periodic(const Duration(seconds: 5), (timer) {
      if (_pageController.hasClients) {
        int next = (_currentPage + 1) % _carouselImages.length;
        _pageController.animateToPage(
          next,
          duration: const Duration(milliseconds: 800),
          curve: Curves.easeInOutCubic,
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  // --- NAVIGATION HELPERS ---
  Future<void> _launchGoogleMaps() async {
    final Uri url = Uri.parse("https://www.google.com/maps/search/?api=1&query=Chitwan+National+Park");
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      debugPrint("Could not launch maps");
    }
  }

  // --- REFINED CATEGORY LOGIC ---
  Widget _buildRefinedCategoryFilter() {
    final categories = [
      'Mammals', 
      'Trees & Plants', 
      'Reptiles', 
      'Amphibians', 
      'Butterflies'
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            const Text(
              'Refine by Category',
              style: TextStyle(fontWeight: FontWeight.bold, color: Color(0xFF4FBF26), fontSize: 16),
            ),
            if (selectedCategory != null || _searchText.isNotEmpty)
              TextButton(
                onPressed: _clearFilters,
                child: const Text('Reset All', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          physics: const BouncingScrollPhysics(),
          child: Row(
            children: categories.map((cat) {
              final isSelected = selectedCategory == cat;
              return Padding(
                padding: const EdgeInsets.only(right: 10),
                child: ChoiceChip(
                  label: Text(cat),
                  selected: isSelected,
                  onSelected: (selected) {
                    setState(() {
                      selectedCategory = selected ? cat : null;
                    });
                  },
                  selectedColor: const Color(0xFF4FBF26),
                  backgroundColor: Colors.white,
                  labelStyle: TextStyle(
                    color: isSelected ? Colors.white : Colors.black87,
                    fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: BorderSide(color: isSelected ? Colors.transparent : Colors.grey.shade300),
                  ),
                  elevation: isSelected ? 4 : 0,
                ),
              );
            }).toList(),
          ),
        ),
      ],
    );
  }

  // --- THE ENCYCLOPEDIA (HORIZONTAL LIST) ---
  Widget _buildWildlifeEncyclopedia() {
    return SliverToBoxAdapter(
      child: StreamBuilder<List<Animal>>(
        stream: _animalsStream,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const SizedBox(height: 200, child: Center(child: CircularProgressIndicator()));
          }
          if (!snapshot.hasData || snapshot.data!.isEmpty) {
            return const SizedBox(height: 100, child: Center(child: Text("Wildlife data unavailable.")));
          }

          final filteredList = _applyFilters(snapshot.data!);
          
          if (filteredList.isEmpty) {
            return const SizedBox(height: 150, child: Center(child: Text("No species match your filter.")));
          }

          return SizedBox(
            height: 280,
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
              scrollDirection: Axis.horizontal,
              physics: const BouncingScrollPhysics(),
              itemCount: filteredList.length,
              itemBuilder: (context, index) {
                final animal = filteredList[index];
                return _buildSpeciesCard(animal);
              },
            ),
          );
        },
      ),
    );
  }

  Widget _buildSpeciesCard(Animal animal) {
    return GestureDetector(
      onTap: () => Navigator.push(
        context,
        MaterialPageRoute(
          builder: (context) => AnimalDetailPage(animal: {
            'name': animal.name,
            'nepaliName': animal.nepaliName,
            'category': animal.category,
            'status': animal.status,
            'habitat': animal.habitat,
            'description': animal.description,
            'mainImg': animal.mainImg,
            'moreImg': animal.moreImg,
          }),
        ),
      ),
      child: Container(
        width: 200,
        margin: const EdgeInsets.only(right: 18, bottom: 10),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(24),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.06),
              blurRadius: 12,
              offset: const Offset(0, 6),
            )
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Expanded(
              flex: 3,
              child: ClipRRect(
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
                child: Stack(
                  children: [
                    Image.network(
                      animal.mainImg,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (c, e, s) => Container(
                        color: Colors.green.shade50,
                        child: const Icon(Icons.nature_outlined, color: Colors.green),
                      ),
                    ),
                    Positioned(
                      top: 10,
                      right: 10,
                      child: Container(
                        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                        decoration: BoxDecoration(
                          color: Colors.black45,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Text(
                          animal.category,
                          style: const TextStyle(color: Colors.white, fontSize: 10),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Expanded(
              flex: 2,
              child: Padding(
                padding: const EdgeInsets.all(12.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      animal.name,
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      animal.nepaliName.isNotEmpty ? animal.nepaliName : "Species info",
                      style: TextStyle(color: Colors.grey.shade600, fontSize: 12),
                    ),
                    const Spacer(),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                      decoration: BoxDecoration(
                        color: const Color(0xFF4FBF26).withOpacity(0.12),
                        borderRadius: BorderRadius.circular(6),
                      ),
                      child: Text(
                        animal.status,
                        style: const TextStyle(
                          fontSize: 10,
                          color: Color(0xFF4FBF26),
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            )
          ],
        ),
      ),
    );
  }

  // --- HELPER LOGIC ---
  void _clearFilters() {
    setState(() {
      selectedCategory = null;
      _searchText = "";
      _searchController.clear();
    });
  }

  List<Animal> _applyFilters(List<Animal> all) {
    return all.where((animal) {
      final matchesCategory = selectedCategory == null ||
          animal.category.toLowerCase() == selectedCategory!.toLowerCase();
      final matchesSearch = _searchText.isEmpty ||
          animal.name.toLowerCase().contains(_searchText.toLowerCase()) ||
          animal.nepaliName.toLowerCase().contains(_searchText.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return CommonLayout(
      showHeader: false, 
      child: Scaffold(
        backgroundColor: const Color(0xFFF4F7F5),
        floatingActionButton: _buildChatbotFAB(context),
        body: CustomScrollView(
          physics: const BouncingScrollPhysics(),
          slivers: [
            SliverAppBar(
              expandedHeight: 280.0,
              pinned: true,
              stretch: true,
              backgroundColor: const Color(0xFF4FBF26),
              flexibleSpace: FlexibleSpaceBar(
                centerTitle: true,
                title: const Text('EXPLORE CHITWAN',
                    style: TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                        letterSpacing: 1.5,
                        fontSize: 16)),
                background: _buildCarouselStack(),
              ),
              actions: [
                IconButton(
                  icon: const Icon(Icons.info_outline_rounded, color: Colors.white),
                  onPressed: () => Navigator.push(
                      context, MaterialPageRoute(builder: (context) => const RulesPage())),
                )
              ],
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildSearchBar(),
                    const SizedBox(height: 20),
                    _buildRefinedCategoryFilter(),
                  ],
                ),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 16.0),
                child: _buildOverviewSection(),
              ),
            ),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 25, 16, 10),
                child: _buildSectionHeader('🐅 Wildlife Encyclopedia', 'Discover the park residents'),
              ),
            ),

            _buildWildlifeEncyclopedia(),

            SliverToBoxAdapter(
              child: Padding(
                padding: const EdgeInsets.all(16.0),
                child: Column(
                  children: [
                    _buildSectionHeader('📅 Best Time to Visit', 'Sighting Forecast'),
                    const SizedBox(height: 10),
                    _buildBestTimeTable(),
                    const SizedBox(height: 25),
                    _buildSafetyBanner(context),
                    const SizedBox(height: 100),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildOverviewSection() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(20)),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
        _Stat(Icons.landscape, '952', 'km²', onTap: _launchGoogleMaps),
        _Stat(Icons.pets, '68', 'Species', onTap: () {}),
        _Stat(Icons.water_drop, '3', 'Rivers', onTap: () {}),
      ]),
    );
  }

  Widget _buildCarouselStack() {
    return Stack(
      fit: StackFit.expand,
      children: [
        PageView.builder(
          controller: _pageController,
          itemCount: _carouselImages.length,
          onPageChanged: (idx) => setState(() => _currentPage = idx),
          itemBuilder: (ctx, i) => Image.asset(_carouselImages[i], fit: BoxFit.cover),
        ),
        const DecoratedBox(
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter, end: Alignment.bottomCenter,
              colors: [Colors.transparent, Colors.black87],
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildSearchBar() {
    return Container(
      decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(15),
          boxShadow: const [BoxShadow(color: Colors.black12, blurRadius: 10)]),
      child: TextField(
        controller: _searchController,
        onChanged: (val) => setState(() => _searchText = val),
        decoration: InputDecoration(
          hintText: 'Search species or trees...',
          prefixIcon: const Icon(Icons.search, color: Color(0xFF4FBF26)),
          border: InputBorder.none,
          contentPadding: const EdgeInsets.symmetric(vertical: 15),
        ),
      ),
    );
  }

  Widget _buildChatbotFAB(BuildContext context) {
    return Container(
      height: 55, width: 55,
      decoration: BoxDecoration(color: const Color(0xFFAD1457), borderRadius: BorderRadius.circular(15)),
      child: IconButton(icon: const Icon(Icons.chat_bubble_outline_rounded, color: Colors.white),
        onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const ChatbotPage())),
      ),
    );
  }

  Widget _buildBestTimeTable() {
    return Container(
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(15)),
      child: const Column(children: [
        _SeasonRow('Oct - Mar', 'Peak Season - Best Visibility', Colors.green),
        Divider(height: 1),
        _SeasonRow('Apr - Jun', 'Safari Season - Tiger Sightings', Colors.orange),
      ]),
    );
  }

  Widget _buildSafetyBanner(BuildContext context) {
    return InkWell(
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (context) => const RulesPage())),
      child: Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(gradient: const LinearGradient(colors: [Color(0xFF2E7D32), Color(0xFF1B5E20)]), borderRadius: BorderRadius.circular(20)),
        child: const Row(children: [
          Icon(Icons.security, color: Colors.white), SizedBox(width: 15),
          Expanded(child: Text('Essential Safety Guide', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold))),
          Icon(Icons.chevron_right, color: Colors.white),
        ]),
      ),
    );
  }

  Widget _buildSectionHeader(String title, String sub) {
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(title, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.w900, color: Color(0xFF4FBF26))),
      Text(sub, style: const TextStyle(fontSize: 12, color: Colors.grey)),
    ]);
  }
}

class _Stat extends StatelessWidget {
  final IconData icon;
  final String val;
  final String label;
  final VoidCallback onTap;
  
  const _Stat(this.icon, this.val, this.label, {required this.onTap});
  
  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      child: Column(children: [
        Icon(icon, color: Colors.green),
        Text(val, style: const TextStyle(fontWeight: FontWeight.bold)),
        Text(label, style: const TextStyle(fontSize: 10))
      ]),
    );
  }
}

class _SeasonRow extends StatelessWidget {
  final String date;
  final String desc;
  final Color color;
  
  const _SeasonRow(this.date, this.desc, this.color);
  
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(15),
      child: Row(children: [
        Container(width: 4, height: 18, color: color),
        const SizedBox(width: 15),
        Text(date, style: const TextStyle(fontWeight: FontWeight.bold)),
        const SizedBox(width: 10),
        Expanded(child: Text(desc, style: const TextStyle(fontSize: 12, color: Colors.black54)))
      ]),
    );
  }
}