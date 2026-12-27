// InkLeaf: delete account.
//
// Deletes the signed-in reader's account and everything that belongs to it:
// the files in Storage (books, voice notes, profile images), their books
// (which takes their marks, bookmarks, progress, voice notes, chats and
// reports with it, through "on delete cascade"), their profile, and finally
// the login itself. The app checks the reader's password before calling this.
//
// Deleting a login needs the service role key, which Supabase gives every Edge
// Function as a secret, so it never reaches the app.
//
//   supabase functions deploy delete-account
//
// It can be called again after a failure: every step skips what is already
// gone.
import { createClient } from "npm:@supabase/supabase-js@2";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL") ?? "";
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY") ?? "";

// Every bucket that keeps files in a folder named after the reader.
const BUCKETS = ["books", "voice-notes", "avatars", "covers"];

const PAGE = 100;

function reply(body: Record<string, unknown>, status = 200): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: { "Content-Type": "application/json" },
  });
}

// deno-lint-ignore no-explicit-any
type Admin = any;

/** The path of every file under [folder] in [bucket], however deep. */
async function listFiles(
  admin: Admin,
  bucket: string,
  folder: string,
): Promise<string[]> {
  const files: string[] = [];
  for (let offset = 0;; offset += PAGE) {
    const { data, error } = await admin.storage.from(bucket).list(folder, {
      limit: PAGE,
      offset,
    });
    if (error) {
      // A bucket that does not exist has nothing to remove.
      if (/not found/i.test(error.message ?? "")) return files;
      throw error;
    }
    if (!data || data.length === 0) break;
    for (const entry of data) {
      const path = `${folder}/${entry.name}`;
      // A folder has no id; a file does.
      if (entry.id === null) {
        files.push(...await listFiles(admin, bucket, path));
      } else {
        files.push(path);
      }
    }
    if (data.length < PAGE) break;
  }
  return files;
}

async function removeFolder(admin: Admin, bucket: string, userId: string) {
  const files = await listFiles(admin, bucket, userId);
  for (let i = 0; i < files.length; i += PAGE) {
    const { error } = await admin.storage.from(bucket).remove(
      files.slice(i, i + PAGE),
    );
    if (error) throw error;
  }
}

Deno.serve(async (req) => {
  if (req.method !== "POST") return reply({ error: "invalid" }, 405);
  if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
    console.error("SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY is not set");
    return reply({ error: "unavailable" }, 503);
  }

  const token = (req.headers.get("Authorization") ?? "").replace(
    /^Bearer\s+/i,
    "",
  );
  if (!token) return reply({ error: "not_signed_in" }, 401);

  const admin = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
    auth: { persistSession: false, autoRefreshToken: false },
  });

  // Who is asking comes from the login token, never from the request body, so
  // nobody can delete another reader's account.
  const { data: auth, error: authError } = await admin.auth.getUser(token);
  const user = auth?.user;
  if (authError || !user) return reply({ error: "not_signed_in" }, 401);
  const userId = user.id;

  try {
    // The admin owns the classics every reader sees, so that account is kept.
    const { data: profile } = await admin
      .from("profiles")
      .select("role")
      .eq("id", userId)
      .maybeSingle();
    if (profile?.role === "admin") {
      return reply({ error: "admin_cannot_delete" }, 403);
    }

    // 1. Files first: once the rows are gone nothing points to them.
    for (const bucket of BUCKETS) await removeFolder(admin, bucket, userId);

    // 2. Their books, and with them everything attached to a book.
    const books = await admin.from("books").delete().eq("owner_id", userId);
    if (books.error) throw books.error;

    // 3. Anything else that carries their id, in case a table was added
    //    without "on delete cascade". A table that is already empty (or does
    //    not exist) is fine.
    for (const [table, column] of [
      ["chat_threads", "user_id"],
      ["annotations", "user_id"],
      ["bookmarks", "user_id"],
      ["reading_progress", "user_id"],
      ["voice_notes", "user_id"],
      ["reports", "reporter_id"],
      ["user_settings", "user_id"],
      ["profiles", "id"],
    ]) {
      const { error } = await admin.from(table).delete().eq(column, userId);
      if (error) console.warn(`delete-account: ${table}:`, error.message);
    }

    // 4. The login.
    const { error: deleteError } = await admin.auth.admin.deleteUser(userId);
    if (deleteError && !/not found/i.test(deleteError.message ?? "")) {
      throw deleteError;
    }

    return reply({ deleted: true });
  } catch (error) {
    console.error("delete-account failed", error);
    return reply({ error: "delete_failed" }, 500);
  }
});
