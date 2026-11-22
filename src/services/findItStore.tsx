import React, { createContext, useContext, useState, useEffect, useMemo } from 'react';
import {
  UserProfile,
  ItemReport,
  ItemType,
  ItemCategory,
  ItemStatus,
  INITIAL_DEMO_USERS,
  INITIAL_CAMPUS_ITEMS,
} from '../types/models';

const STORAGE_KEYS = {
  USERS: 'findit_campus_users_v1',
  CURRENT_USER: 'findit_current_user_v1',
  ITEMS: 'findit_campus_items_v1',
  THEME: 'findit_theme_mode_v1',
};

export function isValidCampusEmail(email: string): boolean {
  const trimmed = email.trim().toLowerCase();
  const regex = /^[a-z0-9._%+-]+@[a-z0-9.-]+\.(edu|ac\.[a-z]{2,3}|edu\.[a-z]{2,3})$/;
  return regex.test(trimmed);
}

interface CreateItemPayload {
  title: string;
  description: string;
  type: ItemType;
  category: ItemCategory;
  location: string;
  dateLostOrFound: string;
  imageUrl: string;
  contactInfo: string;
}

interface UpdateItemPayload extends CreateItemPayload {
  id: string;
  status: ItemStatus;
}

interface RegisterPayload {
  fullName: string;
  email: string;
  password: string;
  studentOrStaffId: string;
  department: string;
}

interface FindItContextValue {
  currentUser: UserProfile | null;
  users: UserProfile[];
  items: ItemReport[];
  myReports: ItemReport[];
  isDarkMode: boolean;
  toggleDarkMode: () => void;
  signIn: (email: string, password: string) => Promise<void>;
  signInAsDemoUser: (user: UserProfile) => void;
  register: (payload: RegisterPayload) => Promise<void>;
  signOut: () => void;
  updateProfile: (updates: Partial<Pick<UserProfile, 'fullName' | 'studentOrStaffId' | 'department'>>) => void;
  createItem: (payload: CreateItemPayload) => ItemReport;
  updateItem: (payload: UpdateItemPayload) => void;
  updateItemStatus: (itemId: string, newStatus: ItemStatus) => void;
  deleteItem: (itemId: string) => void;
  uploadImageFile: (file: File) => Promise<string>;
  resetDemoData: () => void;
}

const FindItContext = createContext<FindItContextValue | undefined>(undefined);

