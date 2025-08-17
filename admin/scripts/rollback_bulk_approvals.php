<?php
// Rollback approvals created by bulk_auto_approve using batch_key
// Usage: php rollback_bulk_approvals.php <batch_key>
if ($argc < 2) {
  echo "Usage: php rollback_bulk_approvals.php <batch_key>\n";
  exit(1);
}
$batchKey = $argv[1];
$dbHost = '127.0.0.1';
$dbUser = 'root';
$dbPass = '';
$dbName = 'skillhivedb';
$mysqli = new mysqli($dbHost, $dbUser, $dbPass, $dbName);
if ($mysqli->connect_errno) {
  echo "DB connect failed: " . $mysqli->connect_error . PHP_EOL;
  exit(1);
}

// Fetch shadow records
$stmt = $mysqli->prepare('SELECT id, pending_id, created_user_id, created_tutor_id FROM approval_shadow WHERE batch_key = ? ORDER BY id DESC');
$stmt->bind_param('s', $batchKey);
$stmt->execute();
$res = $stmt->get_result();
$rows = [];
while ($r = $res->fetch_assoc()) $rows[] = $r;
$stmt->close();

if (empty($rows)) {
  echo "No shadow records found for batch: {$batchKey}\n";
  exit(0);
}

$errors = [];
$mysqli->begin_transaction();
try {
  foreach ($rows as $r) {
    $pending_id = (int)$r['pending_id'];
    $user_id = $r['created_user_id'] ? (int)$r['created_user_id'] : null;
    $tutor_id = $r['created_tutor_id'] ? (int)$r['created_tutor_id'] : null;

    // delete tutor if exists
    if ($tutor_id) {
      $d = $mysqli->prepare('DELETE FROM tutors WHERE id = ?');
      $d->bind_param('i', $tutor_id);
      $d->execute();
      $d->close();
    }
    // delete user if exists
    if ($user_id) {
      $d2 = $mysqli->prepare('DELETE FROM users WHERE user_id = ?');
      $d2->bind_param('i', $user_id);
      $d2->execute();
      $d2->close();
    }
    // revert pending row
    $u = $mysqli->prepare('UPDATE pending_registrations SET status = "pending", reviewed_by = NULL, reviewed_at = NULL, review_notes = NULL WHERE id = ?');
    $u->bind_param('i', $pending_id);
    $u->execute();
    $u->close();

    // delete shadow entry
    $del = $mysqli->prepare('DELETE FROM approval_shadow WHERE id = ?');
    $del->bind_param('i', $r['id']);
    $del->execute();
    $del->close();
  }
  $mysqli->commit();
  echo "Rollback complete for batch {$batchKey}. Reverted " . count($rows) . " rows.\n";
} catch (Exception $e) {
  $mysqli->rollback();
  echo "Rollback failed: " . $e->getMessage() . "\n";
  exit(1);
}

$mysqli->close();
