# MAZAHERI INC. — Supabase setup

The website is hosted on GitHub Pages (static hosting). Supabase will provide the database, sign-in and storage required for a real admin panel.

## Prepared
- `supabase-schema.sql`: starter schema for coaches, partner venues, classes, class sessions and registration requests.
- Row Level Security: visitors can read published listings and submit requests; explicitly approved admins can manage records and review requests.
- The current registration form still uses WhatsApp click-to-chat. It is not connected to the database yet.

## After creating the Supabase project
1. Open SQL Editor and run `supabase-schema.sql`.
2. In Authentication, create the owner's sign-in account.
3. Copy the Auth user UUID and run the final commented INSERT in the SQL file to grant admin access.
4. Provide the Supabase Project URL and public anon/publishable key for website configuration.
5. Never share or place the database password, service-role key or secret keys in frontend code.
6. Then connect the website and build the authenticated admin screen.

No invented coach, venue, class, timetable, capacity or price records have been added. No payment gateway or WhatsApp Business API is configured. Add a privacy notice before collecting registration data directly in the database.
