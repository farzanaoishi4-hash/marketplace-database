-- =========================================================
-- setup.sql: Marketplace database (PostgreSQL)
-- Parent tables are created first, so foreign keys can point to them.
-- =========================================================

-- cities: each city stored once, like categories
CREATE TABLE cities (
    city_id SERIAL PRIMARY KEY,          -- PK: one unique number per city
    name    VARCHAR(50) NOT NULL UNIQUE  -- UNIQUE: each city exists once, no typos like "Stokholm"
);

-- users: everyone who buys or sells
CREATE TABLE users (
    user_id       SERIAL PRIMARY KEY,               -- PK: one unique number per user
    username      VARCHAR(50)  NOT NULL UNIQUE,     -- UNIQUE: two users can't share a name
    email         VARCHAR(255) NOT NULL UNIQUE,     -- UNIQUE: one email = one account
    password_hash VARCHAR(255) NOT NULL,            -- NOT NULL: every account needs a password (stored scrambled)
    city_id       INTEGER REFERENCES cities(city_id), -- FK, nullable: sharing your city is optional
    created_at    TIMESTAMP NOT NULL DEFAULT NOW()  -- DEFAULT: "member since", set automatically
);

-- categories: "Grafikkort", "Skärmar"...
CREATE TABLE categories (
    category_id SERIAL PRIMARY KEY,          -- PK: one unique number per category
    name        VARCHAR(50) NOT NULL UNIQUE  -- UNIQUE: each category exists once, so similar ads end up together
);

-- ads: every listing (the ad IS the product)
CREATE TABLE ads (
    ad_id         SERIAL PRIMARY KEY,                                  -- PK: one unique number per ad
    seller_id     INTEGER NOT NULL REFERENCES users(user_id),          -- FK + NOT NULL: every ad has an owner
    buyer_id      INTEGER REFERENCES users(user_id),                   -- FK, nullable: empty until sold = a deal happened
    category_id   INTEGER NOT NULL REFERENCES categories(category_id), -- FK + NOT NULL: every ad has a category
    city_id       INTEGER NOT NULL REFERENCES cities(city_id),         -- FK + NOT NULL: buyers must know where the item is
    title         VARCHAR(100) NOT NULL,                               -- NOT NULL: an ad needs a title
    description   TEXT NOT NULL,                                       -- NOT NULL: buyers need to know what they get
    price         INTEGER NOT NULL CHECK (price >= 0),                 -- CHECK: a price can't be negative
    ad_type       VARCHAR(4) NOT NULL CHECK (ad_type IN ('sell', 'buy')), -- CHECK: only "Säljes" or "Köpes"
    status        VARCHAR(10) NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'sold')), -- DEFAULT: new ads are active / CHECK: two states only
    can_ship      BOOLEAN NOT NULL DEFAULT false,                      -- DEFAULT: pickup unless the seller says it can be shipped
    used_months   INTEGER CHECK (used_months >= 0),                    -- nullable: "buy" ads/new items have none / CHECK: no negative months
    has_warranty  BOOLEAN NOT NULL DEFAULT false,                      -- DEFAULT: no warranty card unless stated
    last_serviced DATE,                                                -- nullable: many items were never serviced
    created_at    TIMESTAMP NOT NULL DEFAULT NOW()                     -- DEFAULT: set automatically, used for "10 newest ads"
);

-- ad_images: one ad can have many pictures
CREATE TABLE ad_images (
    image_id  SERIAL PRIMARY KEY,                                       -- PK: one unique number per picture
    ad_id     INTEGER NOT NULL REFERENCES ads(ad_id) ON DELETE CASCADE, -- FK + CASCADE: ad deleted = its pictures go too
    image_url VARCHAR(255) NOT NULL                                     -- NOT NULL: a picture row needs a link
);

-- comments: public questions under an ad
CREATE TABLE comments (
    comment_id SERIAL PRIMARY KEY,                                       -- PK: own ID, a user can comment many times on one ad
    ad_id      INTEGER NOT NULL REFERENCES ads(ad_id) ON DELETE CASCADE, -- FK + CASCADE: ad deleted = its comments go too
    user_id    INTEGER NOT NULL REFERENCES users(user_id),               -- FK + NOT NULL: someone wrote it
    content    TEXT NOT NULL,                                            -- NOT NULL: an empty comment makes no sense
    created_at TIMESTAMP NOT NULL DEFAULT NOW()                          -- DEFAULT: keeps comments in order
);

-- comment_likes: who liked which comment (M:N users <-> comments)
CREATE TABLE comment_likes (
    user_id    INTEGER NOT NULL REFERENCES users(user_id),                         -- FK: who liked
    comment_id INTEGER NOT NULL REFERENCES comments(comment_id) ON DELETE CASCADE, -- FK + CASCADE: comment deleted = likes go too
    PRIMARY KEY (user_id, comment_id)                                              -- composite PK: one like per user per comment
);

