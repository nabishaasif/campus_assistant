import '../models/cafe_location.dart';

// Sample data for demos and testing. Uploaded by SeedUploader (admin only).
// Every value satisfies firestore.rules, so the upload works as written.

class SeedMenuItem {
  const SeedMenuItem(
    this.id,
    this.name,
    this.price,
    this.minutes,
    this.type, {
    this.imageKey,
  });

  /// Stable document id, so loading the sample data twice never duplicates.
  final String id;
  final String name;
  final int price;
  final int minutes;

  /// One of CanteenMenuItem.types: 'fast food', 'desi', 'beverage'.
  final String type;

  /// Built-in picture (a FoodArt key). When null, the uploader stores the
  /// picture FoodArt guesses from the name, so every seeded item has one.
  final String? imageKey;
}

class SeedNotice {
  const SeedNotice(
    this.id,
    this.title,
    this.body,
    this.category, {
    this.pinned = false,
    this.venue,
    this.venueId,
    this.eventInDays,
  });

  final String id;
  final String title;
  final String body;
  final String category;
  final bool pinned;

  /// For events: where it happens, the map building id, and how many days
  /// from the day the sample data is loaded.
  final String? venue;
  final String? venueId;
  final int? eventInDays;
}

/// Menu items for each cafe (prices in Rs, preparation time in minutes).
const Map<CafeLocation, List<SeedMenuItem>> kSeedMenus = {
  CafeLocation.newCafe: [
    SeedMenuItem('seed_new_zinger', 'Zinger Burger', 380, 12, 'fast food'),
    SeedMenuItem(
      'seed_new_club',
      'Chicken Club Sandwich',
      320,
      10,
      'fast food',
    ),
    SeedMenuItem('seed_new_fries', 'Loaded Fries', 220, 8, 'fast food'),
    SeedMenuItem('seed_new_shawarma', 'Chicken Shawarma', 250, 10, 'fast food'),
    SeedMenuItem('seed_new_pizza', 'Pizza Slice', 180, 6, 'fast food'),
    SeedMenuItem(
      'seed_new_nuggets',
      'Chicken Nuggets (6 pcs)',
      260,
      9,
      'fast food',
    ),
    SeedMenuItem('seed_new_biryani', 'Chicken Biryani', 280, 10, 'desi'),
    SeedMenuItem('seed_new_pulao', 'Chicken Pulao', 250, 10, 'desi'),
    SeedMenuItem('seed_new_coffee', 'Cold Coffee', 250, 5, 'beverage'),
    SeedMenuItem('seed_new_margarita', 'Mint Margarita', 180, 4, 'beverage'),
    SeedMenuItem('seed_new_lime', 'Fresh Lime', 120, 3, 'beverage'),
    SeedMenuItem('seed_new_cola', 'Soft Drink (345 ml)', 90, 1, 'beverage'),
  ],
  CafeLocation.oldCafe: [
    SeedMenuItem('seed_old_samosa', 'Samosa (2 pcs)', 60, 3, 'fast food'),
    SeedMenuItem('seed_old_pakora', 'Pakora Plate', 120, 8, 'fast food'),
    SeedMenuItem(
      'seed_old_roll',
      'Paratha Roll',
      180,
      8,
      'fast food',
      imageKey: 'roll',
    ),
    SeedMenuItem('seed_old_bunkabab', 'Bun Kabab', 130, 7, 'fast food'),
    SeedMenuItem('seed_old_fries', 'French Fries', 150, 6, 'fast food'),
    SeedMenuItem('seed_old_chaat', 'Chana Chaat', 100, 4, 'desi'),
    SeedMenuItem('seed_old_dahibhalla', 'Dahi Bhalla', 130, 4, 'desi'),
    SeedMenuItem('seed_old_chai', 'Doodh Patti Chai', 80, 4, 'beverage'),
    SeedMenuItem('seed_old_greentea', 'Green Tea', 70, 3, 'beverage'),
    SeedMenuItem('seed_old_juice', 'Mango Juice', 140, 2, 'beverage'),
    SeedMenuItem('seed_old_water', 'Mineral Water', 60, 1, 'beverage'),
  ],
  CafeLocation.desiCafe: [
    SeedMenuItem('seed_desi_daal', 'Daal Chawal', 180, 8, 'desi'),
    SeedMenuItem('seed_desi_aloo', 'Aloo Paratha with Chai', 140, 8, 'desi'),
    SeedMenuItem('seed_desi_biryani', 'Chicken Biryani', 260, 10, 'desi'),
    SeedMenuItem(
      'seed_desi_nihari',
      'Beef Nihari with Naan',
      380,
      12,
      'desi',
      imageKey: 'curry',
    ),
    SeedMenuItem('seed_desi_halwa', 'Halwa Puri', 220, 10, 'desi'),
    SeedMenuItem(
      'seed_desi_karahi',
      'Chicken Karahi (single)',
      420,
      15,
      'desi',
    ),
    SeedMenuItem('seed_desi_chapli', 'Chapli Kabab Roll', 200, 9, 'fast food'),
    SeedMenuItem('seed_desi_lassi', 'Sweet Lassi', 120, 3, 'beverage'),
    SeedMenuItem('seed_desi_chai', 'Kashmiri Chai', 100, 5, 'beverage'),
    SeedMenuItem('seed_desi_rooafza', 'Rooh Afza Sharbat', 90, 2, 'beverage'),
  ],
};

/// Official notices across categories. Categories 'Examination Dept',
/// 'Administration', 'Library', 'CS Society' and 'Sports' already have
/// their own badge colour on the Notices screen.
const List<SeedNotice> kSeedNotices = [
  SeedNotice(
    'seed_notice_midterm',
    'Mid-term examination schedule released',
    'The mid-term schedule for all departments is now available. Check your '
        'timetable and report any clash to the Examination Department by Friday.',
    'Academic',
    pinned: true,
  ),
  SeedNotice(
    'seed_notice_fee',
    'Fee submission deadline extended',
    'The last date to submit semester fee without a late charge has been '
        'extended by one week. Vouchers are available from the accounts office.',
    'General',
  ),
  SeedNotice(
    'seed_notice_library',
    'Library open until 8 PM during exams',
    'The central library will stay open until 8 PM on weekdays during the '
        'examination period. Please carry your university card.',
    'Academic',
  ),
  SeedNotice(
    'seed_notice_hackathon',
    'CS Society hackathon registration open',
    'Form teams of three and register for the 24-hour campus hackathon. '
        'Prizes for the top three teams. Registration closes next Wednesday.',
    'Event',
    venue: 'EE Labs & Auditorium',
    venueId: 'ee_labs_auditorium',
    eventInDays: 5,
  ),
  SeedNotice(
    'seed_notice_cricket',
    'Inter-department cricket trials',
    'Trials for the university cricket team will be held at the cricket ground '
        'on Saturday at 3 PM. Bring your own kit.',
    'Sports',
  ),
  SeedNotice(
    'seed_notice_bus',
    'Bus schedule change for Friday',
    'Due to the Friday prayer break, the afternoon buses leave at 1:30 PM '
        'instead of 1:00 PM from the bus stop near the main gate.',
    'General',
  ),
];
