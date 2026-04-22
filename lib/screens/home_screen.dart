import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../app/deskdine_theme.dart';
import '../core/config/app_config.dart';
import '../core/utils/formatters.dart';
import '../models/app_notification.dart';
import '../models/cart_item.dart';
import '../models/meal.dart';
import '../models/shop_section.dart';
import '../models/submitted_order.dart';
import '../state/deskdine_controller.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= 1080;
        final controller = context.watch<DeskDineController>();

        return Scaffold(
          backgroundColor: const Color(0xFFFFF7ED),
          appBar: AppBar(
            title: const Text('DeskDine'),
            actions: <Widget>[
              if (!isWide && controller.tabIndex == 0)
                IconButton(
                  onPressed: () => _openCartSheet(context),
                  icon: Badge(
                    isLabelVisible: controller.hasCart,
                    label: Text('${controller.cartItemCount}'),
                    child: const Icon(Icons.shopping_bag_outlined),
                  ),
                ),
              IconButton(
                onPressed: controller.isRefreshing
                    ? null
                    : controller.refreshData,
                icon: controller.isRefreshing
                    ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(strokeWidth: 2),
                      )
                    : const Icon(Icons.refresh_rounded),
              ),
            ],
          ),
          body: SafeArea(
            child: IndexedStack(
              index: controller.tabIndex,
              children: <Widget>[
                _MenuTab(isWide: isWide),
                const _FavoritesTab(),
                const _HistoryTab(),
              ],
            ),
          ),
          floatingActionButton:
              !isWide && controller.tabIndex == 0 && controller.hasCart
              ? FloatingActionButton.extended(
                  onPressed: () => _openCartSheet(context),
                  backgroundColor: DeskDineTheme.orange,
                  foregroundColor: Colors.white,
                  icon: const Icon(Icons.shopping_bag_rounded),
                  label: Text('Cart | ${formatPeso(controller.cartTotal)}'),
                )
              : null,
          bottomNavigationBar: NavigationBar(
            selectedIndex: controller.tabIndex,
            onDestinationSelected: controller.setTabIndex,
            destinations: const <NavigationDestination>[
              NavigationDestination(
                icon: Icon(Icons.storefront_rounded),
                label: 'Shops',
              ),
              NavigationDestination(
                icon: Icon(Icons.favorite_border_rounded),
                label: 'Favorites',
              ),
              NavigationDestination(
                icon: Icon(Icons.receipt_long_rounded),
                label: 'Receipts',
              ),
            ],
          ),
        );
      },
    );
  }
}

class _MenuTab extends StatelessWidget {
  const _MenuTab({required this.isWide});

  final bool isWide;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();

