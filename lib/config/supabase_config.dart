/// Fill these in with the values from your Supabase project:
/// Project Settings -> API -> Project URL / anon public key.
///
/// These are safe to ship in a client app — the anon key only grants
/// whatever access your Row Level Security policies allow (see
/// supabase/schema.sql).
class SupabaseConfig {
  static const String url = 'https://ukkmxejspjgcsvhsuklx.supabase.co';
  static const String anonKey = 'sb_publishable_YeSzHN0VcFHxBGt4lOy4Fg_yHXwV5q7';

  // Storage bucket names — must match supabase/schema.sql
  static const String avatarsBucket = 'avatars';
  static const String postImagesBucket = 'post-images';
  static const String commentImagesBucket = 'comment-images';
}
