import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/core/constants/app_colors.dart';
import 'package:lugat/features/knowledge_tree/models/skill_node_model.dart';
import 'package:lugat/features/knowledge_tree/providers/skill_tree_provider.dart';

class Structure3DItem {
  final String id;
  final String name;
  final String category;
  final String glbPath;
  final String sadGlbPath;
  final String imagePath;
  final String description;
  final Color themeColor;
  final int level;
  final int maxLevel;
  final int upgradeCostCoins;
  final int costKP;
  final bool isSkillNode;
  final String? buffDescription;

  Structure3DItem({
    required this.id,
    required this.name,
    required this.category,
    required this.glbPath,
    required this.sadGlbPath,
    required this.imagePath,
    required this.description,
    required this.themeColor,
    this.level = 1,
    this.maxLevel = 3,
    this.upgradeCostCoins = 150,
    this.costKP = 0,
    this.isSkillNode = false,
    this.buffDescription,
  });
}

class Structure3DFocusView extends ConsumerStatefulWidget {
  final String initialStructureId;
  final Function(String structureId)? onStartRestoration;

  const Structure3DFocusView({
    super.key,
    required this.initialStructureId,
    this.onStartRestoration,
  });

  @override
  ConsumerState<Structure3DFocusView> createState() => _Structure3DFocusViewState();
}

class _Structure3DFocusViewState extends ConsumerState<Structure3DFocusView> {
  late PageController _pageController;
  int _currentIndex = 0;
  double _rotationY = 0.0;
  double _rotationX = 0.0;
  bool _isRestoring = false;
  int _restorationTimeSeconds = 0;
  String _selectedCategoryFilter = 'Tümü';

