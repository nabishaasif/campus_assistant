import { initializeTestEnvironment, assertSucceeds, assertFails } from '@firebase/rules-unit-testing';
import { readFileSync } from 'fs';
import { doc, setDoc, addDoc, updateDoc, deleteDoc, collection, serverTimestamp, Timestamp, getDoc } from 'firebase/firestore';

const env = await initializeTestEnvironment({
  projectId: 'demo-test',
  firestore: { rules: readFileSync('../../firestore.rules', 'utf8'), host: '127.0.0.1', port: 8080 },
});
await env.withSecurityRulesDisabled(async (ctx) => {
  const db = ctx.firestore();
  await setDoc(doc(db, 'users/admin1'), { role: 'admin', name: 'Admin' });
  await setDoc(doc(db, 'users/s1'), { role: 'student', name: 'Sara', studentId: 'FA22-BCS-001', departmentCode: 'CS' });
  await setDoc(doc(db, 'users/s2'), { role: 'student', name: 'Ali', studentId: 'FA22-BCS-002', departmentCode: 'CS' });
  await setDoc(doc(db, 'users/m1'), { role: 'newcafemanager', name: 'Mgr' });
  await setDoc(doc(db, 'menu_items/i1'), { name: 'Zinger', price: 380, preparationMinutes: 12, type: 'fast food' });
});
const admin = env.authenticatedContext('admin1').firestore();
const s1 = env.authenticatedContext('s1').firestore();
const s2 = env.authenticatedContext('s2').firestore();
const mgr = env.authenticatedContext('m1').firestore();
const anon = env.unauthenticatedContext().firestore();

let fail = 0;
async function t(name, p) {
  try { await p; console.log('ok   ', name); } catch (e) { fail++; console.log('FAIL ', name, String(e.message).split('\n')[0]); }
}
const base = { title: 'T', body: 'B', category: 'Academic', createdAt: serverTimestamp() };

// Notices
await t('admin official notice (seed style, legacy keys)', assertSucceeds(setDoc(doc(admin, 'notices/seed1'), { ...base, type: 'official', author: 'admin' })));
await t('admin pinned urgent event notice with venue', assertSucceeds(addDoc(collection(admin, 'notices'), { ...base, category: 'Urgent', type: 'official', author: 'admin', pinned: true, eventDate: Timestamp.fromDate(new Date()), venue: 'Hall', venueId: 'x' })));
await t('student post with authorUid', assertSucceeds(addDoc(collection(s1, 'notices'), { ...base, type: 'student', author: 'Sara', authorUid: 's1' })));
await t('student post without authorUid denied', assertFails(addDoc(collection(s1, 'notices'), { ...base, type: 'student', author: 'Sara' })));
await t('student cannot pin', assertFails(addDoc(collection(s1, 'notices'), { ...base, type: 'student', author: 'Sara', authorUid: 's1', pinned: true })));
await t('student cannot post Urgent', assertFails(addDoc(collection(s1, 'notices'), { ...base, category: 'Urgent', type: 'student', author: 'Sara', authorUid: 's1' })));
await t('student cannot impersonate authorUid', assertFails(addDoc(collection(s1, 'notices'), { ...base, type: 'student', author: 'Sara', authorUid: 's2' })));
await t('student cannot post official', assertFails(addDoc(collection(s1, 'notices'), { ...base, type: 'official', author: 'admin', authorUid: 's1' })));
await env.withSecurityRulesDisabled(async (c) => setDoc(doc(c.firestore(), 'notices/mine'), { ...{title:'T',body:'B',category:'General'}, type: 'student', author: 'Sara', authorUid: 's1', createdAt: Timestamp.now() }));
await t('admin can pin', assertSucceeds(updateDoc(doc(admin, 'notices/mine'), { pinned: true })));
await t('student cannot pin via update', assertFails(updateDoc(doc(s1, 'notices/mine'), { pinned: true })));
await t('admin cannot edit title', assertFails(updateDoc(doc(admin, 'notices/mine'), { title: 'x' })));
await t('other student cannot delete', assertFails(deleteDoc(doc(s2, 'notices/mine'))));
await t('owner can delete own post', assertSucceeds(deleteDoc(doc(s1, 'notices/mine'))));
await t('signed out cannot read notices', assertFails(getDoc(doc(anon, 'notices/seed1'))));
await t('signed in can read notices', assertSucceeds(getDoc(doc(s2, 'notices/seed1'))));

