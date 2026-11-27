'use strict';
/**
 * Known defect test: Gate accepts original while .procesando marker exists (BV-F-003).
 *
 * Current behavior: The gate rejects the marker file itself (reason MARKER) but does NOT
 * reject the original file whose marker exists. This means the marker is NOT a concurrency
 * guard - the original file will be processed again while the marker from a previous run
 * still exists.
 *
 * This test documents the current behavior. When BV-F-003 is fixed, flip the expected
 * result for the original file from ACCEPT to REJECT with reason ORPHAN_MARKER (or similar).
 */

const { evaluate, parseListing } = require('../../n8n/gate/gate.js');

const NOW = 1_800_000_000;

function makeListing(files) {
  return files
    .map(f => `${f.name}\t${f.size}\t${NOW - f.age}.0\t${NOW - f.age}.0`)
    .join('\n') + '\n';
}

console.log('=== BV-F-003 Known Defect Test: Marker does not guard original ===\n');

// Scenario: original file and its .procesando marker both present
const listing = makeListing([
  { name: 'valid_report.pdf', size: 220, age: 3600 },
  { name: 'valid_report.pdf.procesando', size: 0, age: 3600 },
]);

const { accepted, rejected } = evaluate(parseListing(listing), NOW);

const acceptedNames = accepted.map(f => f.name).sort();
const rejectedNames = rejected.map(r => `${r.name} (${r.reason})`).sort();

console.log('Input files:');
console.log('  valid_report.pdf (age 3600s, size 220)');
console.log('  valid_report.pdf.procesando (age 3600s, size 0)');
console.log('');

console.log('Gate output:');
console.log(`  Accepted: ${acceptedNames.length > 0 ? acceptedNames.join(', ') : '(none)'}`);
console.log(`  Rejected: ${rejectedNames.length > 0 ? rejectedNames.join(', ') : '(none)'}`);
console.log('');

console.log('Expected current behavior (defect):');
console.log('  valid_report.pdf -> ACCEPT (no guard against existing marker)');
console.log('  valid_report.pdf.procesando -> REJECT (MARKER)');
console.log('');

console.log('Expected fixed behavior (after BV-F-003 resolution):');
console.log('  valid_report.pdf -> REJECT (ORPHAN_MARKER or similar)');
console.log('  valid_report.pdf.procesando -> REJECT (MARKER)');
console.log('');

// Verify current behavior
const markerRejected = rejected.some(r => r.name === 'valid_report.pdf.procesando' && r.reason === 'MARKER');
const originalAccepted = accepted.some(f => f.name === 'valid_report.pdf');

if (markerRejected && originalAccepted) {
  console.log('RESULT: Current defective behavior CONFIRMED');
  console.log('  - Marker file is rejected (MARKER)');
  console.log('  - Original file is ACCEPTED despite marker existing');
  console.log('  - This is the documented defect BV-F-003');
  process.exit(0);
} else {
  console.log('RESULT: Behavior differs from documented defect');
  if (!markerRejected) {
    console.log('  - Marker file was NOT rejected as MARKER');
  }
  if (!originalAccepted) {
    console.log('  - Original file was NOT accepted (may be fixed!)');
  }
  process.exit(1);
}