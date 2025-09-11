<?php
// Admin screen: View and manage recommended categories
// Includes the shared sidebar which also establishes a session and CSRF token
require_once __DIR__ . '/_sidebar.php';

// DB connection (same credentials used elsewhere in admin)
$mysqli = new mysqli('localhost', 'root', '', 'skillhivedb');
if ($mysqli->connect_error) {
    $dbError = 'DB connect error: ' . htmlspecialchars($mysqli->connect_error);
}

// Backend base URL for uploads (change if your Node server runs on another host or port)
$backendBase = 'http://127.0.0.1:3000';

// Helper to escape output
function h($s) { return htmlspecialchars((string)$s); }

$message = '';
if ($_SERVER['REQUEST_METHOD'] === 'POST') {
    // Basic CSRF protection (token produced by _sidebar.php stored in session)
    $token = $_POST['csrf_token'] ?? '';
    if (empty($_SESSION['logout_csrf']) || !hash_equals($_SESSION['logout_csrf'], $token)) {
        $message = 'Invalid CSRF token.';
    } else {
        $action = $_POST['action'] ?? '';
        $id = intval($_POST['id'] ?? 0);
        if ($id <= 0) {
            $message = 'Invalid id';
        } else {
            if ($action === 'approve') {
                // fetch recommended row (include tutor_id)
                $stmt = $mysqli->prepare('SELECT tutor_id, slug, name, description FROM recommended_categories WHERE id = ? LIMIT 1');
                $stmt->bind_param('i', $id);
                $stmt->execute();
                $res = $stmt->get_result();
                $row = $res->fetch_assoc();
                $stmt->close();
                if ($row) {
                    // insert into categories if slug missing
                    $tutorId = trim($row['tutor_id'] ?? '');
                    $slug = trim($row['slug']);
                    $name = trim($row['name']);
                    $description = trim($row['description']);

                    // handle optional uploaded image (JPG/PNG)
                    $imageUploaded = false;
                    $imageUrl = null;
                    if (!empty($_FILES['category_image']) && isset($_FILES['category_image']['tmp_name']) && is_uploaded_file($_FILES['category_image']['tmp_name'])) {
                        $f = $_FILES['category_image'];
                        if ($f['error'] === UPLOAD_ERR_OK) {
                            // Attempt to POST file to Node backend upload endpoint (/api/upload/category-image)
                            $uploadUrl = rtrim($backendBase, '/') . '/api/upload/category-image';
                            $cfile = new CURLFile($f['tmp_name'], $f['type'], $f['name']);
                            $post = ['file' => $cfile, 'slug' => $slug];
                            $ch = curl_init();
                            curl_setopt($ch, CURLOPT_URL, $uploadUrl);
                            curl_setopt($ch, CURLOPT_POST, true);
                            curl_setopt($ch, CURLOPT_POSTFIELDS, $post);
                            curl_setopt($ch, CURLOPT_RETURNTRANSFER, true);
                            curl_setopt($ch, CURLOPT_CONNECTTIMEOUT, 5);
                            curl_setopt($ch, CURLOPT_TIMEOUT, 20);
                            $resp = curl_exec($ch);
                            $curlErr = curl_error($ch);
                            $errno = curl_errno($ch);
                            $httpCode = curl_getinfo($ch, CURLINFO_HTTP_CODE);
                            curl_close($ch);

                            if ($resp !== false && $httpCode >= 200 && $httpCode < 300) {
                                $j = json_decode($resp, true);
                                if (!empty($j['ok']) && !empty($j['url'])) {
                                    // use absolute backend URL so frontend can fetch directly
                                    $imageUrl = rtrim($backendBase, '/') . $j['url'];
                                    $imageUploaded = true;
                                } else {
                                    // unexpected JSON shape from backend
                                    if ($message === '') $message = 'Backend upload returned unexpected response: ' . substr((string)$resp, 0, 300);
                                }
                            } else {
                                // remote upload failed; capture reason and fall back to local storage
                                if ($resp === false) {
                                    if ($message === '') $message = 'Remote upload failed (curl error): ' . ($curlErr ?: 'unknown');
                                } else {
                                    if ($message === '') $message = 'Remote upload failed (HTTP ' . intval($httpCode) . '): ' . substr((string)$resp, 0, 300);
                                }
                                // proceed to local move below as fallback
                            }
                        } else {
                            $message = 'Image upload error.';
                        }
                    }
                    // If remote upload didn't set $imageUploaded, fall back to saving locally to backend path accessible by Node
                    if (!$imageUploaded && !empty($_FILES['category_image']) && isset($_FILES['category_image']['tmp_name']) && is_uploaded_file($_FILES['category_image']['tmp_name'])) {
                        $f = $_FILES['category_image'];
                        $finfo = finfo_open(FILEINFO_MIME_TYPE);
                        $mime = finfo_file($finfo, $f['tmp_name']);
                        finfo_close($finfo);
                        $allowed = ['image/jpeg' => 'jpg', 'image/png' => 'png'];
                        if (isset($allowed[$mime])) {
                            $ext = $allowed[$mime];
                            $base = $slug !== '' ? preg_replace('/[^a-z0-9_-]/i', '_', $slug) : preg_replace('/[^a-z0-9_-]/i', '_', pathinfo($f['name'], PATHINFO_FILENAME));
                            $filename = $base . '_' . time() . '.' . $ext;
                            // absolute path to backend assets (update as needed if backend moved)
                            $uploadDir = __DIR__ . '/../backend/src/assets/images/mainpage_pictures/';
                            if (!is_dir($uploadDir)) @mkdir($uploadDir, 0755, true);
                            $dest = $uploadDir . $filename;
                            if (move_uploaded_file($f['tmp_name'], $dest)) {
                                // store a web-accessible absolute URL to the Node backend static path
                                $imageUrl = rtrim($backendBase, '/') . '/assets/images/mainpage_pictures/' . $filename;
                                $imageUploaded = true;
                            } else {
                                if ($message === '') $message = 'Failed to move uploaded image file.';
                            }
                        } else {
                            if ($message === '') $message = 'Invalid image type. Only JPG and PNG allowed.';
                        }
                    }

                    // check if categories table already has the slug
                    $chk = $mysqli->prepare('SELECT id FROM categories WHERE slug = ? LIMIT 1');
                    $chk->bind_param('s', $slug);
                    $chk->execute();
                    $chkRes = $chk->get_result();
                    $existsRow = $chkRes->fetch_assoc();
                    $exists = (bool)$existsRow;
                    $chk->close();

                    $categoryId = null;
                    if (!$exists) {
                        if ($imageUploaded) {
                            $ins = $mysqli->prepare('INSERT INTO categories (slug, name, description, image_url) VALUES (?, ?, ?, ?)');
                            $ins->bind_param('ssss', $slug, $name, $description, $imageUrl);
                        } else {
                            $ins = $mysqli->prepare('INSERT INTO categories (slug, name, description) VALUES (?, ?, ?)');
                            $ins->bind_param('sss', $slug, $name, $description);
                        }
                        $ok = $ins->execute();
                        if ($ok) {
                            $categoryId = $mysqli->insert_id;
                        } else {
                            $message = 'Failed to insert into categories: ' . h($mysqli->error);
                        }
                        $ins->close();
                    } else {
                        $categoryId = $existsRow['id'];
                        $message = 'Category with the same slug already exists; recommended item will still be marked approved.';
                        // if the category exists and an image was uploaded, update its image_url
                        if ($imageUploaded) {
                            $upImg = $mysqli->prepare('UPDATE categories SET image_url = ? WHERE id = ?');
                            $upImg->bind_param('si', $imageUrl, $categoryId);
                            $upImg->execute();
                            $upImg->close();
                        }
                    }

                    // update recommended status
                    $upd = $mysqli->prepare('UPDATE recommended_categories SET status = "approved", updated_at = NOW() WHERE id = ?');
                    $upd->bind_param('i', $id);
                    $upd->execute();
                    $upd->close();

                    // Insert a notification for the tutor (user_id = tutor_id)
                    $userIdInt = intval($tutorId);
                    if ($userIdInt > 0) {
                        $notifTitle = 'Recommendation Approved';
                        $notifMessage = 'Your category recommendation "' . $mysqli->real_escape_string($name) . '" has been approved.';
                        // related_id: point to created category id when available, otherwise the recommended id
                        $relatedId = $categoryId ? intval($categoryId) : intval($id);
                        $nstmt = $mysqli->prepare('INSERT INTO notifications (user_id, type, title, message, is_read, created_at, related_id) VALUES (?, ?, ?, ?, 0, NOW(), ?)');
                        if ($nstmt) {
                            $type = 'category_recommendation';
                            $nstmt->bind_param('isssi', $userIdInt, $type, $notifTitle, $notifMessage, $relatedId);
                            $nstmt->execute();
                            $nstmt->close();
                        }
                        // if prepare failed we silently continue
                    }

                    if ($message === '') $message = 'Recommendation approved.';
                } else {
                    $message = 'Recommendation not found.';
                }
            } elseif ($action === 'reject') {
                $upd = $mysqli->prepare('UPDATE recommended_categories SET status = "rejected", updated_at = NOW() WHERE id = ?');
                $upd->bind_param('i', $id);
                $ok = $upd->execute();
                $upd->close();
                $message = $ok ? 'Recommendation rejected.' : 'Failed to update.';
            } elseif ($action === 'delete') {
                $del = $mysqli->prepare('DELETE FROM recommended_categories WHERE id = ?');
                $del->bind_param('i', $id);
                $ok = $del->execute();
                $del->close();
                $message = $ok ? 'Recommendation deleted.' : 'Failed to delete.';
            }
        }
    }
}