// Lost and found
const lf = { kind: 'lost', title: 'Wallet', description: 'black', location: 'Library', ownerUid: 's1', ownerName: 'Sara', status: 'open', createdAt: serverTimestamp() };
await t('student reports lost item', assertSucceeds(setDoc(doc(s1, 'lost_found/a'), { ...lf, venueId: 'x', contact: '0300' })));
await t('cannot post as another uid', assertFails(setDoc(doc(s1, 'lost_found/b'), { ...lf, ownerUid: 's2' })));
await t('admin cannot create (students only)', assertFails(setDoc(doc(admin, 'lost_found/c'), { ...lf, ownerUid: 'admin1' })));
await t('owner resolves', assertSucceeds(updateDoc(doc(s1, 'lost_found/a'), { status: 'resolved' })));
await t('other student cannot resolve', assertFails(updateDoc(doc(s2, 'lost_found/a'), { status: 'open' })));
await t('owner cannot edit title', assertFails(updateDoc(doc(s1, 'lost_found/a'), { title: 'x' })));
await t('admin deletes', assertSucceeds(deleteDoc(doc(admin, 'lost_found/a'))));
await t('report with a photo', assertSucceeds(setDoc(doc(s1, 'lost_found/p1'), { ...lf, imageBase64: 'A'.repeat(270000) })));
await t('report without a photo still works', assertSucceeds(setDoc(doc(s1, 'lost_found/p2'), lf)));
await t('photo over 300000 chars denied', assertFails(setDoc(doc(s1, 'lost_found/p3'), { ...lf, imageBase64: 'A'.repeat(300001) })));
await t('photo must be text', assertFails(setDoc(doc(s1, 'lost_found/p4'), { ...lf, imageBase64: 5 })));
await t('owner cannot add a photo later', assertFails(updateDoc(doc(s1, 'lost_found/p2'), { imageBase64: 'AAAA' })));

// Menu pictures
const menu = { name: 'Tea', price: 80, preparationMinutes: 3, type: 'beverage' };
await t('manager adds item with picture', assertSucceeds(setDoc(doc(mgr, 'menu_items/pic1'), { ...menu, imageKey: 'chai', imageUrl: 'https://example.com/tea.jpg' })));
await t('manager adds item without picture', assertSucceeds(setDoc(doc(mgr, 'menu_items/pic2'), menu)));
await t('http (not https) link denied', assertFails(setDoc(doc(mgr, 'menu_items/pic3'), { ...menu, imageUrl: 'http://example.com/tea.jpg' })));
await t('manager changes picture', assertSucceeds(updateDoc(doc(mgr, 'menu_items/pic2'), { imageKey: 'coffee' })));
await t('student cannot change picture', assertFails(updateDoc(doc(s1, 'menu_items/pic2'), { imageKey: 'water' })));
await t('admin seeds item with picture', assertSucceeds(setDoc(doc(admin, 'old_cafe_menu_items/seed_x'), { ...menu, imageKey: 'chai' })));

// Pins
const pin = { ownerUid: 's1', ownerName: 'Sara', title: 'Study spot', note: 'quiet', category: 'study', x: 10, y: 20, isPublic: true, createdAt: serverTimestamp() };
await t('student adds pin', assertSucceeds(setDoc(doc(s1, 'pins/p1'), pin)));
await t('student cannot add pin as other', assertFails(setDoc(doc(s1, 'pins/p2'), { ...pin, ownerUid: 's2' })));
await t('other student can read public pin', assertSucceeds(getDoc(doc(s2, 'pins/p1'))));
await t('other cannot delete pin', assertFails(deleteDoc(doc(s2, 'pins/p1'))));

// Reviews
const rv = { cafe: 'new', orderGroupId: 'g1', studentUid: 's1', studentName: 'Sara', stars: 5, comment: 'good', createdAt: serverTimestamp() };
await t('student reviews', assertSucceeds(setDoc(doc(s1, 'reviews/g1'), rv)));
await t('review id must match order group', assertFails(setDoc(doc(s1, 'reviews/zz'), rv)));
await t('stars out of range', assertFails(setDoc(doc(s1, 'reviews/g2'), { ...rv, orderGroupId: 'g2', stars: 6 })));

