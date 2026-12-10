import 'package:flutter/material.dart';
import '../../../domain/home_quick_card_id.dart';

/// Static UI metadata for a customizable home quick-access card.
class HomeQuickCardMeta {
  final HomeQuickCardId id;
  final Key widgetKey;
  final String shortTitleTr;
  final String shortTitleEn;
  final String fullTitleTr;
  final String fullTitleEn;
  final String descriptionTr;
  final String descriptionEn;
  final IconData icon;
  final bool isGoldTinted;

  const HomeQuickCardMeta({
    required this.id,
    required this.widgetKey,
    required this.shortTitleTr,
    required this.shortTitleEn,
    required this.fullTitleTr,
    required this.fullTitleEn,
    required this.descriptionTr,
    required this.descriptionEn,
    required this.icon,
    this.isGoldTinted = false,
  });

  String shortTitle(bool isTr) => isTr ? shortTitleTr : shortTitleEn;
  String fullTitle(bool isTr) => isTr ? fullTitleTr : fullTitleEn;
  String description(bool isTr) => isTr ? descriptionTr : descriptionEn;
}

const Map<HomeQuickCardId, HomeQuickCardMeta> _quickCardCatalog = {
  HomeQuickCardId.kaza: HomeQuickCardMeta(
    id: HomeQuickCardId.kaza,
    widgetKey: Key('home_quick_access_kaza'),
    shortTitleTr: 'Telafi',
    shortTitleEn: 'Make-up',
    fullTitleTr: 'Telafi Görevleri',
    fullTitleEn: 'Make-up Tasks',
    descriptionTr: 'Kaza namazı ve oruç takibi',
    descriptionEn: 'Qada prayer & fasting tracker',
    icon: Icons.fact_check_rounded,
  ),
  HomeQuickCardId.qibla: HomeQuickCardMeta(
    id: HomeQuickCardId.qibla,
    widgetKey: Key('home_quick_access_qibla'),
    shortTitleTr: 'Kıble',
    shortTitleEn: 'Qibla',
    fullTitleTr: 'Kıble',
    fullTitleEn: 'Qibla Finder',
    descriptionTr: '3D kıble pusulası ve yön bulucu',
    descriptionEn: '3D Qibla compass & finder',
    icon: Icons.explore_rounded,
  ),
  HomeQuickCardId.goals: HomeQuickCardMeta(
    id: HomeQuickCardId.goals,
    widgetKey: Key('home_quick_access_goals'),
    shortTitleTr: 'Altın Gün',
    shortTitleEn: 'Golden Day',
    fullTitleTr: 'Altın Gün Görevleri',
    fullTitleEn: 'Golden Day Tasks',
    descriptionTr: 'Günlük hedefler ve altın gün takibi',
    descriptionEn: 'Daily goals & golden day progress',
    icon: Icons.workspace_premium_rounded,
  ),
  HomeQuickCardId.hafizlik: HomeQuickCardMeta(
    id: HomeQuickCardId.hafizlik,
    widgetKey: Key('home_quick_access_hafizlik'),
    shortTitleTr: 'Hafızlık',
    shortTitleEn: 'Hifz',
    fullTitleTr: 'Hafızlık',
    fullTitleEn: 'Hifz Desk',
    descriptionTr: 'Hafızlık rahlesi, FSRS tekrarları ve yeni ders',
    descriptionEn: 'Hifz desk, FSRS reviews & daily lesson',
    icon: Icons.school_rounded,
  ),
  HomeQuickCardId.tilavet: HomeQuickCardMeta(
    id: HomeQuickCardId.tilavet,
    widgetKey: Key('home_quick_access_tilavet'),
    shortTitleTr: 'Tilâvet',
    shortTitleEn: 'Sajdah',
    fullTitleTr: 'Tilâvet Secdesi',
    fullTitleEn: 'Sajdah Tilawah',
    descriptionTr: 'Secde ayetleri rehberi ve borç takibi',
    descriptionEn: 'Sajdah verses guide & tracker',
    icon: Icons.mosque_rounded,
  ),
  HomeQuickCardId.prayerAlerts: HomeQuickCardMeta(
    id: HomeQuickCardId.prayerAlerts,
    widgetKey: Key('home_quick_access_prayer_alerts'),
    shortTitleTr: 'Ezan',
    shortTitleEn: 'Adhan',
    fullTitleTr: 'Ezan & Bildirimler',
    fullTitleEn: 'Adhan & Alerts',
    descriptionTr: 'Vakit bildirim ve ezan ses ayarları',
    descriptionEn: 'Prayer time & adhan alert settings',
    icon: Icons.notifications_active_outlined,
  ),
  HomeQuickCardId.hatimDuasi: HomeQuickCardMeta(
    id: HomeQuickCardId.hatimDuasi,
    widgetKey: Key('home_quick_access_hatim_duasi'),
    shortTitleTr: 'Hatim Duası',
    shortTitleEn: 'Khatam Dua',
    fullTitleTr: 'Hatim Duası',
    fullTitleEn: 'Khatam Dua',
    descriptionTr: 'Hatim sonrası okunacak dua',
    descriptionEn: 'Supplication upon completing Quran',
    icon: Icons.auto_stories_rounded,
    isGoldTinted: true,
  ),
  HomeQuickCardId.fiqh: HomeQuickCardMeta(
    id: HomeQuickCardId.fiqh,
    widgetKey: Key('home_quick_access_fiqh'),
    shortTitleTr: 'Fıkıh',
    shortTitleEn: 'Fiqh',
    fullTitleTr: 'Fıkıh & İlmihal',
    fullTitleEn: 'Fiqh & Ilmihal',
    descriptionTr: 'İbadet rehberi ve fıkıh kütüphanesi',
    descriptionEn: 'Worship guide & fiqh library',
    icon: Icons.menu_book_rounded,
  ),
};

/// Returns catalog metadata for [id].
HomeQuickCardMeta homeQuickCardMetaOf(HomeQuickCardId id) =>
    _quickCardCatalog[id]!;
