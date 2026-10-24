import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/models.dart';
import '../../providers/role_provider.dart';
import '../../utils/result.dart';
import '../../widgets/reason_dialog.dart';

void showRevokeStudentAccess(BuildContext context, UserModel student) {
  final provider = context.read<RoleProvider>();
  final label = student.activeRole == UserRole.moderator
      ? 'Moderator'
      : 'Mentor';
  showDialog<void>(
    context: context,
    builder: (_) => ReasonDialog(
      title: 'Cabut Akses $label?',
      explanation:
          '${student.name} kembali menjadi Mentee dan tidak dapat mengirim balasan. '
          'Permohonan yang masih pending akan ditolak. Siswa dapat mengajukan kembali untuk persetujuan guru.',
      fieldLabel: 'Alasan pencabutan',
      confirmLabel: 'Cabut Akses',
      onConfirm: (reason) {
        final result = provider.revokeAccess(student.id, reason);
        return result is Failure<RoleRevocationModel> ? result.message : null;
      },
    ),
  );
}