// Orders
const gid = 'abcdefghijklmnopqrst';
const order = { menuItemId: 'i1', itemName: 'Zinger', price: 380, quantity: 1, token: 'ABCDE', orderGroupId: gid, studentUid: 's1', studentId: 'FA22-BCS-001', customerName: 'Sara', note: '', preparationMinutes: 12, createdAt: serverTimestamp(), expiresAt: Timestamp.fromMillis(Date.now() + 5 * 60000), status: 'placed', statusUpdatedAt: serverTimestamp() };
await t('student places order with status', assertSucceeds(setDoc(doc(s1, 'orders/o1'), order)));
await t('student cannot place order as ready', assertFails(setDoc(doc(s1, 'orders/o2'), { ...order, status: 'ready' })));
await t('manager advances status', assertSucceeds(updateDoc(doc(mgr, 'orders/o1'), { status: 'preparing', statusUpdatedAt: serverTimestamp() })));
await t('manager cannot edit price', assertFails(updateDoc(doc(mgr, 'orders/o1'), { price: 1 })));
await t('student cannot advance status', assertFails(updateDoc(doc(s1, 'orders/o1'), { status: 'ready', statusUpdatedAt: serverTimestamp() })));

// Rooms
await t('admin writes rooms', assertSucceeds(setDoc(doc(admin, 'rooms/r1'), { name: 'A1' })));
await t('student cannot write rooms', assertFails(setDoc(doc(s1, 'rooms/r2'), { name: 'A1' })));

// Room bookings: admin only
const bk = { roomId: 'new_block__G12', buildingId: 'new_block', dateKey: '2026-12-14', startMinute: 600, endMinute: 660, purpose: 'Society meeting', createdBy: 'admin1', createdByName: 'Admin', status: 'active', createdAt: serverTimestamp() };
await t('admin books a room', assertSucceeds(setDoc(doc(admin, 'room_bookings/b1'), bk)));
await t('student cannot book', assertFails(setDoc(doc(s1, 'room_bookings/b2'), { ...bk, createdBy: 's1' })));
await t('cafe manager cannot book', assertFails(setDoc(doc(mgr, 'room_bookings/b3'), { ...bk, createdBy: 'm1' })));
await t('signed-out cannot book', assertFails(setDoc(doc(anon, 'room_bookings/b4'), bk)));
await t('admin cannot book as another uid', assertFails(setDoc(doc(admin, 'room_bookings/b5'), { ...bk, createdBy: 's1' })));
await t('end before start denied', assertFails(setDoc(doc(admin, 'room_bookings/b6'), { ...bk, startMinute: 700, endMinute: 650 })));
await t('outside campus hours denied', assertFails(setDoc(doc(admin, 'room_bookings/b7'), { ...bk, startMinute: 1000, endMinute: 1100 })));
await t('empty purpose denied', assertFails(setDoc(doc(admin, 'room_bookings/b8'), { ...bk, purpose: '' })));
await t('bad date key denied', assertFails(setDoc(doc(admin, 'room_bookings/b9'), { ...bk, dateKey: '14-12-2026' })));
await t('room must belong to the building', assertFails(setDoc(doc(admin, 'room_bookings/b10'), { ...bk, roomId: 'other__G12' })));
await t('cannot create as cancelled', assertFails(setDoc(doc(admin, 'room_bookings/b11'), { ...bk, status: 'cancelled' })));
await t('student can read bookings', assertSucceeds(getDoc(doc(s1, 'room_bookings/b1'))));
await t('signed-out cannot read bookings', assertFails(getDoc(doc(anon, 'room_bookings/b1'))));
await t('student cannot cancel', assertFails(updateDoc(doc(s1, 'room_bookings/b1'), { status: 'cancelled', cancelledBy: 's1', cancelledAt: serverTimestamp() })));
await t('admin cannot change the time', assertFails(updateDoc(doc(admin, 'room_bookings/b1'), { startMinute: 540 })));
await t('admin cancels', assertSucceeds(updateDoc(doc(admin, 'room_bookings/b1'), { status: 'cancelled', cancelledBy: 'admin1', cancelledAt: serverTimestamp() })));
await t('nobody deletes a booking', assertFails(deleteDoc(doc(admin, 'room_bookings/b1'))));

console.log(fail === 0 ? 'ALL RULE TESTS PASSED' : fail + ' FAILED');
await env.cleanup();
process.exit(fail ? 1 : 0);