  final List<Structure3DItem> _baseStructures = [
    // 🌿 Science Branches (Bilim Dalları)
    Structure3DItem(
      id: 'hist_1',
      name: '🏛️ Antik Felsefe Kökenleri',
      category: 'Bilim Dalı • Tarih & Felsefe',
      glbPath: 'assets/models/sokrates.glb',
      sadGlbPath: 'assets/models/sokrates_sad.glb',
      imagePath: 'assets/images/sokrates_avatar.png',
      description: 'İskenderiye ve Atina felsefe ekollerini kütüphaneye dahil eder.',
      themeColor: const Color(0xFFF59E0B),
      costKP: 100,
      isSkillNode: true,
      buffDescription: '+%10 Kütüphane Gelir Artışı (Sokrates Buff)',
    ),
    Structure3DItem(
      id: 'hist_2',
      name: '📜 Mezopotamya Tabletleri',
      category: 'Bilim Dalı • Tarih & Felsefe',
      glbPath: 'assets/models/harran_kulliyesi.glb',
      sadGlbPath: 'assets/models/harran_kulliyesi_sad.glb',
      imagePath: 'assets/images/harran_kulliyesi_3d.png',
      description: 'Çivi yazısı kadim tabletler ile bilgi derinleşir.',
      themeColor: const Color(0xFFD97706),
      costKP: 200,
      isSkillNode: true,
      buffDescription: '+%5 Extra Altın Çarpanı',
    ),
    Structure3DItem(
      id: 'med_1',
      name: '🌿 Şifahane ve Tıp İlimleri',
      category: 'Bilim Dalı • Sağlık & Tıp',
      glbPath: 'assets/models/ibn_sina.glb',
      sadGlbPath: 'assets/models/ibn_sina_sad.glb',
      imagePath: 'assets/images/ibn_sina_avatar.png',
      description: 'İbn-i Sina\'nın tıp kanunu öğretilerini kütüphaneye aktarır.',
      themeColor: const Color(0xFF10B981),
      costKP: 150,
      isSkillNode: true,
      buffDescription: 'İnşa Sürelerinde -%15 Hızlandırma (İbn-i Sina Buff)',
    ),
    Structure3DItem(
      id: 'med_2',
      name: '🧪 Botanik & Farmakoloji',
      category: 'Bilim Dalı • Sağlık & Tıp',
      glbPath: 'assets/models/calisma_masasi.glb',
      sadGlbPath: 'assets/models/calisma_masasi_sad.glb',
      imagePath: 'assets/images/calisma_masasi_3d.png',
      description: 'Doğal şifalı bitkiler koleksiyonu açılır.',
      themeColor: const Color(0xFF059669),
      costKP: 250,
      isSkillNode: true,
      buffDescription: '+10 Günlük Bonus Elmas',
    ),
    Structure3DItem(
      id: 'phys_1',
      name: '🔭 Kozmoloji & Görelilik',
      category: 'Bilim Dalı • Uzay & Fizik',
      glbPath: 'assets/models/einstein.glb',
      sadGlbPath: 'assets/models/einstein_sad.glb',
      imagePath: 'assets/images/einstein_avatar.png',
      description: 'Albert Einstein\'ın evren tezleri kütüphaneye davet edilir.',
      themeColor: const Color(0xFF8B5CF6),
      costKP: 200,
      isSkillNode: true,
      buffDescription: '+%20 Odaklanma Puanı Bonusu (Einstein Buff)',
    ),
    Structure3DItem(
      id: 'phys_2',
      name: '⚛️ Kuantum Teorisi',
      category: 'Bilim Dalı • Uzay & Fizik',
      glbPath: 'assets/models/usturlap_gozlemevi.glb',
      sadGlbPath: 'assets/models/usturlap_gozlemevi_sad.glb',
      imagePath: 'assets/images/usturlap_gozlemevi_3d.png',
      description: 'Atom altı parçacıklar ve mikro evren araştırması.',
      themeColor: const Color(0xFF6D28D9),
      costKP: 300,
      isSkillNode: true,
      buffDescription: 'Pomodoro Ödül Çarpanı 2x',
    ),

    // 🏛️ Library 3D Structures
    Structure3DItem(
      id: 'harran_kulliyesi',
      name: '🏛️ Harran Külliyesi & Kadim Akademi',
      category: 'Ana Mimari',
      glbPath: 'assets/models/harran_kulliyesi.glb',
      sadGlbPath: 'assets/models/harran_kulliyesi_sad.glb',
      imagePath: 'assets/images/harran_kulliyesi_3d.png',
      description: 'Dünyanın en eski üniversitelerinden Harran Akademi Binası. Felsefe ve bilim merkezi.',
      themeColor: const Color(0xFFF59E0B),
      level: 1,
      upgradeCostCoins: 250,
    ),
    Structure3DItem(
      id: 'kumbet_evler',
      name: '🛖 Harran Kümbet Evleri',
      category: 'Tarihi Yerleşim',
      glbPath: 'assets/models/kumbet_evler.glb',
      sadGlbPath: 'assets/models/kumbet_evler_sad.glb',
      imagePath: 'assets/images/kumbet_evler_3d.png',
      description: 'Bin yıllık konik tuğla kubbeli geleneksel Harran evleri. Doğal iklimlendirme.',
      themeColor: const Color(0xFFD97706),
      level: 1,
      upgradeCostCoins: 180,
    ),
    Structure3DItem(
      id: 'usturlap_gozlemevi',
      name: '🔭 Astronomi Gözlemevi & Usturlap',
      category: 'Bilim & Uzay',
      glbPath: 'assets/models/usturlap_gozlemevi.glb',
      sadGlbPath: 'assets/models/usturlap_gozlemevi_sad.glb',
      imagePath: 'assets/images/usturlap_gozlemevi_3d.png',
      description: 'Gökbilimcilerin yıldızları haritaladığı pirinç usturlap rasathanesi.',
      themeColor: const Color(0xFF8B5CF6),
      level: 1,
      upgradeCostCoins: 200,
    ),
    Structure3DItem(
      id: 'kadim_kitaplik',
      name: '📚 Kadim Kitaplık',
      category: 'Kütüphane Mobilyası',
      glbPath: 'assets/models/kadim_kitaplik.glb',
      sadGlbPath: 'assets/models/kadim_kitaplik_sad.glb',
      imagePath: 'assets/images/kadim_kitaplik_3d.png',
      description: 'Binlerce el yazması eseri muhafaza eden ceviz oyma kitaplıklar.',
      themeColor: const Color(0xFF10B981),
      level: 1,
      upgradeCostCoins: 120,
    ),
    Structure3DItem(
      id: 'calisma_masasi',
      name: '✍️ Saray Çalışma Masası',
      category: 'Kütüphane Mobilyası',
      glbPath: 'assets/models/calisma_masasi.glb',
      sadGlbPath: 'assets/models/calisma_masasi_sad.glb',
      imagePath: 'assets/images/calisma_masasi_3d.png',
      description: 'Bilginlerin parşömen kaleme aldığı meşe çalışma masası.',
      themeColor: const Color(0xFF3B82F6),
      level: 1,
      upgradeCostCoins: 100,
    ),
    Structure3DItem(
      id: 'sokrates',
      name: '🎭 Maskot: Sokrates',
      category: 'Bilgin Maskot',
      glbPath: 'assets/models/sokrates.glb',
      sadGlbPath: 'assets/models/sokrates_sad.glb',
      imagePath: 'assets/images/sokrates_avatar.png',
      description: 'Felsefenin kurucusu Sokrates. Kütüphanene felsefe puanı ve rehberlik katar.',
      themeColor: const Color(0xFFF59E0B),
      level: 1,
      upgradeCostCoins: 300,
    ),
    Structure3DItem(
      id: 'ibn_sina',
      name: '🎭 Maskot: İbn-i Sina',
      category: 'Bilgin Maskot',
      glbPath: 'assets/models/ibn_sina.glb',
      sadGlbPath: 'assets/models/ibn_sina_sad.glb',
      imagePath: 'assets/images/ibn_sina_avatar.png',
      description: 'Tıbbın Kanunu yazarı İbn-i Sina. Şifa ve odaklanma hızına katkı sağlar.',
      themeColor: const Color(0xFF10B981),
      level: 1,
      upgradeCostCoins: 300,
    ),
    Structure3DItem(
      id: 'einstein',
      name: '🎭 Maskot: Albert Einstein',
      category: 'Bilgin Maskot',
      glbPath: 'assets/models/einstein.glb',
      sadGlbPath: 'assets/models/einstein_sad.glb',
      imagePath: 'assets/images/einstein_avatar.png',
      description: 'Görelilik kuramı babası Einstein. Fizik ve uzay bulmacalarında ilham verir.',
      themeColor: const Color(0xFF8B5CF6),
      level: 1,
      upgradeCostCoins: 300,
    ),
  ];

