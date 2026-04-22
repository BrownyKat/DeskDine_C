enum ShopSection { dailyMenu, makerspaceCafe }

extension ShopSectionPresentation on ShopSection {
  String get label {
    switch (this) {
      case ShopSection.dailyMenu:
        return 'Daily Menu';
      case ShopSection.makerspaceCafe:
        return 'Makerspace Cafe';
    }
  }

  String get subtitle {
    switch (this) {
      case ShopSection.dailyMenu:
        return 'Fresh daily kitchen specials';
      case ShopSection.makerspaceCafe:
        return 'Coffee, coolers, and cafe picks';
    }
  }

  String get emptyMessage {
    switch (this) {
      case ShopSection.dailyMenu:
        return 'No Daily Menu items are posted yet. Pull to refresh after the kitchen publishes today\'s lineup.';
      case ShopSection.makerspaceCafe:
        return 'No Makerspace Cafe items are available yet. Pull to refresh after the cafe catalog is updated.';
    }
  }
}
