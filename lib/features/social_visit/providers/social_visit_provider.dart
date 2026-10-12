import 'package:flutter_riverpod/flutter_riverpod.dart';

class FriendLibrary {
  final String id;
  final String ownerName;
  final String libraryTitle;
  final int level;
  final String decorStyle;
  final bool hasCoffeeGift;
  final bool hasBookGift;

  FriendLibrary({
    required this.id,
    required this.ownerName,
    required this.libraryTitle,
    required this.level,
    required this.decorStyle,
    this.hasCoffeeGift = false,
    this.hasBookGift = false,
  });

  FriendLibrary copyWith({
    bool? hasCoffeeGift,
    bool? hasBookGift,
  }) {
    return FriendLibrary(
      id: id,
      ownerName: ownerName,
      libraryTitle: libraryTitle,
      level: level,
      decorStyle: decorStyle,
      hasCoffeeGift: hasCoffeeGift ?? this.hasCoffeeGift,
      hasBookGift: hasBookGift ?? this.hasBookGift,
    );
  }
}

class SocialVisitState {
  final List<FriendLibrary> friends;
  final int friendshipPoints;
  final int activeVisitedIndex;

  SocialVisitState({
    required this.friends,
    this.friendshipPoints = 140,
    this.activeVisitedIndex = 0,
  });

  FriendLibrary get activeFriend => friends[activeVisitedIndex];

  SocialVisitState copyWith({
    List<FriendLibrary>? friends,
    int? friendshipPoints,
    int? activeVisitedIndex,
  }) {
    return SocialVisitState(
      friends: friends ?? this.friends,
      friendshipPoints: friendshipPoints ?? this.friendshipPoints,
      activeVisitedIndex: activeVisitedIndex ?? this.activeVisitedIndex,
    );
  }
}

class SocialVisitNotifier extends StateNotifier<SocialVisitState> {
  SocialVisitNotifier()
      : super(SocialVisitState(
          friends: [
            FriendLibrary(
              id: 'f1',
              ownerName: 'İbn-i Haldun',
              libraryTitle: 'Mukaddime Kütüphanesi',
              level: 12,
              decorStyle: 'Mermer İskenderiye',
            ),
            FriendLibrary(
              id: 'f2',
              ownerName: 'Farabi Alimi',
              libraryTitle: 'El-Medinetü\'l Fazıla',
              level: 7,
              decorStyle: 'Barok Oymalı',
            ),
          ],
        ));

  void selectFriend(int index) {
    state = state.copyWith(activeVisitedIndex: index);
  }

  void leaveCoffeeGift() {
    final active = state.activeFriend;
    if (!active.hasCoffeeGift) {
      final updatedList = List<FriendLibrary>.from(state.friends);
      updatedList[state.activeVisitedIndex] = active.copyWith(hasCoffeeGift: true);

      state = state.copyWith(
        friends: updatedList,
        friendshipPoints: state.friendshipPoints + 20,
      );
    }
  }

  void leaveBookGift() {
    final active = state.activeFriend;
    if (!active.hasBookGift) {
      final updatedList = List<FriendLibrary>.from(state.friends);
      updatedList[state.activeVisitedIndex] = active.copyWith(hasBookGift: true);

      state = state.copyWith(
        friends: updatedList,
        friendshipPoints: state.friendshipPoints + 35,
      );
    }
  }
}

final socialVisitProvider =
    StateNotifierProvider<SocialVisitNotifier, SocialVisitState>((ref) {
  return SocialVisitNotifier();
});
