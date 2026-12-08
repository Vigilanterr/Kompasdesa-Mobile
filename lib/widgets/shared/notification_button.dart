import 'package:flutter/material.dart';

import '../../l10n/app_localizations.dart';
import '../../services/api.dart';
import '../../screens/shared/notifications_screen.dart';

class NotificationButton extends StatefulWidget {
  const NotificationButton({super.key});

  @override
  State<NotificationButton> createState() => _NotificationButtonState();
}

class _NotificationButtonState extends State<NotificationButton> {
  late Future<int> _future = Api.unreadCount();

  void refresh() {
    if (mounted) setState(() => _future = Api.unreadCount());
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return FutureBuilder<int>(
      future: _future,
      builder: (context, snapshot) {
        final count = snapshot.data ?? 0;
        return IconButton(
          tooltip: l10n.notif_title,
          onPressed: () async {
            await Navigator.push(
              context,
              MaterialPageRoute(builder: (_) => const NotificationsScreen()),
            );
            refresh();
          },
          icon: Badge(
            isLabelVisible: count > 0,
            label: Text(count > 99 ? '99+' : '$count'),
            child: const Icon(Icons.notifications_none_outlined),
          ),
        );
      },
    );
  }
}
