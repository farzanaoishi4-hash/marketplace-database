# Marketplace Database

A database design for a second-hand IT marketplace, inspired by SweClockers Marknad.
Users post ads, comment, like comments, message each other, and review each other after a deal.

**Focus:** simplicity, clear relationships, and every constraint explained.

## Files

| File | Content |
|---|---|
| `structure.png` | ER diagram (drawSQL) |
| `setup.sql` | CREATE TABLE for all 13 tables, every constraint commented |
| `tests.sql` | Test data, the required queries and 10 extra queries |

**How to run:** create an empty PostgreSQL database, run `setup.sql`, then `tests.sql`.

## Diagram

![ER diagram] (structure.png.webp)

## Tables

| Table | Purpose | Relationship |
|---|---|---|
| `users` | Buyers and sellers | Parent of most tables |
| `cities` | Each city stored once | 1:N with users and ads |
| `categories` | "Grafikkort", "Skärmar"... | 1:N with ads |
| `ads` | The listings. The ad **is** the product, so no products table | 1:N with users (seller and buyer) |
| `ad_images` | Pictures of an ad | 1:N (one ad, many pictures) |
| `comments` | Public questions under an ad | M:N users ↔ ads, with extra data |
| `comment_likes` | Who liked which comment | M:N, composite PK (user_id, comment_id) |
| `messages` | Private messages, optionally about an ad | 1:N (sender and receiver) |
| `reviews` | Ratings 1–5 after a deal | 1:N, UNIQUE (ad_id, reviewer_id) |
| `payments` | Payment for a finished deal | 1:1 with ads (ad_id UNIQUE) |
| `deals` | Time-limited special prices | 1:N with ads |
| `memberships` | Basic or premium level | 1:1 with users (user_id UNIQUE) |
| `reports` | Users flag ads that break rules | 1:N with users and ads |

## Key design decisions

- **A deal = an ad with a `buyer_id`.** No separate transactions table is needed.
- **Reviews only after a deal** (like Tradera): a review points to a sold ad, between its buyer and seller. One review per person per deal.
- **Likes are on comments**, as on the real site, using a composite key so nobody can like twice.
- **Don't store what can be calculated:** seller ratings and sales are computed with queries, not saved.
- **ON DELETE CASCADE** for things that can't exist without their ad (images, comments, deals); **SET NULL** for messages, so conversations are kept.

## Possible future features

Left out on purpose to keep the design simple and focused:

- **Bids** ("Lägg bud"): offers on an ad before it's sold
- **Favourites**: users saving ads (M:N join table, same pattern as comment_likes)
- **Seller rewards / loyalty points**: benefits for trusted sellers, based on ratings and sales
