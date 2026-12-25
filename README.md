# 🐾 MeowCare

**Trusted cat care, whenever you need it.**

MeowCare is a mobile app that connects cat owners ("pawrents") with trusted, approved cat sitters for home visits. Pawrents create a profile for each cat, find a sitter nearby and send a booking request; sitters review the cats' needs and accept or decline.

<!-- Add 3–4 screenshots here, e.g.:
<p align="center">
  <img src="docs/screenshots/welcome.png" width="220">
  <img src="docs/screenshots/find_sitter.png" width="220">
  <img src="docs/screenshots/cat_profile.png" width="220">
  <img src="docs/screenshots/booking_detail.png" width="220">
</p>
-->

> **Live demo:** _add your link here_ · **Demo login:** _add a demo account here_

---

## The problem

Cat owners who travel, work long hours or face emergencies struggle to find someone reliable to look after their cats. Most rely on word of mouth or social media groups, with no easy way to check a caretaker's experience or availability.

## Features

**For pawrents**
- Sign up, log in, reset a forgotten password with an emailed code, and choose a role (pawrent or sitter)
- Cat profiles with photo, breed, age, diet, habits, health notes and vet contact
- Find approved sitters, filtered by area and service
- Sitter profiles with photo, price per visit, experience, services and available days
- Booking requests: dates, visits per day, which cats, notes, and an estimated total
- My bookings (upcoming and past) with live status: Pending → Accepted → Completed
- Cancel a booking, mark it completed, and WhatsApp the sitter once they accept

**For sitters**
- Sitter profile with photo, bio, price, area, services, available days and WhatsApp number
- Approval status (waiting / approved) — only approved sitters appear in search
- Incoming requests with Accept / Decline
- Read-only cat profiles for cats in their bookings, so they know exactly how to care for them
- Schedule of upcoming visits and booking history

**Design**
- Pink "glass" theme with a gradient background
- Welcome screen with a hand-drawn cat mascot whose eyes follow the cursor or your finger

## Tech stack

| Layer | Technology |
|---|---|
| App | Flutter, Dart (`material_ui`) |
| Backend | Supabase: PostgreSQL, Auth, Storage |
| Security | Row Level Security (RLS) policies and database triggers |
| Packages | `supabase_flutter`, `image_picker`, `url_launcher` |

## Architecture

```
lib/
├── main.dart        App start: connects to Supabase, applies the theme
├── screens/         What users see and tap (owner/, sitter/, common/)
├── services/        All communication with Supabase
├── models/          Shapes of the data (Cat, Booking, SitterProfile…)
├── widgets/         Reusable UI pieces (cat avatar, status chip, mascot)
├── theme/           Pink glass theme
├── config/          App constants and Supabase keys (keys not committed)
└── utils/           Date and money formatting

supabase/            SQL to set up the database, run in order (01 → 04)
```

Screens never talk to Supabase directly; they call services. This keeps the UI simple and the data logic in one place.

## Security highlights

Security is enforced **in the database**, not only in the app:

- **Owners** can only see and edit their own cats and bookings.
- **Sitters** can only read the cats that are part of their bookings.
- **Only approved sitters** appear in search; sitters cannot approve themselves (enforced by a trigger).
- **Users pick a role once** and can never make themselves admin.
- **Booking status rules** are enforced by a trigger: only the sitter can accept/decline, only the owner can cancel or complete.
- **Phone numbers** are stored separately and only shown to the other person after a booking is accepted.
- **Booking price** is copied from the sitter's profile by the database, so the app cannot send a fake price.
- **Creating a booking** and its cats happens in one database function: all or nothing.
- **Photos**: each user can only upload or delete files in their own storage folder.

## Run it yourself

1. Create a Supabase project, then in **SQL Editor** run the files in `supabase/` in order:
   `01_schema.sql` → `02_storage_cat_photos.sql` → `03_storage_profile_photos.sql` → `04_bookings.sql`
2. Copy `lib/config/secrets.example.dart` to `lib/config/secrets.dart` and add your Supabase URL and publishable key.
3. Run:
   ```
   flutter pub get
   flutter run
   ```
4. For forgot password: in **Authentication → Emails → Reset password**, paste the template from `supabase/05_reset_password_email.html`.
5. To approve a sitter, set `is_approved = true` in the `sitter_profiles` table.

## Roadmap

- Ratings and reviews
- Photo and video updates from sitters during a visit
- In-app payment
- Drop-off boarding
- Push notifications
- More areas beyond Shah Alam

## Author

**Amirah Zulaikha Azmi** · _add your LinkedIn / portfolio link_
