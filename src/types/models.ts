import lostMacbookImg from '../assets/images/lost_macbook_pro_1791261875634.jpg';
import foundWalletImg from '../assets/images/found_leather_wallet_1791261889428.jpg';
import lostBottleImg from '../assets/images/lost_hydroflask_bottle_1791261902147.jpg';
import foundKeysImg from '../assets/images/found_car_keys_1791261913360.jpg';
import lostNotesImg from '../assets/images/lost_organic_chem_notes_1791261924542.jpg';

export type ItemType = 'lost' | 'found';

export type ItemCategory =
  | 'Electronics'
  | 'Wallets/IDs'
  | 'Books/Notes'
  | 'Clothing'
  | 'Keys'
  | 'Others';

export type ItemStatus = 'lost' | 'found' | 'claimed' | 'returned';

export const ITEM_CATEGORIES: ItemCategory[] = [
  'Electronics',
  'Wallets/IDs',
  'Books/Notes',
  'Clothing',
  'Keys',
  'Others',
];

export const ITEM_STATUS_FLOW: ItemStatus[] = [
  'lost',
  'found',
  'claimed',
  'returned',
];

export interface UserProfile {
  uid: string;
  fullName: string;
  email: string;
  studentOrStaffId: string;
  department: string;
  photoUrl: string;
  createdAt: string;
}

export interface ItemReport {
  id: string;
  title: string;
  description: string;
  type: ItemType;
  category: ItemCategory;
  location: string;
  dateLostOrFound: string;
  imageUrl: string;
  contactInfo: string;
  reportedByUserId: string;
  reporterName: string;
  status: ItemStatus;
  createdAt: string;
  updatedAt: string;
}

export const CAMPUS_LOCATIONS_SUGGESTIONS = [
  'Green Library · 2nd Floor West Reading Room',
  'Tresidder Student Union · Main Dining Commons',
  'Gates Computer Science Building · Room 104',
  'Arrillaga Family Recreation Center · Gymnasium',
  'Huang Engineering Center · Basement Atrium',
  'Main Quad · Memorial Court Benches',
];

export const INITIAL_DEMO_USERS: UserProfile[] = [
  {
    uid: 'usr_maya_lin_01',
    fullName: 'Maya Lin',
    email: 'maya.lin@university.edu',
    studentOrStaffId: 'SID-204981',
    department: 'Computer Science & Engineering',
    photoUrl: '',
    createdAt: '2026-09-01T09:00:00.000Z',
  },
  {
    uid: 'usr_marcus_vance_02',
    fullName: 'Prof. Marcus Vance',
    email: 'mvance@university.edu',
    studentOrStaffId: 'FAC-10982',
    department: 'Department of Chemistry',
    photoUrl: '',
    createdAt: '2026-08-20T14:30:00.000Z',
  },
  {
    uid: 'usr_elena_rodriguez_03',
    fullName: 'Elena Rodriguez',
    email: 'elena.r@university.edu',
    studentOrStaffId: 'SID-208415',
    department: 'Mechanical Engineering',
    photoUrl: '',
    createdAt: '2026-09-10T11:15:00.000Z',
  },
];

export const INITIAL_CAMPUS_ITEMS: ItemReport[] = [
  {
    id: 'itm_macbook_pro_101',
    title: 'Space Black MacBook Pro 14" (M3 Pro)',
    description:
      'Left on the long oak table near the north windows of Green Library 2nd Floor. Has a small matte silver university robotics decal on the bottom-right corner of the lid and a braided USB-C MagSafe cable in the sleeve.',
    type: 'lost',
    category: 'Electronics',
    location: 'Green Library · 2nd Floor West Reading Room',
    dateLostOrFound: '2026-10-05T14:20:00.000Z',
    imageUrl: lostMacbookImg,
    contactInfo: 'maya.lin@university.edu',
    reportedByUserId: 'usr_maya_lin_01',
    reporterName: 'Maya Lin',
    status: 'lost',
    createdAt: '2026-10-05T15:05:00.000Z',
    updatedAt: '2026-10-05T15:05:00.000Z',
  },
  {
    id: 'itm_leather_wallet_102',
    title: 'Saddle Brown Leather Bifold Wallet with Campus ID',
    description:
      'Found on the concrete courtyard bench outside Tresidder Union near the coffee cart. Contains a university student ID card (initials J.D.) and transit pass. Currently secured at the Tresidder Information Desk.',
    type: 'found',
    category: 'Wallets/IDs',
    location: 'Tresidder Student Union · Courtyard Bench',
    dateLostOrFound: '2026-10-05T11:45:00.000Z',
    imageUrl: foundWalletImg,
    contactInfo: 'elena.r@university.edu',
    reportedByUserId: 'usr_elena_rodriguez_03',
    reporterName: 'Elena Rodriguez',
    status: 'found',
    createdAt: '2026-10-05T12:10:00.000Z',
    updatedAt: '2026-10-05T12:10:00.000Z',
  },
  {
    id: 'itm_car_keys_103',
    title: 'Key Fob & Two Brass Dorm Keys on Navy Lanyard',
    description:
      'Found next to the check-in desk at Huang Engineering Center basement atrium. Keyring includes a matte black proximity fob, two brass dorm keys stamped "B-14", and a woven navy campus lanyard.',
    type: 'found',
    category: 'Keys',
    location: 'Huang Engineering Center · Basement Atrium',
    dateLostOrFound: '2026-10-04T17:30:00.000Z',
    imageUrl: foundKeysImg,
    contactInfo: 'mvance@university.edu',
    reportedByUserId: 'usr_marcus_vance_02',
    reporterName: 'Prof. Marcus Vance',
    status: 'claimed',
    createdAt: '2026-10-04T18:00:00.000Z',
    updatedAt: '2026-10-05T09:30:00.000Z',
  },
  {
    id: 'itm_chem_notes_104',
    title: 'CHEM 131 Lab Notebook & TI-84 Plus CE Calculator',
    description:
      'Dark blue hardcover laboratory notebook containing 6 weeks of organic synthesis titration logs, paired with a matte black TI-84 Plus CE graphing calculator. Left in Lecture Hall 200 after the 10:30 AM session.',
    type: 'lost',
    category: 'Books/Notes',
    location: 'Sapp Center for Science Teaching · Lecture Hall 200',
    dateLostOrFound: '2026-10-04T11:30:00.000Z',
    imageUrl: lostNotesImg,
    contactInfo: 'maya.lin@university.edu',
    reportedByUserId: 'usr_maya_lin_01',
    reporterName: 'Maya Lin',
    status: 'lost',
    createdAt: '2026-10-04T12:15:00.000Z',
    updatedAt: '2026-10-04T12:15:00.000Z',
  },
  {
    id: 'itm_hydroflask_105',
    title: '32oz Sage Green Insulated Water Bottle',
    description:
      'Matte sage green stainless steel water bottle with a black sport straw lid. Left on the wooden bleachers by Court 2 during intramural volleyball practice. Owner identified and item returned.',
    type: 'lost',
    category: 'Others',
    location: 'Arrillaga Family Recreation Center · Gymnasium Court 2',
    dateLostOrFound: '2026-10-02T19:00:00.000Z',
    imageUrl: lostBottleImg,
    contactInfo: 'elena.r@university.edu',
    reportedByUserId: 'usr_elena_rodriguez_03',
    reporterName: 'Elena Rodriguez',
    status: 'returned',
    createdAt: '2026-10-02T19:45:00.000Z',
    updatedAt: '2026-10-03T14:20:00.000Z',
  },
];