    return LayoutBuilder(
      builder: (context, constraints) {
        final content = RefreshIndicator(
          onRefresh: controller.refreshData,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
            children: <Widget>[
              const _HeroCard(),
              const SizedBox(height: 18),
              const _PromoShowcase(),
              const SizedBox(height: 18),
              ...controller.notifications.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: _NotificationCard(notification: item),
                ),
              ),
              const SizedBox(height: 6),
              const _ShopStrip(),
              const SizedBox(height: 18),
              const _ShopInfoCard(),
              const SizedBox(height: 18),
              if (!controller.hasMenu)
                const _NoMenuCard()
              else
                _MealSection(meals: controller.visibleMeals),
              if (!isWide) ...<Widget>[
                const SizedBox(height: 20),
                const _CartSummaryInline(),
              ],
            ],
          ),
        );

        if (!isWide) {
          return content;
        }

        return Row(
          children: <Widget>[
            Expanded(child: content),
            const SizedBox(width: 18),
            SizedBox(
              width: 360,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(0, 20, 20, 20),
                child: _CartPanel(
                  height: constraints.maxHeight - 40,
                  onSubmit: () => _submitOrder(context),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

class _FavoritesTab extends StatelessWidget {
  const _FavoritesTab();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();

    return RefreshIndicator(
      onRefresh: controller.refreshData,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
        children: <Widget>[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    'Favorites',
                    style: Theme.of(context).textTheme.displaySmall,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    'Pinned Daily Menu dishes and Makerspace Cafe catalog items from the shared DeskDine database.',
                    style: Theme.of(context).textTheme.bodyLarge,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 18),
          if (controller.favoriteMeals.isEmpty)
            const _EmptyStateCard(
              icon: Icons.favorite_outline_rounded,
              title: 'No favorites yet',
              message:
                  'Tap the heart on any Daily Menu or Makerspace Cafe item to keep it here.',
            )
          else
            _MealSection(meals: controller.favoriteMeals),
        ],
      ),
    );
  }
}

class _HistoryTab extends StatelessWidget {
  const _HistoryTab();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final theme = Theme.of(context);

    if (controller.orderHistory.isEmpty) {
      return ListView(
        padding: const EdgeInsets.all(20),
        children: const <Widget>[
          _EmptyStateCard(
            icon: Icons.receipt_long_rounded,
            title: 'No receipts yet',
            message:
                'Submitted customer orders will appear here once they sync to the DeskDine database.',
          ),
        ],
      );
    }

    return ListView.separated(
      padding: const EdgeInsets.all(20),
      itemCount: controller.orderHistory.length,
      separatorBuilder: (_, _) => const SizedBox(height: 14),
      itemBuilder: (context, index) {
        final order = controller.orderHistory[index];
        return Card(
          child: Padding(
            padding: const EdgeInsets.all(22),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    Container(
                      width: 54,
                      height: 54,
                      decoration: BoxDecoration(
                        color: DeskDineTheme.amberTint,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: const Color(0xFFFCD38D)),
                      ),
                      child: const Icon(
                        Icons.receipt_rounded,
                        color: DeskDineTheme.orange,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            'Receipt ${index + 1}',
                            style: theme.textTheme.titleLarge,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            '${formatShortDate(order.submittedAt)} | ${formatTime(order.submittedAt)}',
                            style: theme.textTheme.bodyMedium,
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'Paid via ${order.paymentMethod}',
                            style: theme.textTheme.bodySmall?.copyWith(
                              color: DeskDineTheme.orange,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      formatPeso(order.total),
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: DeskDineTheme.orange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 18),
                ...order.items.map(
                  (item) => Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: _HistoryLineItem(item: item),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final theme = Theme.of(context);

    return Container(
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: <Color>[
            Color(0xFFFFE3BD),
            Color(0xFFFFF5E5),
            Color(0xFFFFD8A8),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(color: DeskDineTheme.stone, width: 2),
        boxShadow: const <BoxShadow>[
          BoxShadow(color: DeskDineTheme.stone, offset: Offset(8, 8)),
        ],
      ),
      padding: const EdgeInsets.all(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.88),
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: const Color(0xFFFCD38D)),
            ),
            child: Text(
              'DAILY MENU + MAKERSPACE CAFE',
              style: theme.textTheme.bodySmall?.copyWith(
                color: DeskDineTheme.orange,
                letterSpacing: 1.8,
              ),
            ),
          ),
          const SizedBox(height: 18),
          Text(
            'Browse promos first, order when you are ready.',
            style: theme.textTheme.displaySmall,
          ),
          const SizedBox(height: 10),
          Text(
            'See today\'s Daily Menu, check Makerspace Cafe picks, and place your order without stopping at a login screen.',
            style: theme.textTheme.bodyLarge,
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              _HeroPill(
                label: 'Daily Menu',
                value:
                    '${controller.dailyMeals.length} item${controller.dailyMeals.length == 1 ? '' : 's'}',
              ),
              _HeroPill(
                label: 'Makerspace Cafe',
                value:
                    '${controller.cafeMeals.length} item${controller.cafeMeals.length == 1 ? '' : 's'}',
              ),
              _HeroPill(
                label: 'Queue',
                value: '${controller.kitchenOrderCount} today',
              ),
              _HeroPill(label: 'Promos', value: 'Fresh picks'),
            ],
          ),
        ],
      ),
    );
  }
}

class _PromoShowcase extends StatelessWidget {
  const _PromoShowcase();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final featuredDaily = controller.dailyMeals.isNotEmpty
        ? controller.dailyMeals.first
        : null;
    final featuredCafe = controller.cafeMeals.isNotEmpty
        ? controller.cafeMeals.first
        : null;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Today\'s Promos', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final isWide = constraints.maxWidth >= 760;
            final dailyCard = _PromoCard(
              accent: const Color(0xFFF97316),
              background: const Color(0xFFFFEDD5),
              eyebrow: 'Daily Menu Feature',
              title: featuredDaily?.name ?? 'Fresh kitchen lineup',
              description: featuredDaily?.description.isNotEmpty == true
                  ? featuredDaily!.description
                  : 'Check the kitchen specials posted for today before the lunch cutoff.',
              footer:
                  '${controller.dailyMeals.length} Daily Menu item${controller.dailyMeals.length == 1 ? '' : 's'} live',
            );
            final cafeCard = _PromoCard(
              accent: const Color(0xFF0369A1),
              background: const Color(0xFFE0F2FE),
              eyebrow: 'Makerspace Cafe Highlight',
              title: featuredCafe?.name ?? 'Cafe drinks and snacks',
              description: featuredCafe?.description.isNotEmpty == true
                  ? featuredCafe!.description
                  : 'Coffee, coolers, and cafe picks are ready whenever you want a quick add-on.',
              footer:
                  '${controller.cafeMeals.length} cafe item${controller.cafeMeals.length == 1 ? '' : 's'} available',
            );

