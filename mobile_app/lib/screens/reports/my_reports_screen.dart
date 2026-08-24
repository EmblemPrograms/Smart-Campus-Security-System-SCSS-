import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:provider/provider.dart';

import '../../providers/auth_provider.dart';
import '../../providers/report_provider.dart';
import '../../utils/app_icons.dart';
import '../../widgets/report_card.dart';
import 'report_detail_screen.dart';

class MyReportsScreen extends StatefulWidget {
  const MyReportsScreen({super.key});

  @override
  State<MyReportsScreen> createState() => _MyReportsScreenState();
}

class _MyReportsScreenState extends State<MyReportsScreen> {
  @override
  void initState() {
    super.initState();
    final String uid = context.read<AuthProvider>().user?.uid ?? 'demo';
    context.read<ReportProvider>().bind(uid);
  }

  @override
  Widget build(BuildContext context) {
    final ReportProvider provider = context.watch<ReportProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('My Reports')),
      body: provider.reports.isEmpty
          ? _EmptyReports()
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: provider.reports.length,
              itemBuilder: (BuildContext context, int index) {
                final report = provider.reports[index];
                return ReportCard(
                  report: report,
                  onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) => ReportDetailScreen(report: report),
                    ),
                  ),
                )
                    .animate()
                    .fadeIn(duration: 350.ms, delay: (index * 60).ms)
                    .slideY(begin: 0.15, curve: Curves.easeOutCubic);
              },
            ),
    );
  }
}

class _EmptyReports extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(AppIcons.inbox,
              size: 64, color: Theme.of(context).colorScheme.outline),
          const SizedBox(height: 12),
          const Text('You have not submitted any reports yet'),
        ],
      ),
    );
  }
}