// Fetch list
$rows = [];
if (empty($dbError)) {
    $res = $mysqli->query('SELECT id, tutor_id, slug, name, description, reason, status, created_at, updated_at FROM recommended_categories ORDER BY created_at DESC');
    if ($res) {
        while ($r = $res->fetch_assoc()) $rows[] = $r;
        $res->close();
    } else {
        $dbError = 'Query error: ' . h($mysqli->error);
    }
}
?>
<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <title>Admin — Recommended Categories</title>
  <meta name="viewport" content="width=device-width,initial-scale=1">
  <link rel="stylesheet" href="css/admin.css">
  <style>
    /* Minimal table styling for admin */
    main { padding: 20px; }
    table { width: 100%; border-collapse: collapse; }
    th, td { padding: 8px 10px; border: 1px solid #e0e0e0; }
    th { background: #fafafa; text-align: left; }
    .msg { margin: 12px 0; padding: 10px; background: #eef; border: 1px solid #ccd; }
    form.inline { display: inline; }
    .actions button { margin-right:6px; }
    pre.desc { white-space: pre-wrap; font-family: monospace; }
  </style>
</head>
<body>
<?php // _sidebar.php already echoed the sidebar nav ?>
<main>
  <h1>Recommended Categories</h1>
  <?php if (!empty($dbError)): ?>
    <div class="msg" style="background:#fee;border-color:#fbb;">Database error: <?= h($dbError) ?></div>
  <?php endif; ?>
  <?php if ($message): ?>
    <div class="msg"><?= h($message) ?></div>
  <?php endif; ?>

  <table>
    <thead>
      <tr>
        <th>ID</th>
        <th>Tutor ID</th>
        <th>Slug</th>
        <th>Name</th>
        <th>Description</th>
        <th>Reason</th>
        <th>Status</th>
        <th>Created</th>
        <th>Updated</th>
        <th>Actions</th>
      </tr>
    </thead>
    <tbody>
      <?php if (empty($rows)): ?>
        <tr><td colspan="10">No recommendations found.</td></tr>
      <?php else: ?>
        <?php foreach ($rows as $r): ?>
          <tr>
            <td><?= h($r['id']) ?></td>
            <td><?= h($r['tutor_id']) ?></td>
            <td><?= h($r['slug']) ?></td>
            <td><?= h($r['name']) ?></td>
            <td><pre class="desc"><?= h($r['description']) ?></pre></td>
            <td><pre class="desc"><?= h($r['reason']) ?></pre></td>
            <td><?= h($r['status']) ?></td>
            <td><?= h($r['created_at']) ?></td>
            <td><?= h($r['updated_at']) ?></td>
            <td class="actions">
              <?php if ($r['status'] === 'pending'): ?>
                <form class="inline" method="post" onsubmit="return confirm('Approve this recommendation?');" enctype="multipart/form-data">
                  <input type="hidden" name="csrf_token" value="<?= h($_SESSION['logout_csrf']) ?>">
                  <input type="hidden" name="id" value="<?= h($r['id']) ?>">
                  <input type="hidden" name="action" value="approve">
                  <!-- Optional image upload for the category (JPG/PNG) -->
                  <label style="font-size:12px;display:inline-block;margin-right:6px;">
                    <input type="file" name="category_image" accept="image/jpeg,image/png" style="display:inline-block;"> Choose image
                  </label>
                  <button type="submit">Approve</button>
                </form>
                <form class="inline" method="post" onsubmit="return confirm('Reject this recommendation?');">
                  <input type="hidden" name="csrf_token" value="<?= h($_SESSION['logout_csrf']) ?>">
                  <input type="hidden" name="id" value="<?= h($r['id']) ?>">
                  <input type="hidden" name="action" value="reject">
                  <button type="submit">Reject</button>
                </form>
              <?php endif; ?>
              <form class="inline" method="post" onsubmit="return confirm('Delete this recommendation?');">
                <input type="hidden" name="csrf_token" value="<?= h($_SESSION['logout_csrf']) ?>">
                <input type="hidden" name="id" value="<?= h($r['id']) ?>">
                <input type="hidden" name="action" value="delete">
                <button type="submit">Delete</button>
              </form>
            </td>
          </tr>
        <?php endforeach; ?>
      <?php endif; ?>
    </tbody>
  </table>
</main>
</body>
</html>