            if (isWide) {
              return Row(
                children: <Widget>[
                  Expanded(child: dailyCard),
                  const SizedBox(width: 12),
                  Expanded(child: cafeCard),
                ],
              );
            }

            return Column(
              children: <Widget>[
                dailyCard,
                const SizedBox(height: 12),
                cafeCard,
              ],
            );
          },
        ),
      ],
    );
  }
}

class _PromoCard extends StatelessWidget {
  const _PromoCard({
    required this.accent,
    required this.background,
    required this.eyebrow,
    required this.title,
    required this.description,
    required this.footer,
  });

  final Color accent;
  final Color background;
  final String eyebrow;
  final String title;
  final String description;
  final String footer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: accent.withValues(alpha: 0.35), width: 1.5),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            eyebrow.toUpperCase(),
            style: theme.textTheme.bodySmall?.copyWith(
              color: accent,
              letterSpacing: 1.4,
            ),
          ),
          const SizedBox(height: 10),
          Text(title, style: theme.textTheme.titleLarge),
          const SizedBox(height: 8),
          Text(description, style: theme.textTheme.bodyMedium),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.75),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              footer,
              style: theme.textTheme.bodySmall?.copyWith(color: accent),
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroPill extends StatelessWidget {
  const _HeroPill({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7E5E4)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(label.toUpperCase(), style: theme.textTheme.bodySmall),
          const SizedBox(height: 4),
          Text(value, style: theme.textTheme.titleMedium),
        ],
      ),
    );
  }
}

class _NotificationCard extends StatelessWidget {
  const _NotificationCard({required this.notification});

  final AppNotification notification;

  @override
  Widget build(BuildContext context) {
    late final Color background;
    late final Color border;
    late final IconData icon;

    switch (notification.type) {
      case AppNotificationType.menu:
        background = const Color(0xFFFFFBEB);
        border = const Color(0xFFFCD34D);
        icon = Icons.store_mall_directory_rounded;
      case AppNotificationType.deadline:
        background = const Color(0xFFFEF2F2);
        border = const Color(0xFFFCA5A5);
        icon = Icons.timer_rounded;
      case AppNotificationType.order:
        background = const Color(0xFFECFDF5);
        border = const Color(0xFF86EFAC);
        icon = Icons.local_shipping_rounded;
    }

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: background,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: DeskDineTheme.stone),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  notification.title,
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  notification.message,
                  style: Theme.of(context).textTheme.bodyMedium,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ShopStrip extends StatelessWidget {
  const _ShopStrip();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Choose a shop', style: Theme.of(context).textTheme.titleLarge),
        const SizedBox(height: 12),
        Wrap(
          spacing: 10,
          runSpacing: 10,
          children: ShopSection.values
              .map(
                (shop) => ChoiceChip(
                  label: Text(
                    '${shop.label} (${controller.mealsFor(shop).length})',
                  ),
                  selected: controller.selectedShop == shop,
                  onSelected: (_) => controller.setSelectedShop(shop),
                ),
              )
              .toList(),
        ),
      ],
    );
  }
}

