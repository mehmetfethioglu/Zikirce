import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:lugat/features/lore_book/models/lore_entry_model.dart';

class LoreBookState {
  final List<LoreEntry> entries;
  final String selectedCategory;
  final String searchQuery;

  LoreBookState({
    required this.entries,
    this.selectedCategory = 'Tümü',
    this.searchQuery = '',
  });

  List<LoreEntry> get filteredEntries {
    return entries.where((e) {
      final matchesCategory = selectedCategory == 'Tümü' || e.category == selectedCategory;
      final matchesSearch = searchQuery.isEmpty ||
          e.title.toLowerCase().contains(searchQuery.toLowerCase()) ||
          e.fullContent.toLowerCase().contains(searchQuery.toLowerCase());
      return matchesCategory && matchesSearch;
    }).toList();
  }

  LoreBookState copyWith({
    List<LoreEntry>? entries,
    String? selectedCategory,
    String? searchQuery,
  }) {
    return LoreBookState(
      entries: entries ?? this.entries,
      selectedCategory: selectedCategory ?? this.selectedCategory,
      searchQuery: searchQuery ?? this.searchQuery,
    );
  }
}

class LoreBookNotifier extends StateNotifier<LoreBookState> {
  LoreBookNotifier()
      : super(LoreBookState(
          entries: [
            LoreEntry(
              id: 'lore_1',
              title: 'İskenderiye Kütüphanesi Tomarları',
              category: 'Tarih',
              authorMascot: 'Sokrates',
              pageNumber: 1,
              fullContent:
                  'İskenderiye Kütüphanesi, Antik Mısır\'ın İskenderiye kentinde M.Ö. 3. yüzyılda kurulmuş insanlık tarihinin en görkemli bilgi merkezidir. Çağın tüm alimleri burada toplanmış ve felsefeden astronomiye yüz binlerce papirüs kopyalanmıştır.',
            ),
            LoreEntry(
              id: 'lore_2',
              title: 'Tıp Kanunu ve Karakter Tahlilleri',
              category: 'Sağlık & Tıp',
              authorMascot: 'İbn-i Sina',
              pageNumber: 2,
              fullContent:
                  'İbn-i Sina\'nın "El-Kanun fi\'t-Tıbb" adlı 5 cilttik eseri insan anatomisinden, şifalı bitkilerin sentezine ve psikolojik rahatsızlıkların fizyolojik kökenlerine kadar modern tıbbın temelini oluşturmuştur.',
            ),
            LoreEntry(
              id: 'lore_3',
              title: 'Uzay-Zaman ve Görelilik Kuramı',
              category: 'Uzay & Fizik',
              authorMascot: 'Albert Einstein',
              pageNumber: 3,
              fullContent:
                  'E=mc² denklemi kütle ile enerjinin eşdeğerliğini ifade eder. Yerçekimi bir kuvvet değil, devasa kütlelerin uzay-zaman dokusunda oluşturduğu bir bükülmedir.',
            ),
            LoreEntry(
              id: 'lore_4',
              title: 'Zamanın ve Kağıdın Serüveni',
              category: 'Tarih',
              authorMascot: 'Kadim Lügat',
              pageNumber: 4,
              fullContent:
                  'Bilginin saklanması için kil tabletlerden papirüse, parşömenden kağıda geçiş süreci insanlık medeniyetinin sıçrama noktasıdır. Yazı bilgiye süreklilik kazandırır.',
            ),
          ],
        ));

  void setCategory(String cat) {
    state = state.copyWith(selectedCategory: cat);
  }

  void setSearchQuery(String query) {
    state = state.copyWith(searchQuery: query);
  }
}

final loreBookProvider =
    StateNotifierProvider<LoreBookNotifier, LoreBookState>((ref) {
  return LoreBookNotifier();
});
