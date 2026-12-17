-- =========================================================
-- tests.sql: Marketplace database (PostgreSQL)
-- Run setup.sql first. Part 1 inserts test data,
-- part 2 has the required queries, part 3 our own queries.
-- =========================================================

-- =========================================================
-- 1. TEST DATA (parent tables first, so FKs have something to point to)
-- =========================================================

INSERT INTO cities (name) VALUES
    ('Stockholm'), ('Göteborg'), ('Jönköping');

INSERT INTO categories (name) VALUES
    ('Grafikkort'), ('Skärmar'), ('Processorer'), ('Kylning');

INSERT INTO users (username, email, password_hash, city_id) VALUES
    ('anna', 'anna@mail.se', 'hash_anna', 1),
    ('ali',  'ali@mail.se',  'hash_ali',  2),
    ('sara', 'sara@mail.se', 'hash_sara', 3),
    ('erik', 'erik@mail.se', 'hash_erik', NULL);  -- erik doesn't share his city

-- ads: 2 sold (have a buyer = a deal), 3 active "sell", 1 "buy"
INSERT INTO ads (seller_id, buyer_id, category_id, city_id, title, description, price, ad_type, status, can_ship, used_months, has_warranty, last_serviced, created_at) VALUES
    (1, 2,    1, 1, 'RTX 4070 Ti',       'Barely used, original box.',   7500, 'sell', 'sold',   true,  6,    true,  NULL,         '2026-12-01 10:00'),
    (2, NULL, 2, 2, 'Samsung 27" 144Hz', 'No dead pixels.',              2000, 'sell', 'active', false, 24,   false, NULL,         '2026-12-05 14:30'),
    (3, NULL, 3, 3, 'Wanted: Ryzen 7',   'Looking for a Ryzen 7 5800X.', 1500, 'buy',  'active', true,  NULL, false, NULL,         '2026-12-08 09:15'),
    (4, 3,    4, 1, 'Noctua NH-D15',     'Great cooler, cleaned.',        600, 'sell', 'sold',   true,  36,   false, '2026-11-20', '2026-12-10 18:00'),
    (1, NULL, 1, 1, 'RTX 3080',          'Works perfectly.',             4500, 'sell', 'active', true,  30,   false, '2026-10-01', '2026-12-14 12:00'),
    (3, NULL, 2, 3, 'LG UltraGear 32"',  'Like new, with warranty.',     3200, 'sell', 'active', false, 3,    true,  NULL,         '2026-12-16 20:45');

INSERT INTO ad_images (ad_id, image_url) VALUES
    (1, 'images/rtx4070_front.jpg'),
    (1, 'images/rtx4070_box.jpg'),
    (2, 'images/samsung27.jpg'),
    (5, 'images/rtx3080.jpg');

INSERT INTO comments (ad_id, user_id, content, created_at) VALUES
    (1, 2, 'Is the price negotiable?',          '2026-12-01 12:00'),
    (1, 1, 'Small discount if you pick it up.', '2026-12-01 12:30'),
    (5, 3, 'Has it been used for mining?',      '2026-12-14 15:00'),
    (5, 1, 'No, only gaming.',                  '2026-12-14 15:20');

INSERT INTO comment_likes (user_id, comment_id) VALUES
    (3, 1), (4, 1), (2, 4);

INSERT INTO messages (sender_id, receiver_id, ad_id, content, sent_at) VALUES
    (2, 1, 1,    'Hi! Can I buy the RTX for 7500?',  '2026-12-01 13:00'),
    (1, 2, 1,    'Yes, deal! Swish works for me.',   '2026-12-01 13:05'),
    (2, 1, 1,    'Paid, thanks!',                    '2026-12-01 13:20'),
    (3, 4, NULL, 'Hi Erik, do you sell more parts?', '2026-12-11 10:00');

-- reviews only on sold ads (1 and 4), only between that ad's buyer and seller
INSERT INTO reviews (ad_id, reviewer_id, reviewed_id, rating, comment) VALUES
    (1, 2, 1, 5, 'Fast reply and well packed!'),
    (1, 1, 2, 5, 'Paid right away, great buyer.'),
    (4, 3, 4, 4, 'Good cooler, a bit dusty.');

INSERT INTO payments (ad_id, amount, method, paid_at) VALUES
    (1, 7500, 'swish', '2026-12-01 13:20'),
    (4,  600, 'cash',  '2026-12-12 17:00');