class _ShopInfoCard extends StatelessWidget {
  const _ShopInfoCard();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final selectedShop = controller.selectedShop;
    final isDailyMenu = selectedShop == ShopSection.dailyMenu;

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Row(
          children: <Widget>[
            Container(
              width: 54,
              height: 54,
              decoration: BoxDecoration(
                color: isDailyMenu
                    ? (controller.isDailyDeadlinePassed
                          ? const Color(0xFFFEE2E2)
                          : DeskDineTheme.amberTint)
                    : const Color(0xFFE0F2FE),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: isDailyMenu
                      ? (controller.isDailyDeadlinePassed
                            ? const Color(0xFFFCA5A5)
                            : const Color(0xFFFCD38D))
                      : const Color(0xFF7DD3FC),
                ),
              ),
              child: Icon(
                isDailyMenu
                    ? (controller.isDailyDeadlinePassed
                          ? Icons.lock_clock_rounded
                          : Icons.lunch_dining_rounded)
                    : Icons.local_cafe_rounded,
                color: isDailyMenu
                    ? (controller.isDailyDeadlinePassed
                          ? const Color(0xFFB91C1C)
                          : DeskDineTheme.orange)
                    : const Color(0xFF0369A1),
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    selectedShop.label,
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    isDailyMenu
                        ? controller.dailyDeadlineAt == null
                              ? 'Daily Menu is connected, but no deadline is posted yet.'
                              : controller.isDailyDeadlinePassed
                              ? 'Daily Menu orders closed at ${formatTime(controller.dailyDeadlineAt!)}.'
                              : 'Daily Menu closes in ${formatCountdown(controller.dailyTimeRemaining)}.'
                        : 'Makerspace Cafe items are synced live from the same database and can be added to your customer cart.',
                    style: Theme.of(context).textTheme.bodyMedium,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealSection extends StatelessWidget {
  const _MealSection({required this.meals});

  final List<Meal> meals;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();

    if (meals.isEmpty) {
      return _EmptyStateCard(
        icon: Icons.ramen_dining_rounded,
        title: 'No ${controller.selectedShop.label.toLowerCase()} items yet',
        message: controller.selectedShop.emptyMessage,
      );
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final columns = constraints.maxWidth > 1180
            ? 3
            : constraints.maxWidth > 760
            ? 2
            : 1;
        final spacing = 16.0;
        final itemWidth =
            (constraints.maxWidth - spacing * (columns - 1)) / columns;

        return Wrap(
          spacing: spacing,
          runSpacing: spacing,
          children: meals
              .map(
                (meal) => SizedBox(
                  width: itemWidth,
                  child: _MealCard(meal: meal),
                ),
              )
              .toList(),
        );
      },
    );
  }
}

class _MealCard extends StatelessWidget {
  const _MealCard({required this.meal});

  final Meal meal;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final theme = Theme.of(context);
    final resolvedImage = AppConfig.instance.resolveLocalUploadUrl(
      meal.imageUrl,
    );

    return InkWell(
      onTap: controller.canCustomizeMeal(meal)
          ? () => _openCustomizer(context, meal: meal)
          : null,
      borderRadius: BorderRadius.circular(28),
      child: Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(28),
          border: Border.all(color: DeskDineTheme.stone, width: 2),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: DeskDineTheme.stone.withValues(alpha: 0.1),
              blurRadius: 18,
              offset: const Offset(0, 10),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Stack(
              children: <Widget>[
                ClipRRect(
                  borderRadius: const BorderRadius.vertical(
                    top: Radius.circular(26),
                  ),
                  child: SizedBox(
                    height: 190,
                    width: double.infinity,
                    child: resolvedImage != null && resolvedImage.isNotEmpty
                        ? Image.network(
                            resolvedImage,
                            fit: BoxFit.cover,
                            errorBuilder: (_, _, _) => const _MealPlaceholder(),
                          )
                        : const _MealPlaceholder(),
                  ),
                ),
                Positioned(
                  top: 14,
                  left: 14,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.92),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(color: const Color(0xFFE7E5E4)),
                    ),
                    child: Text(
                      meal.shop.label,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: DeskDineTheme.stone,
                      ),
                    ),
                  ),
                ),
                Positioned(
                  top: 14,
                  right: 14,
                  child: IconButton.filledTonal(
                    onPressed: () => controller.toggleFavorite(meal.id),
                    icon: Icon(
                      controller.isFavorite(meal.id)
                          ? Icons.favorite_rounded
                          : Icons.favorite_border_rounded,
                      color: controller.isFavorite(meal.id)
                          ? const Color(0xFFDC2626)
                          : DeskDineTheme.stone,
                    ),
                  ),
                ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(18),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(meal.name, style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    meal.description.isEmpty
                        ? 'Freshly posted from the connected DeskDine database.'
                        : meal.description,
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 14),
                  Row(
                    children: <Widget>[
                      Expanded(
                        child: Text(
                          formatPeso(meal.price),
                          style: theme.textTheme.titleLarge?.copyWith(
                            color: DeskDineTheme.orange,
                          ),
                        ),
                      ),
                      ElevatedButton.icon(
                        onPressed: controller.canCustomizeMeal(meal)
                            ? () => _openCustomizer(context, meal: meal)
                            : null,
                        icon: const Icon(Icons.add_shopping_cart_rounded),
                        label: Text(
                          meal.shop == ShopSection.dailyMenu
                              ? 'Customize'
                              : 'Add to Cart',
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MealPlaceholder extends StatelessWidget {
  const _MealPlaceholder();

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: <Color>[Color(0xFFFFE7C7), Color(0xFFFFCFA0)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Text(
            'MIH imagine a picture',
            textAlign: TextAlign.center,
            style: Theme.of(
              context,
            ).textTheme.titleMedium?.copyWith(color: DeskDineTheme.stone),
          ),
        ),
      ),
    );
  }
}

class _CartSummaryInline extends StatelessWidget {
  const _CartSummaryInline();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              'Quick cart preview',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 8),
            Text(
              controller.hasCart
                  ? '${controller.cartItemCount} item${controller.cartItemCount == 1 ? '' : 's'} | ${formatPeso(controller.cartTotal)}'
                  : 'Your Daily Menu and Makerspace Cafe picks will appear here once you add them to the cart.',
              style: Theme.of(context).textTheme.bodyMedium,
            ),
            if (controller.hasCart &&
                controller.cartValidationMessage != null) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                controller.cartValidationMessage!,
                style: Theme.of(
                  context,
                ).textTheme.bodySmall?.copyWith(color: const Color(0xFFB91C1C)),
              ),
            ],
            const SizedBox(height: 14),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: controller.hasCart
                    ? () => _openCartSheet(context)
                    : null,
                child: const Text('Open Cart'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _CartPanel extends StatelessWidget {
  const _CartPanel({this.height, required this.onSubmit});

  final double? height;
  final VoidCallback onSubmit;

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DeskDineController>();
    final theme = Theme.of(context);
    final content = Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Your Cart', style: theme.textTheme.headlineSmall),
                      const SizedBox(height: 4),
                      Text(
                        '${controller.cartItemCount} item${controller.cartItemCount == 1 ? '' : 's'} ready for checkout',
                        style: theme.textTheme.bodyMedium,
                      ),
                    ],
                  ),
                ),
                if (controller.hasCart)
                  TextButton(
                    onPressed: controller.clearCart,
                    child: const Text('Clear'),
                  ),
              ],
            ),
            const SizedBox(height: 16),
            Expanded(
              child: controller.cartItems.isEmpty
                  ? Center(
                      child: Text(
                        'Add a Daily Menu or Makerspace Cafe item to start building your order.',
                        style: theme.textTheme.bodyLarge,
                        textAlign: TextAlign.center,
                      ),
                    )
                  : ListView.separated(
                      itemCount: controller.cartItems.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 12),
                      itemBuilder: (context, index) {
                        final item = controller.cartItems[index];
                        return _CartItemCard(item: item);
                      },
                    ),
            ),
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: DeskDineTheme.paperWarm,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: const Color(0xFFFCD38D)),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text('Order total', style: theme.textTheme.bodyMedium),
                  const SizedBox(height: 4),
                  Text(
                    formatPeso(controller.cartTotal),
                    style: theme.textTheme.headlineSmall?.copyWith(
                      color: DeskDineTheme.orange,
                    ),
                  ),
                  if (controller.hasCart &&
                      controller.cartValidationMessage != null) ...<Widget>[
                    const SizedBox(height: 10),
                    Text(
                      controller.cartValidationMessage!,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: const Color(0xFFB91C1C),
                      ),
                    ),
                  ],
                  const SizedBox(height: 14),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed:
                          controller.hasCart &&
                              controller.cartValidationMessage == null &&
                              !controller.isSubmitting
                          ? onSubmit
                          : null,
                      child: Text(
                        controller.isSubmitting
                            ? 'Submitting...'
                            : 'Continue to Checkout',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );

    if (height == null) {
      return content;
    }

    return SizedBox(height: height, child: content);
  }
}

