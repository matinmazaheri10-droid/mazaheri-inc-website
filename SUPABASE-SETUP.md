# MAZAHERI INC. — Supabase setup

This repository is a static GitHub Pages website. Supabase will provide the database, authentication and image storage for the management dashboard.

## What this first database version contains

- Coaches: names, profiles, specialties, qualifications and photo URLs.
- Venues: partner gyms, addresses and descriptions.
- Classes: class descriptions linked to a coach and venue.
- Class sessions: dated start/end times and capacity for each occurrence.
- Registration requests: private requests submitted by visitors; admins can review and update their status.
- Admin allowlist: only explicitly allowlisted Supabase Auth users can manage records.

## Create the Supabase project

1. Visit https://supabase.com and sign in or create an account.
2. Create a new project named `mazaheri-inc`.
3. Choose a database region reasonably close to the people who will use the site. The region cannot normally be changed after project creation.
4. Set a strong database password and keep it in your password manager. Do not send it in chat or commit it to GitHub.
5. Wait for the project to finish provisioning.

## Create the database tables

1. Open the project dashboard.
2. Go to **SQL Editor** and create a new query.
3. Open `supabase/schema.sql` from this repository, copy its full contents into the SQL Editor and run it.
4. Confirm the tables appear under **Table Editor**.

## Create your admin login

1. In Supabase, open **Authentication → Users** and add your own user (email/password or the available invite flow).
2. Copy that user's UUID.
3. In **SQL Editor**, run the following, replacing the sample UUID with your own Auth user UUID:

```sql
insert into public.admin_users (user_id)
values ('00000000-0000-0000-0000-000000000000');
```

Only add accounts you personally control. Do not make public sign-up an admin mechanism.

## Public browser key and project URL

For the website integration, the browser needs the project's **Project URL** and **publishable key** (older projects may label this the **anon** key). These are designed for browser use when Row Level Security is enabled.

- Find them in **Project Settings → API** (or the API keys section).
- Never share or publish the **service_role** key, secret API keys, database password, or personal access token. Those bypass important protections.
- Do not turn off Row Level Security.

## Next implementation step

After the project and schema are ready, the site can be connected to these tables and the admin dashboard can be added. The dashboard will use Supabase Auth and the admin allowlist; the public site will only read published records and submit registration requests.

The current WhatsApp registration flow remains unchanged until the database-backed form has been tested.
