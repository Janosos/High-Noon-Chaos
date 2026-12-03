import { createBrowserClient } from '@supabase/ssr';
import { createClient } from '@supabase/supabase-js';

export function createSupabaseBrowserClient(explicitConfig = {}) {
  const env = typeof process !== 'undefined' && process.env ? process.env : {};
  const supabaseUrl =
    explicitConfig.supabaseUrl ||
    env.NEXT_PUBLIC_SUPABASE_URL ||
    env.SUPABASE_URL ||
    '';
  const supabaseAnonKey =
    explicitConfig.supabaseAnonKey ||
    env.NEXT_PUBLIC_SUPABASE_ANON_KEY ||
    env.SUPABASE_ANON_KEY ||
    env.NEXT_PUBLIC_SUPABASE_PUBLISHABLE_KEY ||
    env.SUPABASE_PUBLISHABLE_KEY ||
    '';

  if (!supabaseUrl || !supabaseAnonKey) {
    const err = new Error('HNC-CFG-001');
    err.code = 'HNC-CFG-001';
    throw err;
  }

  if (typeof window !== 'undefined') {
    return createBrowserClient(supabaseUrl, supabaseAnonKey);
  }

  return createClient(supabaseUrl, supabaseAnonKey);
}
