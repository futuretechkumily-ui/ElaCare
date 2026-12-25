// The test accounts of admin test mode (migration 0052): one per role.
// Phones +91 50000000xx: no Indian mobile number starts with 5, so no real
// person can ever sign in with them or get an SMS.

export const TEST_ROLES: { role: string; name: string; phone: string }[] = [
  { role: "planter", name: "Test Planter", phone: "915000000001" },
  { role: "store_owner", name: "Test Agri Store", phone: "915000000002" },
  { role: "buyer", name: "Test Dealer", phone: "915000000003" },
  { role: "b2b", name: "Test B2B Buyer", phone: "915000000004" },
  { role: "dryer", name: "Test Dryer", phone: "915000000005" },
  { role: "worker", name: "Test Employee", phone: "915000000006" },
  { role: "advisor", name: "Test Advisor", phone: "915000000007" },
  { role: "officer", name: "Test Officer", phone: "915000000008" },
];

/** Roles that still need a test account, given the roles that have one. */
export function missingRoles(have: string[]): typeof TEST_ROLES {
  const set = new Set(have);
  return TEST_ROLES.filter((r) => !set.has(r.role));
}
