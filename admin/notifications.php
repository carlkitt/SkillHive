<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - Notifications</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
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
        <aside class="sidebar" aria-label="Sidebar navigation">
            <div class="brand">
                <span class="logo">&#128187;</span>
                <span>SkillHive</span>
            </div>
            <button class="collapse-btn" title="Toggle sidebar" aria-label="Toggle sidebar" style="display:none">&#9776;</button>
            <nav class="nav" role="navigation">
                <a href="index.html"><span class="nav-icon">&#127968;</span><span>Dashboard</span></a>
                <a href="tutor-approval.html"><span class="nav-icon">&#128221;</span><span>Tutor Approval</span></a>
                <a href="session-monitoring.html"><span class="nav-icon">&#128250;</span><span>Session Monitoring</span></a>
                <a href="analytics.html"><span class="nav-icon">&#128200;</span><span>Analytics</span></a>
                <a href="user-management.html"><span class="nav-icon">&#128101;</span><span>User Management</span></a>
                <a href="payments.html"><span class="nav-icon">&#128179;</span><span>Payments</span></a>
                <a href="reports.html"><span class="nav-icon">&#128196;</span><span>Reports</span></a>
                <a href="notifications.html" class="active"><span class="nav-icon">&#128276;</span><span>Notifications</span></a>
            </nav>
            <button class="logout" aria-label="Logout"><span class="nav-icon">&#128682;</span><span>Logout</span></button>
        </aside>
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
