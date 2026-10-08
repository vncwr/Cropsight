import 'package:flutter/material.dart';

class SyncStatusBadge extends StatelessWidget {
  final String weatherStatus;
  final String summaryStatus;

  const SyncStatusBadge({
    Key? key,
    required this.weatherStatus,
    required this.summaryStatus,
  }) : super(key: key);

  @override
  Widget build(BuildContext context) {
    bool isSyncing = weatherStatus == 'pending' || summaryStatus == 'pending';
    bool isFailed = weatherStatus == 'failed' || summaryStatus == 'failed';

    IconData icon;
    Color color;

    if (isFailed) {
      icon = Icons.sync_problem;
      color = Colors.red;
    } else if (isSyncing) {
      icon = Icons.sync;
      color = Colors.blue;
    } else {
      icon = Icons.cloud_done;
      color = Colors.green;
    }

    return Icon(icon, size: 16, color: color);
  }
}