-- messages: private messages between two users
CREATE TABLE messages (
    message_id  SERIAL PRIMARY KEY,                                    -- PK: one unique number per message
    sender_id   INTEGER NOT NULL REFERENCES users(user_id),            -- FK + NOT NULL: every message has a sender
    receiver_id INTEGER NOT NULL REFERENCES users(user_id),            -- FK + NOT NULL: every message has a receiver
    ad_id       INTEGER REFERENCES ads(ad_id) ON DELETE SET NULL,      -- FK, nullable / SET NULL: keep the chat if the ad is deleted
    content     TEXT NOT NULL,                                         -- NOT NULL: an empty message makes no sense
    sent_at     TIMESTAMP NOT NULL DEFAULT NOW(),                      -- DEFAULT: keeps the chat in order
    CHECK (sender_id <> receiver_id)                                   -- CHECK: you can't message yourself
);

-- reviews: users rate each other after a deal (Tradera logic)
CREATE TABLE reviews (
    review_id   SERIAL PRIMARY KEY,                                -- PK: one unique number per review
    ad_id       INTEGER NOT NULL REFERENCES ads(ad_id),            -- FK + NOT NULL: a review is always about a deal
    reviewer_id INTEGER NOT NULL REFERENCES users(user_id),        -- FK: who writes
    reviewed_id INTEGER NOT NULL REFERENCES users(user_id),        -- FK: who is reviewed
    rating      INTEGER NOT NULL CHECK (rating BETWEEN 1 AND 5),   -- CHECK: 1 to 5 stars only
    comment     TEXT,                                              -- nullable: words are optional
    created_at  TIMESTAMP NOT NULL DEFAULT NOW(),                  -- DEFAULT: set automatically
    UNIQUE (ad_id, reviewer_id),                                   -- UNIQUE pair: one review per person per deal
    CHECK (reviewer_id <> reviewed_id)                             -- CHECK: you can't review yourself
);

-- payments: the payment for a finished deal (1:1 with ads)
CREATE TABLE payments (
    payment_id SERIAL PRIMARY KEY,                                     -- PK: one unique number per payment
    ad_id      INTEGER NOT NULL UNIQUE REFERENCES ads(ad_id),          -- FK + UNIQUE: each deal is paid once (1:1)
    amount     INTEGER NOT NULL CHECK (amount > 0),                    -- CHECK: more than 0 kr
    method     VARCHAR(10) NOT NULL CHECK (method IN ('swish', 'card', 'cash')), -- CHECK: supported methods only
    paid_at    TIMESTAMP NOT NULL DEFAULT NOW()                        -- DEFAULT: set automatically
);

-- deals: time-limited special prices on an ad
CREATE TABLE deals (
    deal_id    SERIAL PRIMARY KEY,                                       -- PK: one unique number per offer
    ad_id      INTEGER NOT NULL REFERENCES ads(ad_id) ON DELETE CASCADE, -- FK + CASCADE: ad deleted = offers go too
    deal_price INTEGER NOT NULL CHECK (deal_price >= 0),                 -- CHECK: no negative price
    starts_at  TIMESTAMP NOT NULL,                                       -- NOT NULL: an offer needs a start
    ends_at    TIMESTAMP NOT NULL,                                       -- NOT NULL: an offer needs an end
    CHECK (ends_at > starts_at)                                          -- CHECK: can't end before it starts
);

-- memberships: a user's level (1:1 with users)
CREATE TABLE memberships (
    membership_id SERIAL PRIMARY KEY,                                                   -- PK: one unique number per membership
    user_id       INTEGER NOT NULL UNIQUE REFERENCES users(user_id) ON DELETE CASCADE,  -- FK + UNIQUE: one membership per user (1:1)
    level         VARCHAR(10) NOT NULL DEFAULT 'basic' CHECK (level IN ('basic', 'premium')), -- DEFAULT basic / CHECK: two levels
    starts_at     DATE NOT NULL DEFAULT CURRENT_DATE,                                   -- DEFAULT: starts today
    ends_at       DATE,                                                                 -- nullable: empty = still active
    CHECK (ends_at IS NULL OR ends_at > starts_at)                                      -- CHECK: end must come after start
);

-- reports: users flag ads that break the rules ("Rapportera")
CREATE TABLE reports (
    report_id   SERIAL PRIMARY KEY,                                       -- PK: one unique number per report
    reporter_id INTEGER NOT NULL REFERENCES users(user_id),               -- FK + NOT NULL: who reported
    ad_id       INTEGER NOT NULL REFERENCES ads(ad_id) ON DELETE CASCADE, -- FK + CASCADE: ad deleted = report not needed
    reason      VARCHAR(20) NOT NULL CHECK (reason IN ('scam', 'wrong_category', 'offensive', 'other')), -- CHECK: fixed reasons
    status      VARCHAR(10) NOT NULL DEFAULT 'open' CHECK (status IN ('open', 'closed')), -- DEFAULT open / CHECK: two states
    created_at  TIMESTAMP NOT NULL DEFAULT NOW(),                         -- DEFAULT: set automatically
    UNIQUE (reporter_id, ad_id)                                           -- UNIQUE pair: one report per person per ad
);