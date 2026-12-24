// Storage clean-up for delete-account. Kept apart from index.ts so it can be
// tested without Deno:
//   node --experimental-strip-types supabase/functions/delete-account/storage_test.ts

export interface ListedItem {
  name: string;
  id: string | null; // Supabase lists sub-folders with id null
}

export interface Bucket {
  list(
    path: string,
    options: { limit: number; offset: number },
  ): Promise<{ data: ListedItem[] | null; error: { message: string } | null }>;
  remove(paths: string[]): Promise<{ error: { message: string } | null }>;
}

/** Buckets whose files live under <uid>/... of the uploader. */
export const USER_FOLDER_BUCKETS = [
  "lot-photos",
  "case-photos",
  "support-files",
  "dryer-photos", // <uid>/<dryer id>/<file>
  "post-files",
  "history-photos",
];

/** Attendance selfies live under <store_staff id>/... instead. */
export const SELFIE_BUCKET = "staff-selfies";

const PAGE = 100;

/**
 * Deletes every file under `folder`, sub-folders included, and returns how
 * many files were removed. Throws on a storage error so the account is not
 * deleted while its files are still there.
 */
export async function removeFolder(
  bucket: Bucket,
  folder: string,
  depth = 0,
): Promise<number> {
  if (!folder || depth > 5) return 0;
  let removed = 0;
  // Always read the first page: removed files drop out of the listing.
  for (let round = 0; round < 500; round++) {
    const { data, error } = await bucket.list(folder, { limit: PAGE, offset: 0 });
    if (error) throw new Error(error.message);
    if (!data || data.length === 0) break;

    for (const dir of data.filter((i) => i.id === null)) {
      removed += await removeFolder(bucket, `${folder}/${dir.name}`, depth + 1);
    }
    const files = data.filter((i) => i.id !== null).map((i) => `${folder}/${i.name}`);
    if (files.length > 0) {
      const { error: removeError } = await bucket.remove(files);
      if (removeError) throw new Error(removeError.message);
      removed += files.length;
    }
    if (data.length < PAGE) break;
  }
  return removed;
}

/** Last 10 digits of an auth phone such as "919961144235". */
export function phone10(phone: string | null | undefined): string | null {
  const digits = (phone ?? "").replace(/\D/g, "");
  return digits.length >= 10 ? digits.slice(-10) : null;
}
