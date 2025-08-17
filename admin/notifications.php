<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - Notifications</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link rel="stylesheet" href="css/index.css">
    <link rel="stylesheet" href="css/notifications.css">
    <script>
        // function toggleSidebar() {
        //     document.querySelector('.sidebar').classList.toggle('collapsed');
        // }
        function markRead(btn) {
            const notif = btn.closest('.notification');
            notif.classList.remove('unread');
        }
        function deleteNotif(btn) {
            const notif = btn.closest('.notification');
            notif.remove();
        }
    </script>
</head>
<body>
    <div class="dashboard">
    <?php include __DIR__ . '/_sidebar.php'; ?>
        <div class="main">
            <header class="topbar" aria-label="Top bar">
                <div>
                    <strong>Welcome, Admin</strong>
                </div>
                <div class="actions">
                    <button class="alert" aria-label="Notifications">&#128276;</button>
                    <button class="alert" aria-label="Quick Actions">&#9881;</button>
                </div>
            </header>
            <main class="content">
                <div class="section-header">
                    <h2>Notification Management</h2>
                </div>
                <div class="notifications-card">
                    <ul class="notifications-list">
                    <?php
                    $conn = new mysqli("localhost", "root", "", "skillhivedb");
                    if ($conn->connect_error) {
                        echo '<li class="notification"><div class="content">Database connection failed.</div></li>';
                    } else {
                        $sql = "SELECT * FROM notifications ORDER BY created_at DESC";
                        $result = $conn->query($sql);
                        if ($result && $result->num_rows > 0) {
                            while ($row = $result->fetch_assoc()) {
                                $unread = $row['is_read'] == 0 ? 'unread' : '';
                                $icon = $row['icon'] ? $row['icon'] : '&#128276;';
                                $title = htmlspecialchars($row['title']);
                                $meta = date('M d, Y H:i', strtotime($row['created_at']));
                                $message = htmlspecialchars($row['message']);
                                echo "<li class='notification $unread'>";
                                echo "<span class='icon'>$icon</span>";
                                echo "<div class='content'>";
                                echo "<div class='title'>$title</div>";
                                echo "<div class='meta'>$meta</div>";
                                echo "<div>$message</div>";
                                echo "<div class='actions'>";
                                if ($unread) {
                                    echo "<button class='mark-read' onclick='markRead(this)'>Mark as Read</button>";
                                }
                                echo "<button class='delete' onclick='deleteNotif(this)'>Delete</button>";
                                echo "</div>";
                                echo "</div>";
                                echo "</li>";
                            }
                        } else {
                            echo '<li class="notification"><div class="content">No notifications found.</div></li>';
                        }
                        $conn->close();
                    }
                    ?>
                    </ul>
                </div>
            </main>
        </div>
    </div>
</body>
</html>
