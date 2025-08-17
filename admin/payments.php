<!DOCTYPE html>
<html lang="en">
<head>
    <meta charset="UTF-8">
    <title>SkillHive Admin - Payments</title>
    <meta name="viewport" content="width=device-width, initial-scale=1.0">
    <link rel="stylesheet" href="css/index.css">
    <link rel="stylesheet" href="css/payments.css">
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
                    <h2>Payments (GCash)</h2>
                </div>
                <div class="summary-cards">
                    <div class="summary-card">
                        <span class="icon">&#128179;</span>
                        <div>
                            <div class="label">Transactions Today</div>
                            <div class="value">8</div>
                        </div>
                    </div>
                    <div class="summary-card">
                        <span class="icon">&#9203;</span>
                        <div>
                            <div class="label">Pending Payouts</div>
                            <div class="value">2</div>
                        </div>
                    </div>
                    <div class="summary-card">
                        <span class="icon">&#128181;</span>
                        <div>
                            <div class="label">Total Revenue</div>
                            <div class="value">₱18,500</div>
                        </div>
                    </div>
                </div>
                <div class="filters-bar">
                    <input type="search" placeholder="Search transactions..." aria-label="Search transactions">
                    <select aria-label="Date Range">
                        <option>Date Range</option>
                        <option>Today</option>
                        <option>This Week</option>
                        <option>This Month</option>
                    </select>
                    <select aria-label="User Role">
                        <option>User Role</option>
                        <option>Learner</option>
                        <option>Tutor</option>
                    </select>
                    <select aria-label="Status">
                        <option>Status</option>
                        <option>Completed</option>
                        <option>Pending</option>
                        <option>Rejected</option>
                    </select>
                </div>
            </main>
        </div>
    </div>
</body>
</html>
