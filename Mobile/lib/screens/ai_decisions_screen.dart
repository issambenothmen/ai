final canApprove = item.status == 'pending';
final canReject  = item.status == 'pending';
final canExecute = item.status == 'approved';
final canRollback = item.status == 'executed';

ElevatedButton(
  onPressed: canApprove ? () => run(() => provider.approve(item.id)) : null,
  child: const Text('Approve'),
),

ElevatedButton(
  onPressed: canReject ? () => run(() => provider.reject(item.id)) : null,
  child: const Text('Reject'),
),

ElevatedButton(
  onPressed: canExecute ? () => run(() => provider.execute(item.id)) : null,
  child: const Text('Execute'),
),

TextButton(
  onPressed: canRollback ? () => run(() => provider.rollback(item.id)) : null,
  child: const Text('Rollback'),
),
