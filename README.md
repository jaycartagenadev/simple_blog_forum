# Blog / Forum App

A simple Blog/Forum app built with **Flutter**, **Provider** (state management),
**go_router** (routing), and **Supabase** (auth, database, storage).

## Features

- **Auth**: email/password registration (no confirm-password field), login, logout.
- **Posts**: public paginated listing (visible logged out), create/view/update/delete,
  each with multiple image upload, preview, and per-image delete.
- **Comments**: full CRUD on each post, each with multiple image upload/delete.
- **Profile**: update display name, upload/replace/remove profile photo.

---

## 1. Set up Supabase

1. Create a project at [supabase.com](https://supabase.com).
2. Go to **Authentication → Providers → Email** and **turn OFF "Confirm email"**.
   This makes sign-up log the user in immediately (no email verification step),
   which is what the app expects.
3. Go to **SQL Editor → New query**, paste in the entire contents of
   [`supabase/schema.sql`](supabase/schema.sql), and run it. This creates:
   - Tables: `profiles`, `posts`, `post_images`, `comments`, `comment_images`
   - Row Level Security policies (public read; write restricted to the owner)
   - A trigger that auto-creates a `profiles` row whenever someone signs up
   - Storage buckets: `avatars`, `post-images`, `comment-images` (all public-read)
     with per-user-folder policies for upload/delete
4. Go to **Project Settings → API** and copy your **Project URL** and **anon public key**.

## 2. Configure the app

Open `lib/config/supabase_config.dart` and fill in the two values from step 1.4:

```dart
class SupabaseConfig {
  static const String url = 'https://YOUR_PROJECT_REF.supabase.co';
  static const String anonKey = 'YOUR_SUPABASE_ANON_KEY';
  ...
}
```

## 3. Platform setup (image picking)

The app was written as pure `lib/` source + `pubspec.yaml`. If you're starting from
this source only, generate the platform folders once with:

```bash
flutter create --platforms=android,ios,web .
```

(Run this **from inside** the `blog_forum_app` folder — it will not overwrite `lib/`
or `pubspec.yaml`, only add `android/`, `ios/`, `web/`, etc.)

Then add the photo-library permission strings `image_picker` needs:

**iOS** — `ios/Runner/Info.plist`, inside the outer `<dict>`:
```xml
<key>NSPhotoLibraryUsageDescription</key>
<string>Used to attach photos to your posts and comments.</string>
```

**Android** — `image_picker` on modern Android uses the system photo picker and needs
no extra permissions for API 33+. If you support older Android versions, add to
`android/app/src/main/AndroidManifest.xml` (outside the `<application>` tag):
```xml
<uses-permission android:name="android.permission.READ_EXTERNAL_STORAGE" android:maxSdkVersion="32" />
```

**Android `minSdkVersion`** — in `android/app/build.gradle`, make sure
`minSdkVersion` is at least `21` (required by `supabase_flutter`).

## 4. Install & run

```bash
flutter pub get
flutter run
```

---

## Project structure

```
lib/
  config/          Supabase URL/key
  models/          PostModel, CommentModel, ProfileModel (parse Supabase joins)
  services/        Thin wrappers around supabase_flutter calls (Auth/Post/Comment/Profile/Storage)
  providers/        ChangeNotifier state: AuthProvider, PostProvider, PostDetailProvider, ProfileProvider
  router/           go_router config + auth-aware redirects
  screens/
    auth/           Login, Register
    posts/          Post list (paginated feed), Create, Edit, Detail (+ comments)
    profile/        Profile (avatar + name)
  widgets/          Reusable UI: image grid/carousel, post card, comment tile/input/edit sheet
supabase/
  schema.sql        Full DB schema, RLS policies, storage buckets
```

### How the pieces fit together

- **State management**: each feature area has its own `ChangeNotifier`. `PostProvider`
  drives the public paginated feed; `PostDetailProvider` is created fresh per
  post-detail screen visit (via `ChangeNotifierProvider(create: ...)`) and owns that
  post's comments. `AuthProvider` wraps `supabase.auth` and is also passed to
  `go_router` as `refreshListenable`, so navigation reacts instantly to sign-in/out.
- **Routing**: `/`, `/post/:id`, `/login`, `/register` are public. `/post/create`,
  `/post/:id/edit`, and `/profile` redirect to `/login` if signed out.
- **Images**: multi-image picking uses `image_picker`'s `pickMultiImage()`. Files are
  uploaded to Supabase Storage under `<bucket>/<userId>/<postId-or-commentId>/<uuid>.<ext>`,
  and the returned public URL is stored in `post_images` / `comment_images` rows
  (ordered by a `position` column). Editing tracks which existing URLs were removed
  (deleted from storage + DB) versus which new local files were added (uploaded +
  inserted) — both create and edit screens share the `EditableImageGrid` widget.
- **Pagination**: `PostProvider.loadMore()` uses Supabase's `.range(from, to)` with a
  page size of 10, triggered by scroll position in `PostListScreen`.

---

## Known simplifications

This app favors clarity/testability over production hardening, per the "simple app"
brief. A few deliberate trade-offs worth knowing about:

- **No email confirmation** — per the setup instructions above; re-enable it in
  Supabase for production and add a "check your email" step to `RegisterScreen`.
- **Comment images aren't cleaned from storage when a whole post is deleted** —
  deleting a post removes the post's own images from storage, and the database rows
  for its comments/comment-images cascade-delete automatically. The comment *image
  files* themselves are left in storage, because per-user storage folder policies
  intentionally prevent one user (the post owner) from deleting another user's
  uploaded files. In production, handle this with a scheduled cleanup job or Edge
  Function using the Supabase **service role** key (never ship that key in the app).
- **No image compression/resizing beyond `image_picker`'s `imageQuality`** — for a
  production app, consider resizing client-side or using Supabase's image
  transformation options.
- **Comments aren't paginated** — a post's comments all load at once, which is fine
  for a simple forum but worth revisiting for posts with hundreds of comments.

## Troubleshooting

- **"Invalid API key" / network errors on launch** — double check
  `lib/config/supabase_config.dart` has your real project URL and anon key, not the
  placeholders.
- **Sign-up succeeds but you're not logged in** — "Confirm email" is still on in
  Supabase; turn it off (step 1.2), or check your inbox and confirm manually.
- **Images don't show / upload fails with a permission error** — make sure you ran
  the *entire* `schema.sql` (it creates the buckets and storage policies, not just
  the tables).
