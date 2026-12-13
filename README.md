# campus_assistant

A new Flutter project.

## Getting Started

This project is a starting point for a Flutter application.

A few resources to get you started if this is your first Flutter project:

- [Learn Flutter](https://docs.flutter.dev/get-started/learn-flutter)
- [Write your first Flutter app](https://docs.flutter.dev/get-started/codelab)
- [Flutter learning resources](https://docs.flutter.dev/reference/learning-resources)

For help getting started with Flutter development, view the
[online documentation](https://docs.flutter.dev/), which offers tutorials,
samples, guidance on mobile development, and a full API reference.

## What the app does

- **Home**: greeting, urgent notice banner, next class, active canteen order,
  quick actions, latest notices and which cafes are open.
- **Map**: search, building room availability, public and private pins.
- **Rooms**: live room status (free, starting soon, in class, booked) from the
  weekly class schedule and admin bookings, plus a "free rooms right now" list.
  Students only look; **only admins book** (Admin home: Book a Room, Manage
  Bookings). Enforced in `BookingService` and in `firestore.rules`.
- **Canteen**: menus with sold-out flags, order status (placed, preparing,
  ready, collected), pickup token with QR code, order history, star reviews.
- **Notices**: categories, search, pinned and urgent notices, events with a
  "show on map" button, student announcements.
- **Lost & Found**: report, search and resolve lost or found items.
- **Profile**: details, activity counts, settings, sign out.
- **Sign in / sign up**: friendly error messages, forgot password, password
  strength meter, registration number check.

## First run checklist

1. `flutter pub get` (adds `qr_flutter`).
2. Deploy the rules: `firebase deploy --only firestore:rules`.
3. Sign in as an admin and press **Load Sample Data** on the admin home screen
   once. It adds menus, notices, rooms and the weekly class schedule. Until
   rooms are loaded the app uses a built-in sample schedule.
4. `flutter analyze` and `flutter test` should both pass.

Optional: `tool/rules_test/` has tests that run `firestore.rules` against the
Firebase emulator (see the README in that folder).

## Firestore data model

Also used: `notices`, `rooms`, `class_sessions`, `pins`, `pin_reports`,
`reviews`, `lost_found`, and the cafe order collections (with a `status`).
See `firestore.rules` for the exact fields.

The app expects these documents:

- `departments/{departmentCode}`: `code`, `name`
- `courses/{courseCode}`: `code`, `name`, numeric `credits`, and `availableFor`
  (a list of department codes)
- `users/{uid}`: role is `student`, `admin`, `newcafemanager`,
  `oldcafemanager`, or `desicafemanager`; student profiles also store
  `departmentCode`
- `student_courses/{uid}_{courseCode}`: `studentUid`, `courseCode`, and
  `createdAt`
- `menu_items/{autoId}`, `old_cafe_menu_items/{autoId}`, and
  `desi_cafe_menu_items/{autoId}`: `name`, numeric `price`,
  `preparationMinutes`, and `type` (`fast food`, `desi`, or `beverage`)
- `canteen_complaints/{autoId}`: `studentUid`, `studentId`, `complaint`, and
  `createdAt`
- `orders/{autoId}`, `old_cafe_orders/{autoId}`, and
  `desi_cafe_orders/{autoId}`: one document per order line, with `menuItemId`,
  `itemName`, `price`, `quantity`, `token`, `orderGroupId`, `studentUid`,
  `studentId`, `customerName`, `note`, `preparationMinutes`, `createdAt`, and
  `expiresAt`
- `notices/{autoId}`: `title`, `body`, `category`, `type` (`official` or
  `student`), `author`, and `createdAt`

Use uppercase department and course codes for document IDs and relationship
fields. Department documents are readable before sign-in so new students can
choose a department. Only admins can write departments and courses; students
can read and manage only their own eligible course registrations.
The current schema has no lecture times, rooms, or instructors, so course
screens show registered course details rather than fabricated timetable data.
Student timetable entries (day, course name, instructor, start time, and end
time) are stored on the device with local preferences and are not written to
Firestore.
Canteen menu items are maintained by admins and the matching cafe manager.
Each cafe has its own menu and orders collection. A cafe manager sees only that
cafe's orders; completing a bill removes all its order-line documents so the
student's live token list updates immediately. Student complaints are attributed
to the student's profile ID. Orders are attributed to the same profile and
their `expiresAt` field is set using the menu item's preparation time.
Students can publish announcements while admins can publish official notices
and remove student announcements.

To automatically remove expired order documents, enable Firestore Time-to-live
(TTL) for each cafe order collection (`orders`, `old_cafe_orders`, and
`desi_cafe_orders`) using the `expiresAt` field in the Firebase console.
Firestore TTL deletion is asynchronous and may occur after the expiry time
rather than exactly at that moment.

Deploy the included Firestore rules after confirming the data model:

```shell
firebase deploy --only firestore:rules
```

Student accounts receive the `student` role during signup. Assign cafe manager
roles (`newcafemanager`, `oldcafemanager`, or `desicafemanager`) or promote an
administrator by setting `users/{uid}.role` in the Firebase console.

Profile settings save the selected semester to Firestore. Profile photos are
kept locally on the device and are not uploaded to Firebase.
