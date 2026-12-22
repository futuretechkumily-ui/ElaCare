// Run: node --experimental-strip-types supabase/functions/import-auction/parse_test.ts
//  or: deno test supabase/functions/import-auction/parse_test.ts
import { isoDay, parseCardamom, parsePepper } from "./parse.ts";

function assert(cond: boolean, msg: string) {
  if (!cond) throw new Error("FAIL: " + msg);
}

const cardamomHtml = `
<table class="table"><thead><tr><th>Sno</th><th>Date of Auction</th><th>Auctioneer</th>
<th>No.of Lots</th><th>Total Qty Arrived (Kgs)</th><th>Qty Sold (Kgs)</th>
<th>MaxPrice (Rs./Kg)</th><th>MinPrice (Rs./Kg)</th><th>Avg.Price (Rs./Kg)</th></tr></thead>
<tbody>
<tr><td>1</td><td> 14-Dec-2026 </td><td>IDUKKI MAHILA CARDAMOM PRODUCER COMPANY LIMITED</td><td>153</td><td>34158.3</td><td>33295.5</td><td>3795.00</td><td>2310.00</td><td>2591.76</td></tr>
<tr><td>2</td><td>14-Dec-2026</td><td>RNS SPICES</td><td>248</td><td>71211.7</td><td>70370.3</td><td>3299.00</td><td>2409.00</td><td>2620.81</td></tr>
<tr><td>3</td><td>12-Dec-2026</td><td>The Kerala Cardamom Processing and Marketing Company Limited, Thekkady</td><td>286</td><td>101492.3</td><td>98645.1</td><td>3115.00</td><td>2274.00</td><td>2625.66</td></tr>
</tbody></table>`;

const pepperHtml = `
<table><tr><th>Date</th><th>Spice</th><th>Market Centre</th><th>State</th><th>Grade</th><th>Source</th><th>Min</th><th>Max</th><th>Avg</th></tr>
<tr><td>11-Dec-2026</td><td>Pepper</td><td>Cochin</td><td>KERALA</td><td>Garbled</td><td>IPSTA</td><td>-</td><td>-</td><td>766.00</td></tr>
<tr><td>11-Dec-2026</td><td>Pepper</td><td>Cochin</td><td>KERALA</td><td>Ungarbled</td><td>IPSTA</td><td>-</td><td>-</td><td>746.00</td></tr>
<tr><td>11-Dec-2026</td><td>Cardamom(Small)</td><td>Vandanmedu</td><td>KERALA</td><td>-</td><td>-</td><td>-</td><td>-</td><td>2600.00</td></tr>
</table>`;

assert(isoDay("4-Jan-2027") === "2027-01-04", "isoDay");
assert(isoDay("2026-12-14") === null, "isoDay rejects other formats");

const c = parseCardamom(cardamomHtml);
assert(c.length === 2, "two cardamom days");
const d14 = c.find((r) => r.day === "2026-12-14")!;
const expected = (2591.76 * 33295.5 + 2620.81 * 70370.3) / (33295.5 + 70370.3);
assert(Math.abs(d14.avg_price - expected) < 0.01, `weighted avg ${d14.avg_price} vs ${expected}`);
assert(d14.max_price === 3795, "max of maxes");
assert(d14.lots_sold === 401, "lots summed");
assert(d14.quantity_kg === 103665.8, "qty summed");
assert(d14.sessions!.length === 2, "two auctions kept");
assert(d14.sessions![1].auctioneer === "RNS SPICES" && d14.sessions![1].avg_price === 2620.81, "second auction");
assert(d14.sessions![0].min_price === 2310 && d14.sessions![0].arrived_kg === 34158.3, "session details");

const p = parsePepper(pepperHtml);
assert(p.length === 1, "one pepper row (ungarbled Cochin)");
assert(p[0].avg_price === 746 && p[0].day === "2026-12-11", "pepper values");
assert(p[0].max_price === null, "missing max stays null");

// Same table with merged cells: Date, Spice, Market Centre and State span
// several rows, so later rows start at Grade.
const pepperMerged = `
<table><tr><th>Date</th><th>Spice</th><th>Market Centre</th><th>State</th><th>Grade</th><th>Source</th><th colspan="3">Price(Rs./Kg)</th></tr>
<tr><th>Min</th><th>Max</th><th>Avg</th></tr>
<tr><td rowspan="3">21-Dec-2026</td><td rowspan="2">Pepper</td><td rowspan="3">Cochin</td><td rowspan="3">KERALA</td><td>Garbled</td><td>IPSTA</td><td>-</td><td>-</td><td>759.00</td></tr>
<tr><td>Ungarbled</td><td>IPSTA</td><td>-</td><td>-</td><td>739.00</td></tr>
<tr><td>Nutmeg</td><td>With Shell</td><td>Daily News Paper</td><td>-</td><td>-</td><td>280.00</td></tr>
</table>`;
const pm = parsePepper(pepperMerged);
assert(pm.length === 1 && pm[0].avg_price === 739 && pm[0].day === "2026-12-21", "merged-cell pepper row");

assert(parseCardamom("<html>maintenance</html>").length === 0, "empty page gives no rows");
console.log("parse tests passed");