class _CartItemCard extends StatelessWidget {
  const _CartItemCard({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final controller = context.read<DeskDineController>();

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFFCD38D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(item.meal.name, style: theme.textTheme.titleMedium),
              ),
              Text(
                formatPeso(item.total),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: DeskDineTheme.orange,
                ),
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            item.meal.shop.label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: DeskDineTheme.orange,
            ),
          ),
          const SizedBox(height: 4),
          Text(item.summary, style: theme.textTheme.bodySmall),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Text('Qty ${item.quantity}', style: theme.textTheme.bodyMedium),
              const Spacer(),
              TextButton.icon(
                onPressed: () =>
                    _openCustomizer(context, meal: item.meal, item: item),
                icon: const Icon(Icons.edit_rounded),
                label: const Text('Edit'),
              ),
              TextButton.icon(
                onPressed: () => controller.removeCartItem(item.id),
                icon: const Icon(Icons.delete_outline_rounded),
                label: const Text('Remove'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _HistoryLineItem extends StatelessWidget {
  const _HistoryLineItem({required this.item});

  final CartItem item;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: const Color(0xFFFFFBF5),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: const Color(0xFFFCD38D)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  '${item.quantity}x ${item.meal.name}',
                  style: theme.textTheme.titleMedium,
                ),
                const SizedBox(height: 4),
                Text(
                  item.meal.shop.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: DeskDineTheme.orange,
                  ),
                ),
                const SizedBox(height: 4),
                Text(item.summary, style: theme.textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Text(
            formatPeso(item.total),
            style: theme.textTheme.titleMedium?.copyWith(
              color: DeskDineTheme.orange,
            ),
          ),
        ],
      ),
    );
  }
}

