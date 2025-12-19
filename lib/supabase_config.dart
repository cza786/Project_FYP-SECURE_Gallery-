/// Supabase Configuration
/// Contains Supabase project credentials and initialization
class SupabaseConfig {
  // Supabase Project URL
  static const String supabaseUrl = 'https://uicxnyibadvwfbenamqm.supabase.co';
  
  // Supabase Anonymous Key (Public Key)
  static const String supabaseAnonKey = 'sb_publishable_defr86-KAb24nwLsPoTQOg_fbREO8Ly';
  
  // Storage bucket name for vault files
  static const String vaultBucketName = 'vault-files';
  
  // Database table names
  static const String userProfilesTable = 'user_profiles';
  static const String vaultFilesTable = 'vault_files';
}