INSERT INTO deals (ad_id, deal_price, starts_at, ends_at) VALUES
    (5, 3900, '2026-12-15 00:00', '2026-12-21 23:59'),
    (2, 1700, '2026-12-05 00:00', '2026-12-07 23:59');

INSERT INTO memberships (user_id, level, starts_at) VALUES
    (1, 'premium', '2026-01-01'),
    (2, 'basic',   '2026-06-01'),
    (3, 'basic',   '2026-09-15');

INSERT INTO reports (reporter_id, ad_id, reason, status) VALUES
    (4, 3, 'wrong_category', 'open'),
    (2, 6, 'scam',           'closed');

-- =========================================================
-- 2. REQUIRED QUERIES
-- =========================================================

-- Q1: all ads
SELECT * FROM ads;

-- Q2: top 10 newest ads
SELECT ad_id, title, price, created_at
FROM ads
ORDER BY created_at DESC
LIMIT 10;

-- Q3: one specific user
SELECT * FROM users
WHERE username = 'anna';

-- Q4: all comments by a specific user, with the ad title (JOIN)
SELECT users.username, ads.title, comments.content, comments.created_at
FROM comments
JOIN users ON comments.user_id = users.user_id
JOIN ads   ON comments.ad_id   = ads.ad_id
WHERE users.username = 'anna'
ORDER BY comments.created_at;

-- Q5: all reviews: who reviewed whom, for which deal (JOIN)
-- A review points to an ad (the deal) and to two users.
-- users is joined twice, so each copy gets its own name: reviewer and reviewed.
SELECT ads.title AS deal,
       reviewer.username AS reviewer,
       reviewed.username AS reviewed,
       reviews.rating,
       reviews.comment
FROM reviews
JOIN ads            ON reviews.ad_id       = ads.ad_id
JOIN users reviewer ON reviews.reviewer_id = reviewer.user_id
JOIN users reviewed ON reviews.reviewed_id = reviewed.user_id
ORDER BY reviews.created_at;

-- =========================================================
-- 3. EXTRA QUERIES
-- =========================================================

-- E1: all messages between anna (1) and ali (2), in chat order
SELECT sender_id, receiver_id, content, sent_at
FROM messages
WHERE (sender_id = 1 AND receiver_id = 2)
   OR (sender_id = 2 AND receiver_id = 1)
ORDER BY sent_at;

-- E2: deals that are active right now
SELECT ads.title, ads.price AS normal_price, deals.deal_price, deals.ends_at
FROM deals
JOIN ads ON deals.ad_id = ads.ad_id
WHERE NOW() BETWEEN deals.starts_at AND deals.ends_at;

-- E3: top sellers: average stars and number of reviews
SELECT users.username, ROUND(AVG(reviews.rating), 1) AS avg_stars, COUNT(*) AS review_count
FROM reviews
JOIN users ON reviews.reviewed_id = users.user_id
GROUP BY users.username
ORDER BY avg_stars DESC;

-- E4: number of ads per category (LEFT JOIN keeps empty categories)
SELECT categories.name, COUNT(ads.ad_id) AS ad_count
FROM categories
LEFT JOIN ads ON ads.category_id = categories.category_id
GROUP BY categories.name
ORDER BY ad_count DESC;

-- E5: active ads in Stockholm
SELECT ads.title, ads.price
FROM ads
JOIN cities ON ads.city_id = cities.city_id
WHERE cities.name = 'Stockholm' AND ads.status = 'active';

-- E6: number of likes on each comment
SELECT comments.content, COUNT(comment_likes.user_id) AS likes
FROM comments
LEFT JOIN comment_likes ON comment_likes.comment_id = comments.comment_id
GROUP BY comments.comment_id, comments.content
ORDER BY likes DESC;

-- E7: all pictures for one ad
SELECT ads.title, ad_images.image_url
FROM ad_images
JOIN ads ON ad_images.ad_id = ads.ad_id
WHERE ads.ad_id = 1;

-- E8: open reports for admins to handle
SELECT reports.report_id, users.username AS reporter, ads.title, reports.reason
FROM reports
JOIN users ON reports.reporter_id = users.user_id
JOIN ads   ON reports.ad_id = ads.ad_id
WHERE reports.status = 'open';

-- E9: shippable items with warranty under 5000 kr
SELECT title, price, used_months
FROM ads
WHERE can_ship = true AND has_warranty = true AND price < 5000 AND status = 'active';

-- E10: premium members
SELECT users.username, memberships.starts_at
FROM memberships
JOIN users ON memberships.user_id = users.user_id
WHERE memberships.level = 'premium';