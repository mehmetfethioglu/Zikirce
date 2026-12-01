/// Mushaf okuma modları.
enum MushafReadingMode {
  mushaf, // Klasik Arapça Mushaf Sayfası
  ayatAndMeal, // Âyet + Meâl (Satır Altı & Karşılaştırmalı)
  mealOnly, // Meâl (Akıcı Kitap Modu veya Kart Modu)
  tafseer, // Tefsir Okuma Modu (Sayfadaki Âyetlerin Gerçek Tefsiri)
}
