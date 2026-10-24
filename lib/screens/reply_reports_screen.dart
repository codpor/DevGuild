import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../models/models.dart';
import '../providers/auth_provider.dart';
import '../providers/ticket_provider.dart';
import '../utils/result.dart';
import '../widgets/reason_dialog.dart';
import 'siswa/clinic_tab.dart';

String replyReportStatusLabel(ReplyReportStatus status) => switch (status) {
  ReplyReportStatus.pending => 'Menunggu Review',
  ReplyReportStatus.dismissed => 'Laporan Ditolak',
  ReplyReportStatus.removed => 'Balasan Dihapus',
};

class ReplyReportsScreen extends StatefulWidget {
  const ReplyReportsScreen({super.key});
  @override
  State<ReplyReportsScreen> createState() => _ReplyReportsScreenState();
}

class _ReplyReportsScreenState extends State<ReplyReportsScreen> {
  bool _pendingOnly = true;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthProvider>();
    final provider = context.watch<TicketProvider>();
    final teacher = auth.canManageStudents;
    final reports = provider.visibleReports
        .where(
          (r) =>
              !teacher ||
              !_pendingOnly ||
              r.status == ReplyReportStatus.pending,
        )
        .toList();
    return Scaffold(
      appBar: AppBar(
        title: Text(teacher ? 'Review Laporan Balasan' : 'Laporan Saya'),
      ),
      body: auth.currentUser == null
          ? const Center(child: Text('Silakan masuk terlebih dahulu.'))
          : CustomScrollView(
              slivers: [
                if (teacher)
                  SliverToBoxAdapter(
                    child: Padding(
                      padding: const EdgeInsets.all(16),
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          ChoiceChip(
                            label: Text(
                              'Menunggu Review (${provider.pendingReports.length})',
                            ),
                            selected: _pendingOnly,
                            onSelected: (_) =>
                                setState(() => _pendingOnly = true),
                          ),
                          ChoiceChip(
                            label: const Text('Semua Laporan'),
                            selected: !_pendingOnly,
                            onSelected: (_) =>
                                setState(() => _pendingOnly = false),
                          ),
                        ],
                      ),
                    ),
                  ),
                if (reports.isEmpty)
                  const SliverFillRemaining(
                    hasScrollBody: false,
                    child: Center(
                      child: Padding(
                        padding: EdgeInsets.all(24),
                        child: Text(
                          'Tidak ada laporan.',
                          textAlign: TextAlign.center,
                        ),
                      ),
                    ),
                  ),
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList.builder(
                    itemCount: reports.length,
                    itemBuilder: (_, i) =>
                        _ReportCard(report: reports[i], teacher: teacher),
                  ),
                ),
              ],
            ),
    );
  }
}

class _ReportCard extends StatelessWidget {
  final ReplyReportModel report;
  final bool teacher;
  const _ReportCard({required this.report, required this.teacher});

  void _review(BuildContext context, bool remove) {
    final provider = context.read<TicketProvider>();
    showDialog<void>(
      context: context,
      builder: (_) => ReasonDialog(
        title: remove ? 'Hapus balasan dan beri teguran?' : 'Tolak laporan?',
        explanation: remove
            ? 'Balasan akan dihapus dari diskusi. Catatan guru dikirim sebagai teguran kepada penulis. Jika jawaban terbaik dihapus, tiket dibuka kembali.'
            : 'Balasan tetap tersedia. Jelaskan hasil peninjauan agar pelapor memahami keputusan guru.',
        fieldLabel: 'Catatan guru',
        confirmLabel: remove ? 'Hapus dan Tegur' : 'Tolak Laporan',
        onConfirm: (reason) {
          final result = provider.reviewReport(
            report.id,
            removeReply: remove,
            feedback: reason,
          );
          return result is Failure<ReplyReportModel> ? result.message : null;
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) => Card(
    key: ValueKey('report-${report.id}'),
    margin: const EdgeInsets.only(bottom: 16),
    child: Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            report.ticketTitle,
            style: Theme.of(context).textTheme.titleMedium,
          ),
          const SizedBox(height: 8),
          Text(
            replyReportStatusLabel(report.status),
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          if (teacher) Text('Pelapor: ${report.reporterName}'),
          Text('Penulis balasan: ${report.authorName}'),
          const SizedBox(height: 8),
          const Text(
            'Salinan balasan',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          Text(report.replyContent),
          const SizedBox(height: 12),
          Text('Alasan laporan: ${report.reason}'),
          Text('Dilaporkan: ${_time(report.createdAt)}'),
          if (report.status != ReplyReportStatus.pending) ...[
            const Divider(),
            Text('Catatan guru: ${report.feedback}'),
            Text(
              'Ditinjau oleh ${report.reviewerName} · ${_time(report.reviewedAt!)}',
            ),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              OutlinedButton(
                onPressed: () {
                  final ticket = context.read<TicketProvider>().getTicketById(
                    report.ticketId,
                  );
                  if (ticket != null) {
                    Navigator.push(
                      context,
                      MaterialPageRoute<void>(
                        builder: (_) => TicketDetailScreen(ticket: ticket),
                      ),
                    );
                  }
                },
                child: const Text('Buka Tiket'),
              ),
              if (teacher && report.status == ReplyReportStatus.pending) ...[
                OutlinedButton(
                  onPressed: () => _review(context, false),
                  child: const Text('Tolak Laporan'),
                ),
                ElevatedButton(
                  onPressed: () => _review(context, true),
                  child: const Text('Hapus dan Tegur'),
                ),
              ],
            ],
          ),
        ],
      ),
    ),
  );

  String _time(DateTime date) =>
      '${date.day}/${date.month}/${date.year} '
      '${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
}