class _EmptyStateCard extends StatelessWidget {
  const _EmptyStateCard({
    required this.icon,
    required this.title,
    required this.message,
  });

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(28),
        child: Column(
          children: <Widget>[
            Icon(icon, size: 42, color: DeskDineTheme.orange),
            const SizedBox(height: 12),
            Text(
              title,
              style: Theme.of(context).textTheme.titleLarge,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              message,
              style: Theme.of(context).textTheme.bodyMedium,
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}

class _NoMenuCard extends StatelessWidget {
  const _NoMenuCard();

  @override
  Widget build(BuildContext context) {
    return const _EmptyStateCard(
      icon: Icons.no_meals_rounded,
      title: 'No storefront items yet',
      message:
          'The app is connected, but neither Daily Menu nor Makerspace Cafe has active items to show right now.',
    );
  }
}

Future<void> _openCustomizer(
  BuildContext context, {
  required Meal meal,
  CartItem? item,
}) async {
  await showDialog<void>(
    context: context,
    builder: (_) => _MealCustomizerDialog(meal: meal, item: item),
  );
}

Future<void> _openCartSheet(BuildContext context) async {
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      return SafeArea(
        child: SizedBox(
          height: MediaQuery.of(sheetContext).size.height * 0.82,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: _CartPanel(
              onSubmit: () =>
                  _submitOrder(context, overlayContext: sheetContext),
            ),
          ),
        ),
      );
    },
  );
}