  List<Structure3DItem> get _filteredStructures {
    if (_selectedCategoryFilter == 'Bilim Dalları') {
      return _baseStructures.where((s) => s.isSkillNode).toList();
    } else if (_selectedCategoryFilter == 'Mimari') {
      return _baseStructures.where((s) => !s.isSkillNode && s.category.contains('Mimari')).toList();
    } else if (_selectedCategoryFilter == 'Maskotlar') {
      return _baseStructures.where((s) => s.category.contains('Maskot')).toList();
    }
    return _baseStructures;
  }

  @override
  void initState() {
    super.initState();
    _currentIndex = _baseStructures.indexWhere((s) => s.id == widget.initialStructureId);
    if (_currentIndex < 0) _currentIndex = 0;
    _pageController = PageController(initialPage: _currentIndex);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _startRestorationProcess(Structure3DItem item) {
    setState(() {
      _isRestoring = true;
      _restorationTimeSeconds = 30;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text("🔨 ${item.name} restorasyonu ve 3D inşası başladı! (30 sn)"),
        backgroundColor: AppColors.emeraldGreen,
        behavior: SnackBarBehavior.floating,
      ),
    );

    widget.onStartRestoration?.call(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final skillTreeState = ref.watch(skillTreeProvider);
    final skillTreeNotifier = ref.read(skillTreeProvider.notifier);
    final currentList = _filteredStructures;

    if (_currentIndex >= currentList.length) {
      _currentIndex = 0;
    }

    final categories = ['Tümü', 'Bilim Dalları', 'Mimari', 'Maskotlar'];

    return Container(
      height: MediaQuery.of(context).size.height * 0.90,
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF0F172A) : const Color(0xFFF8FAFC),
        borderRadius: const BorderRadius.vertical(top: Radius.circular(32)),
      ),
      child: Column(
        children: [
          // Drag Handle
          const SizedBox(height: 12),
          Container(
            width: 44,
            height: 5,
            decoration: BoxDecoration(
              color: Colors.grey.withValues(alpha: 0.4),
              borderRadius: BorderRadius.circular(10),
            ),
          ),

          // Header with KP Points Badge
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.emeraldGreen.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.view_in_ar_rounded, size: 16, color: AppColors.emeraldGreen),
                      const SizedBox(width: 6),
                      Text(
                        "${_currentIndex + 1} / ${currentList.length} 3D Nesne",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.emeraldGreen,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                  decoration: BoxDecoration(
                    color: AppColors.warmOchre.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Row(
                    children: [
                      const Icon(Icons.psychology, size: 15, color: AppColors.warmOchre),
                      const SizedBox(width: 4),
                      Text(
                        "${skillTreeState.knowledgePoints} KP",
                        style: const TextStyle(
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                          color: AppColors.warmOchre,
                        ),
                      ),
                    ],
                  ),
                ),
                const Spacer(),
                IconButton(
                  icon: const Icon(Icons.close_rounded),
                  onPressed: () => Navigator.of(context).pop(),
                ),
              ],
            ),
          ),

          // 3D Studio Category Filter Tabs
          SizedBox(
            height: 38,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: categories.length,
              itemBuilder: (ctx, i) {
                final cat = categories[i];
                final isSelected = cat == _selectedCategoryFilter;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    selectedColor: AppColors.emeraldGreen,
                    labelStyle: TextStyle(
                      color: isSelected ? Colors.white : (isDark ? Colors.grey.shade300 : Colors.black87),
                      fontSize: 12,
                      fontWeight: isSelected ? FontWeight.bold : FontWeight.normal,
                    ),
                    onSelected: (val) {
                      if (val) {
                        setState(() {
                          _selectedCategoryFilter = cat;
                          _currentIndex = 0;
                        });
                        if (_pageController.hasClients) {
                          _pageController.jumpToPage(0);
                        }
                      }
                    },
                  ),
                );
              },
            ),
          ),
          const SizedBox(height: 8),

          // PageView Carousel for 3D Structures
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                setState(() {
                  _currentIndex = index;
                  _rotationY = 0.0;
                  _rotationX = 0.0;
                });
              },
              itemCount: currentList.length,
              itemBuilder: (ctx, index) {
                final item = currentList[index];
                return _buildStructure3DCard(item, isDark, skillTreeState);
              },
            ),
          ),

          // Bottom Action & Restoration / KP Unlock Bar
          if (currentList.isNotEmpty)
            _buildRestorationActionBar(currentList[_currentIndex], isDark, skillTreeState, skillTreeNotifier),
        ],
      ),
    );
  }

  Widget _buildStructure3DCard(Structure3DItem item, bool isDark, SkillTreeState skillTreeState) {
    final skillNode = item.isSkillNode
        ? skillTreeState.nodes.firstWhere((n) => n.id == item.id,
            orElse: () => SkillNode(
                  id: item.id,
                  title: item.name,
                  category: item.category,
                  description: item.description,
                  costKP: item.costKP,
                  buffDescription: item.buffDescription ?? '',
                ))
        : null;

    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20),
        child: Column(
          children: [
            // Category Tag & Title
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: item.themeColor.withValues(alpha: 0.15),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Text(
                item.category.toUpperCase(),
                style: TextStyle(
                  fontSize: 10,
                  fontWeight: FontWeight.bold,
                  color: item.themeColor,
                  letterSpacing: 1.1,
                ),
              ),
            ),
            const SizedBox(height: 6),
            Text(
              item.name,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.bold,
                color: isDark ? Colors.white : Colors.black87,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              item.isSkillNode
                  ? "🌿 Bilim Dalı & Yetenek Düğümü"
                  : "🧊 Modüler 3D Yapı • ${item.glbPath}",
              style: const TextStyle(fontSize: 11, color: Colors.grey),
            ),

            const SizedBox(height: 16),

            // Pure Native Flutter 3D Interactive Stage Canvas
            GestureDetector(
              onPanUpdate: (details) {
                setState(() {
                  _rotationY += details.delta.dx * 0.015;
                  _rotationX -= details.delta.dy * 0.015;
                  _rotationX = _rotationX.clamp(-0.45, 0.45);
                });
              },
              child: Stack(
                alignment: Alignment.center,
                children: [
                  // 3D Matrix Transform Stage Card
                  Transform(
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, 0.0012)
                      ..rotateY(_rotationY)
                      ..rotateX(_rotationX),
                    alignment: Alignment.center,
                    child: Container(
                      width: 270,
                      height: 230,
                      decoration: BoxDecoration(
                        color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: (skillNode?.isUnlocked ?? false)
                              ? AppColors.emeraldGreen
                              : item.themeColor.withValues(alpha: 0.7),
                          width: 2.5,
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: item.themeColor.withValues(alpha: 0.35),
                            blurRadius: 24,
                            spreadRadius: 3,
                          ),
                        ],
                      ),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: Stack(
                          fit: StackFit.expand,
                          children: [
                            Image.asset(
                              item.imagePath,
                              fit: BoxFit.cover,
                            ),

                            // Ambient Glassmorphism Vignette Ring & Glow
                            Container(
                              decoration: BoxDecoration(
                                gradient: RadialGradient(
                                  colors: [
                                    Colors.transparent,
                                    Colors.black.withValues(alpha: 0.45),
                                  ],
                                  stops: const [0.55, 1.0],
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),

                  // Gesture Touch Hint Ribbon
                  Positioned(
                    bottom: 12,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                      decoration: BoxDecoration(
                        color: Colors.black.withValues(alpha: 0.75),
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: Colors.white.withValues(alpha: 0.35)),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.threed_rotation, size: 14, color: AppColors.warmOchre),
                          SizedBox(width: 6),
                          Text(
                            "Parmağınla 360° Sürükle & 3D İncele",
                            style: TextStyle(fontSize: 10, color: Colors.white, fontWeight: FontWeight.bold),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 14),

            // Skill Buff Badge if applicable
            if (item.buffDescription != null && item.buffDescription!.isNotEmpty) ...[
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                decoration: BoxDecoration(
                  color: AppColors.warmOchre.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppColors.warmOchre.withValues(alpha: 0.4)),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.bolt, color: AppColors.warmOchre, size: 16),
                    const SizedBox(width: 6),
                    Text(
                      item.buffDescription!,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.bold,
                        color: AppColors.warmOchre,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 10),
            ],

            Text(
              item.description,
              style: TextStyle(
                fontSize: 13,
                color: isDark ? Colors.grey.shade300 : Colors.grey.shade700,
                height: 1.3,
              ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildRestorationActionBar(
    Structure3DItem item,
    bool isDark,
    SkillTreeState skillTreeState,
    SkillTreeNotifier skillTreeNotifier,
  ) {
    final skillNode = item.isSkillNode
        ? skillTreeState.nodes.firstWhere((n) => n.id == item.id,
            orElse: () => SkillNode(
                  id: item.id,
                  title: item.name,
                  category: item.category,
                  description: item.description,
                  costKP: item.costKP,
                  buffDescription: item.buffDescription ?? '',
                ))
        : null;

    final isUnlocked = skillNode?.isUnlocked ?? false;

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: isDark ? const Color(0xFF1E293B) : Colors.white,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(28)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 16,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        top: false,
        child: Column(
          children: [
            Row(
              children: [
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      item.isSkillNode ? "Kilit Açma Maliyeti" : "Restorasyon Maliyeti",
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    Row(
                      children: [
                        Icon(
                          item.isSkillNode ? Icons.psychology : Icons.monetization_on,
                          color: item.isSkillNode ? AppColors.emeraldGreen : AppColors.warmOchre,
                          size: 18,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.isSkillNode
                              ? "${item.costKP} KP"
                              : "${item.upgradeCostCoins} Altın",
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: item.isSkillNode ? AppColors.emeraldGreen : AppColors.warmOchre,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
                const Spacer(),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Text(
                      item.isSkillNode ? "Bilgi Puanı Bakiyen" : "İnşaat Süresi",
                      style: const TextStyle(fontSize: 11, color: Colors.grey),
                    ),
                    Row(
                      children: [
                        Icon(
                          item.isSkillNode ? Icons.stars : Icons.timer_outlined,
                          color: item.isSkillNode ? AppColors.warmOchre : AppColors.emeraldGreen,
                          size: 16,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          item.isSkillNode
                              ? "${skillTreeState.knowledgePoints} KP"
                              : (_isRestoring ? "$_restorationTimeSeconds sn" : "30 saniye"),
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                            color: item.isSkillNode ? AppColors.warmOchre : AppColors.emeraldGreen,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ],
            ),
            const SizedBox(height: 14),

            Row(
              children: [
                Expanded(
                  child: item.isSkillNode
                      ? ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: isUnlocked ? Colors.grey : AppColors.emeraldGreen,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: isUnlocked ? 0 : 4,
                          ),
                          onPressed: isUnlocked
                              ? null
                              : () {
                                  final ok = skillTreeNotifier.unlockNode(item.id);
                                  if (!ok) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(
                                        content: Text("Yetersiz Bilgi Puanı (KP)! Bulmacaları çözerek KP kazan."),
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  } else {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(
                                        content: Text("✨ ${item.name} başarıyla açıldı!"),
                                        backgroundColor: AppColors.emeraldGreen,
                                        behavior: SnackBarBehavior.floating,
                                      ),
                                    );
                                  }
                                },
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(
                                isUnlocked ? Icons.check_circle : Icons.auto_awesome,
                                color: Colors.white,
                              ),
                              const SizedBox(width: 8),
                              Text(
                                isUnlocked ? "Bilim Dalı Açıldı ✨" : "KP ile Bilim Dalını Aç ✨",
                                style: const TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.white,
                                ),
                              ),
                            ],
                          ),
                        )
                      : ElevatedButton(
                          style: ElevatedButton.styleFrom(
                            backgroundColor: item.themeColor,
                            padding: const EdgeInsets.symmetric(vertical: 14),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                            elevation: 4,
                          ),
                          onPressed: _isRestoring ? null : () => _startRestorationProcess(item),
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(_isRestoring ? Icons.engineering_rounded : Icons.build_circle_rounded, color: Colors.white),
                              const SizedBox(width: 8),
                              Text(
                                _isRestoring ? "Restorasyon Sürüyor..." : "3D Yapıyı Restore Et",
                                style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.white),
                              ),
                            ],
                          ),
                        ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