export const FindItProvider: React.FC<{ children: React.ReactNode }> = ({ children }) => {
  const [isDarkMode, setIsDarkMode] = useState<boolean>(() => {
    try {
      const saved = localStorage.getItem(STORAGE_KEYS.THEME);
      return saved ? saved === 'dark' : true;
    } catch {
      return true;
    }
  });

  useEffect(() => {
    const root = document.documentElement;
    if (isDarkMode) {
      root.classList.add('dark');
    } else {
      root.classList.remove('dark');
    }
    try {
      localStorage.setItem(STORAGE_KEYS.THEME, isDarkMode ? 'dark' : 'light');
    } catch {
      // Ignore storage errors
    }
  }, [isDarkMode]);

  const toggleDarkMode = () => setIsDarkMode((prev) => !prev);
  const [users, setUsers] = useState<UserProfile[]>(() => {
    try {
      const saved = localStorage.getItem(STORAGE_KEYS.USERS);
      return saved ? JSON.parse(saved) : INITIAL_DEMO_USERS;
    } catch {
      return INITIAL_DEMO_USERS;
    }
  });

  const [currentUser, setCurrentUser] = useState<UserProfile | null>(() => {
    try {
      const saved = localStorage.getItem(STORAGE_KEYS.CURRENT_USER);
      return saved ? JSON.parse(saved) : INITIAL_DEMO_USERS[0];
    } catch {
      return INITIAL_DEMO_USERS[0];
    }
  });

  const [items, setItems] = useState<ItemReport[]>(() => {
    try {
      const saved = localStorage.getItem(STORAGE_KEYS.ITEMS);
      return saved ? JSON.parse(saved) : INITIAL_CAMPUS_ITEMS;
    } catch {
      return INITIAL_CAMPUS_ITEMS;
    }
  });

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEYS.USERS, JSON.stringify(users));
    } catch {
      // Ignore storage quota errors
    }
  }, [users]);

  useEffect(() => {
    try {
      if (currentUser) {
        localStorage.setItem(STORAGE_KEYS.CURRENT_USER, JSON.stringify(currentUser));
      } else {
        localStorage.removeItem(STORAGE_KEYS.CURRENT_USER);
      }
    } catch {
      // Ignore storage errors
    }
  }, [currentUser]);

  useEffect(() => {
    try {
      localStorage.setItem(STORAGE_KEYS.ITEMS, JSON.stringify(items));
    } catch {
      // Ignore storage quota errors
    }
  }, [items]);

  const signIn = async (email: string, password: string): Promise<void> => {
    const normalizedEmail = email.trim().toLowerCase();
    if (!isValidCampusEmail(normalizedEmail)) {
      throw new Error('Please enter a valid institutional campus email ending in .edu');
    }
    if (password.length < 6) {
      throw new Error('Password must be at least 6 characters long.');
    }

    const existing = users.find((u) => u.email.toLowerCase() === normalizedEmail);
    if (existing) {
      setCurrentUser(existing);
      return;
    }

    // Auto-provision verified campus session if email is valid .edu
    const localPart = normalizedEmail.split('@')[0];
    const formattedName = localPart
      .split(/[._-]/)
      .filter(Boolean)
      .map((s) => s.charAt(0).toUpperCase() + s.slice(1))
      .join(' ');

    const newUser: UserProfile = {
      uid: `usr_${Date.now()}`,
      fullName: formattedName || 'Campus Member',
      email: normalizedEmail,
      studentOrStaffId: `SID-${Math.floor(100000 + Math.random() * 900000)}`,
      department: 'General Campus Studies',
      photoUrl: '',
      createdAt: new Date().toISOString(),
    };

    setUsers((prev) => [newUser, ...prev]);
    setCurrentUser(newUser);
  };

  const signInAsDemoUser = (user: UserProfile) => {
    setCurrentUser(user);
  };

  const register = async (payload: RegisterPayload): Promise<void> => {
    const normalizedEmail = payload.email.trim().toLowerCase();
    if (!isValidCampusEmail(normalizedEmail)) {
      throw new Error('Campus registration requires a valid university .edu email address.');
    }
    if (payload.fullName.trim().length < 2) {
      throw new Error('Please enter your full name.');
    }
    if (payload.studentOrStaffId.trim().length < 3) {
      throw new Error('Please enter a valid Student or Staff ID.');
    }
    if (payload.department.trim().length < 2) {
      throw new Error('Please specify your academic department or unit.');
    }
    if (payload.password.length < 8) {
      throw new Error('Password must be at least 8 characters long.');
    }

    const duplicate = users.find((u) => u.email.toLowerCase() === normalizedEmail);
    if (duplicate) {
      throw new Error('An account with this campus email is already registered.');
    }

    const newUser: UserProfile = {
      uid: `usr_${Date.now()}`,
      fullName: payload.fullName.trim(),
      email: normalizedEmail,
      studentOrStaffId: payload.studentOrStaffId.trim(),
      department: payload.department.trim(),
      photoUrl: '',
      createdAt: new Date().toISOString(),
    };

    setUsers((prev) => [newUser, ...prev]);
    setCurrentUser(newUser);
  };

  const signOut = () => {
    setCurrentUser(null);
  };

  const updateProfile = (
    updates: Partial<Pick<UserProfile, 'fullName' | 'studentOrStaffId' | 'department'>>
  ) => {
    if (!currentUser) return;
    const updatedUser: UserProfile = {
      ...currentUser,
      ...updates,
    };
    setCurrentUser(updatedUser);
    setUsers((prev) => prev.map((u) => (u.uid === updatedUser.uid ? updatedUser : u)));
  };

  const createItem = (payload: CreateItemPayload): ItemReport => {
    const activeReporter = currentUser ?? INITIAL_DEMO_USERS[0];
    if (!currentUser) {
      setCurrentUser(activeReporter);
    }
    const now = new Date().toISOString();
    const newItem: ItemReport = {
      id: `itm_${Date.now()}`,
      title: payload.title.trim(),
      description: payload.description.trim(),
      type: payload.type,
      category: payload.category,
      location: payload.location.trim(),
      dateLostOrFound: payload.dateLostOrFound,
      imageUrl: payload.imageUrl,
      contactInfo: payload.contactInfo.trim(),
      reportedByUserId: activeReporter.uid,
      reporterName: activeReporter.fullName,
      status: payload.type === 'lost' ? 'lost' : 'found',
      createdAt: now,
      updatedAt: now,
    };

    setItems((prev) => [newItem, ...prev]);
    return newItem;
  };

  const updateItem = (payload: UpdateItemPayload) => {
    const now = new Date().toISOString();
    setItems((prev) =>
      prev.map((item) => {
        if (item.id !== payload.id) return item;
        return {
          ...item,
          title: payload.title.trim(),
          description: payload.description.trim(),
          type: payload.type,
          category: payload.category,
          location: payload.location.trim(),
          dateLostOrFound: payload.dateLostOrFound,
          imageUrl: payload.imageUrl,
          contactInfo: payload.contactInfo.trim(),
          status: payload.status,
          updatedAt: now,
        };
      })
    );
  };

  const updateItemStatus = (itemId: string, newStatus: ItemStatus) => {
    const now = new Date().toISOString();
    setItems((prev) =>
      prev.map((item) =>
        item.id === itemId ? { ...item, status: newStatus, updatedAt: now } : item
      )
    );
  };

  const deleteItem = (itemId: string) => {
    setItems((prev) => prev.filter((item) => item.id !== itemId));
  };

  const uploadImageFile = (file: File): Promise<string> => {
    return new Promise((resolve, reject) => {
      const reader = new FileReader();
      reader.onload = () => {
        if (typeof reader.result === 'string') {
          resolve(reader.result);
        } else {
          reject(new Error('Failed to encode image file'));
        }
      };
      reader.onerror = () => reject(new Error('Error reading selected image'));
      reader.readAsDataURL(file);
    });
  };

  const resetDemoData = () => {
    setUsers(INITIAL_DEMO_USERS);
    setItems(INITIAL_CAMPUS_ITEMS);
    setCurrentUser(INITIAL_DEMO_USERS[0]);
  };

  const myReports = useMemo(() => {
    if (!currentUser) return [];
    return items.filter((item) => item.reportedByUserId === currentUser.uid);
  }, [items, currentUser]);

  return (
    <FindItContext.Provider
      value={{
        currentUser,
        users,
        items,
        myReports,
        isDarkMode,
        toggleDarkMode,
        signIn,
        signInAsDemoUser,
        register,
        signOut,
        updateProfile,
        createItem,
        updateItem,
        updateItemStatus,
        deleteItem,
        uploadImageFile,
        resetDemoData,
      }}
    >
      {children}
    </FindItContext.Provider>
  );
};

export function useFindIt(): FindItContextValue {
  const ctx = useContext(FindItContext);
  if (!ctx) {
    throw new Error('useFindIt must be used inside a FindItProvider');
  }
  return ctx;
}