Future<void> _submitOrder(
  BuildContext context, {
  BuildContext? overlayContext,
}) async {
  final checkoutDetails = await showDialog<_CheckoutDetails>(
    context: context,
    builder: (_) => const _CheckoutDialog(),
  );
  if (checkoutDetails == null || !context.mounted) {
    return;
  }

  final messenger = ScaffoldMessenger.maybeOf(context);
  final controller = context.read<DeskDineController>();
  SubmittedOrder? order;
  try {
    order = await controller.submitCart(
      paymentMethod: checkoutDetails.paymentMethod,
      customerName: checkoutDetails.customerName,
      customerEmail: checkoutDetails.customerEmail,
      customerPhone: checkoutDetails.customerPhone,
    );
  } on ArgumentError catch (error) {
    messenger?.showSnackBar(
      SnackBar(
        content: Text(error.message.toString()),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  } catch (_) {
    messenger?.showSnackBar(
      const SnackBar(
        content: Text(
          'We could not save this cart to the current database schema. Check the users and orders table fields, then try again.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }
  if (!context.mounted) {
    return;
  }

  if (order == null) {
    messenger?.showSnackBar(
      const SnackBar(
        content: Text(
          'Add items to your cart first, and make sure any Daily Menu picks are still before the kitchen cutoff.',
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
    return;
  }

  final submittedOrder = order;

  if (overlayContext != null &&
      overlayContext.mounted &&
      Navigator.of(overlayContext).canPop()) {
    Navigator.of(overlayContext).pop();
  }

  await showDialog<void>(
    context: context,
    builder: (_) => _OrderReceiptDialog(order: submittedOrder),
  );
}

class _MealCustomizerDialog extends StatefulWidget {
  const _MealCustomizerDialog({required this.meal, this.item});

  final Meal meal;
  final CartItem? item;

  @override
  State<_MealCustomizerDialog> createState() => _MealCustomizerDialogState();
}

class _MealCustomizerDialogState extends State<_MealCustomizerDialog> {
  late int _quantity;
  late RiceOption _riceOption;
  late DrinkOption _drinkOption;
  late Set<ExtraOption> _extras;
  late final TextEditingController _notesController;

  bool get _isDailyMenuItem => widget.meal.shop == ShopSection.dailyMenu;

  @override
  void initState() {
    super.initState();
    _quantity = widget.item?.quantity ?? 1;
    _riceOption = widget.item?.riceOption ?? RiceOption.single;
    _drinkOption = widget.item?.drinkOption ?? DrinkOption.none;
    _extras = widget.item?.extras.toSet() ?? <ExtraOption>{};
    _notesController = TextEditingController(text: widget.item?.notes ?? '');
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final liveTotal = _buildLiveTotal();

    return Dialog(
      insetPadding: const EdgeInsets.all(20),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 560),
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(widget.meal.name, style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                Text(
                  widget.meal.shop.label,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: DeskDineTheme.orange,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  widget.meal.description.isEmpty
                      ? 'Customize your order before sending it through the customer checkout flow.'
                      : widget.meal.description,
                  style: theme.textTheme.bodyMedium,
                ),
                const SizedBox(height: 18),
                _SectionLabel(title: 'Quantity'),
                const SizedBox(height: 10),
                _StepperRow(
                  value: _quantity,
                  onChanged: (value) => setState(() => _quantity = value),
                ),
                if (_isDailyMenuItem) ...<Widget>[
                  const SizedBox(height: 18),
                  _SectionLabel(title: 'Rice'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: RiceOption.values
                        .map(
                          (option) => ChoiceChip(
                            label: Text(
                              '${option.label}${option.price > 0 ? ' + ${formatPeso(option.price)}' : ''}',
                            ),
                            selected: _riceOption == option,
                            onSelected: (_) =>
                                setState(() => _riceOption = option),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                  _SectionLabel(title: 'Drink'),
                  const SizedBox(height: 10),
                  Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: DrinkOption.values
                        .map(
                          (option) => ChoiceChip(
                            label: Text(
                              '${option.label}${option.price > 0 ? ' + ${formatPeso(option.price)}' : ''}',
                            ),
                            selected: _drinkOption == option,
                            onSelected: (_) =>
                                setState(() => _drinkOption = option),
                          ),
                        )
                        .toList(),
                  ),
                  const SizedBox(height: 18),
                  _SectionLabel(title: 'Extras'),
                  const SizedBox(height: 10),
                  ...ExtraOption.values.map(
                    (extra) => CheckboxListTile(
                      contentPadding: EdgeInsets.zero,
                      value: _extras.contains(extra),
                      controlAffinity: ListTileControlAffinity.leading,
                      title: Text(extra.label),
                      subtitle: Text('+ ${formatPeso(extra.price)}'),
                      onChanged: (selected) {
                        setState(() {
                          if (selected == true) {
                            _extras.add(extra);
                          } else {
                            _extras.remove(extra);
                          }
                        });
                      },
                    ),
                  ),
                ] else ...<Widget>[
                  const SizedBox(height: 18),
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: const Color(0xFFFFFBF5),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFFFCD38D)),
                    ),
                    child: Text(
                      'Makerspace Cafe items are added with quantity and notes only.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
                const SizedBox(height: 18),
                TextField(
                  controller: _notesController,
                  maxLines: 3,
                  decoration: const InputDecoration(
                    labelText: 'Notes',
                    hintText: 'Less sugar, no onions, extra utensils...',
                  ),
                ),
                const SizedBox(height: 18),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: DeskDineTheme.paperWarm,
                    borderRadius: BorderRadius.circular(22),
                    border: Border.all(color: const Color(0xFFFCD38D)),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text('Live total', style: theme.textTheme.bodyMedium),
                      const SizedBox(height: 4),
                      Text(
                        formatPeso(liveTotal),
                        style: theme.textTheme.headlineSmall?.copyWith(
                          color: DeskDineTheme.orange,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Cancel'),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: _save,
                        child: Text(
                          widget.item == null ? 'Add to Cart' : 'Update Cart',
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  double _buildLiveTotal() {
    final unitTotal =
        widget.meal.price +
        (_isDailyMenuItem ? _riceOption.price : 0) +
        (_isDailyMenuItem ? _drinkOption.price : 0) +
        (_isDailyMenuItem
            ? _extras.fold<double>(0, (sum, extra) => sum + extra.price)
            : 0);
    return unitTotal * _quantity;
  }

  void _save() {
    final controller = context.read<DeskDineController>();
    if (widget.item == null) {
      controller.addToCart(
        meal: widget.meal,
        quantity: _quantity,
        riceOption: _riceOption,
        drinkOption: _drinkOption,
        extras: _extras,
        notes: _notesController.text,
      );
    } else {
      controller.updateCartItem(
        itemId: widget.item!.id,
        meal: widget.meal,
        quantity: _quantity,
        riceOption: _riceOption,
        drinkOption: _drinkOption,
        extras: _extras,
        notes: _notesController.text,
      );
    }
    Navigator.of(context).pop();
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel({required this.title});

  final String title;

  @override
  Widget build(BuildContext context) {
    return Text(title, style: Theme.of(context).textTheme.titleMedium);
  }
}

class _StepperRow extends StatelessWidget {
  const _StepperRow({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        IconButton.filledTonal(
          onPressed: value > 1 ? () => onChanged(value - 1) : null,
          icon: const Icon(Icons.remove_rounded),
        ),
        Expanded(
          child: Text(
            '$value',
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.headlineSmall,
          ),
        ),
        IconButton.filledTonal(
          onPressed: value < 20 ? () => onChanged(value + 1) : null,
          icon: const Icon(Icons.add_rounded),
        ),
      ],
    );
  }
}

class _CheckoutDialog extends StatefulWidget {
  const _CheckoutDialog();

  @override
  State<_CheckoutDialog> createState() => _CheckoutDialogState();
}

class _CheckoutDialogState extends State<_CheckoutDialog> {
  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _phoneController;
  String _paymentMethod = 'Cash';

  @override
  void initState() {
    super.initState();
    final profile = context.read<DeskDineController>().profile;
    _nameController = TextEditingController(text: profile?.name ?? '');
    _emailController = TextEditingController(text: profile?.email ?? '');
    _phoneController = TextEditingController(text: profile?.phone ?? '');
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                'Guest checkout',
                style: Theme.of(context).textTheme.headlineSmall,
              ),
              const SizedBox(height: 10),
              Text(
                'No login needed. Add your details here so we can attach the order to the shared DeskDine database.',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              TextField(
                controller: _nameController,
                keyboardType: TextInputType.name,
                decoration: const InputDecoration(
                  labelText: 'Your name',
                  hintText: 'Juan Dela Cruz',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _emailController,
                keyboardType: TextInputType.emailAddress,
                decoration: const InputDecoration(
                  labelText: 'Email',
                  hintText: 'juan@example.com',
                ),
              ),
              const SizedBox(height: 14),
              TextField(
                controller: _phoneController,
                keyboardType: TextInputType.phone,
                decoration: const InputDecoration(
                  labelText: 'Phone (optional)',
                  hintText: '0917 123 4567',
                ),
              ),
              const SizedBox(height: 18),
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: <String>['Cash', 'GCash', 'Maya']
                    .map(
                      (value) => ChoiceChip(
                        label: Text(value),
                        selected: _paymentMethod == value,
                        onSelected: (_) =>
                            setState(() => _paymentMethod = value),
                      ),
                    )
                    .toList(),
              ),
              const SizedBox(height: 10),
              Text(
                'Cash, GCash, and Maya are supported for customer orders.',
                style: Theme.of(context).textTheme.bodySmall,
              ),
              const SizedBox(height: 20),
              Row(
                children: <Widget>[
                  Expanded(
                    child: OutlinedButton(
                      onPressed: () => Navigator.of(context).pop(),
                      child: const Text('Cancel'),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: ElevatedButton(
                      onPressed: _submit,
                      child: const Text('Place Order'),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _submit() {
    Navigator.of(context).pop(
      _CheckoutDetails(
        customerName: _nameController.text,
        customerEmail: _emailController.text,
        customerPhone: _phoneController.text,
        paymentMethod: _paymentMethod,
      ),
    );
  }
}

class _CheckoutDetails {
  const _CheckoutDetails({
    required this.customerName,
    required this.customerEmail,
    required this.customerPhone,
    required this.paymentMethod,
  });

  final String customerName;
  final String customerEmail;
  final String customerPhone;
  final String paymentMethod;
}

class _OrderReceiptDialog extends StatelessWidget {
  const _OrderReceiptDialog({required this.order});

  final SubmittedOrder order;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Dialog(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Container(
                    width: 54,
                    height: 54,
                    decoration: BoxDecoration(
                      color: const Color(0xFFDCFCE7),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: const Color(0xFF86EFAC)),
                    ),
                    child: const Icon(
                      Icons.receipt_long_rounded,
                      color: Color(0xFF166534),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Receipt',
                      style: theme.textTheme.headlineSmall,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                'Your customer order has been synced to the DeskDine database with the selected payment method.',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              Text(
                'Payment: ${order.paymentMethod}',
                style: theme.textTheme.titleMedium,
              ),
              const SizedBox(height: 4),
              Text(
                '${formatShortDate(order.submittedAt)} | ${formatTime(order.submittedAt)}',
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 18),
              ...order.items.map(
                (item) => Padding(
                  padding: const EdgeInsets.only(bottom: 10),
                  child: _HistoryLineItem(item: item),
                ),
              ),
              const SizedBox(height: 10),
              Text(
                'Total: ${formatPeso(order.total)}',
                style: theme.textTheme.titleLarge?.copyWith(
                  color: DeskDineTheme.orange,
                ),
              ),
              const SizedBox(height: 20),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  onPressed: () => Navigator.of(context).pop(),
                  child: const Text('Back to Shops'),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
