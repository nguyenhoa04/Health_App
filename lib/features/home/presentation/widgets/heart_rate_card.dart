import 'package:flutter/material.dart';
import 'dart:async';

import '../../../../core/network/api_client.dart';
import '../../../health/data/health_api_client.dart';
import '../../../health/data/health_metric.dart';

class HeartRateCard extends StatefulWidget {
  const HeartRateCard({super.key, required this.userId});

  final int userId;

  @override
  State<HeartRateCard> createState() => _HeartRateCardState();
}

class _HeartRateCardState extends State<HeartRateCard> {
  final HealthApiClient _healthApiClient = HealthApiClient(apiClient: ApiClient());
  late Future<HealthMetric?> _latestHeartRateFuture;
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _fetchLatestHeartRate();
    // Refresh data every 30 seconds to simulate real-time updates
    _timer = Timer.periodic(const Duration(seconds: 30), (timer) {
      _fetchLatestHeartRate();
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  void _fetchLatestHeartRate() {
    setState(() {
      _latestHeartRateFuture = _healthApiClient.getLatestHeartRate(widget.userId);
    });
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: const EdgeInsets.all(16.0),
        child: FutureBuilder<HealthMetric?>(
          future: _latestHeartRateFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting && !snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            } else if (snapshot.hasError) {
              return Center(child: Text('Error: ${snapshot.error}'));
            } else if (!snapshot.hasData || snapshot.data?.heartRate == null) {
              return const Center(child: Text('No heart rate data available.'));
            }

            final heartRate = snapshot.data!.heartRate;

            return Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(Icons.favorite, color: Colors.red, size: 40),
                const SizedBox(width: 16),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      '$heartRate',
                      style: Theme.of(context).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.bold),
                    ),
                    Text(
                      'BPM',
                      style: Theme.of(context).textTheme.bodyLarge,
                    ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}
