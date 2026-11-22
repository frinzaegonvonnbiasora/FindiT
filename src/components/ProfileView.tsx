import React, { useState } from 'react';
import { useFindIt } from '../services/findItStore';
import { INITIAL_DEMO_USERS } from '../types/models';
import { Check, LogOut, RotateCcw } from 'lucide-react';

export const ProfileView: React.FC = () => {
  const {
    currentUser,
    myReports,
    updateProfile,
    signOut,
    signInAsDemoUser,
    resetDemoData,
  } = useFindIt();

  const [fullName, setFullName] = useState(currentUser?.fullName ?? '');
  const [studentOrStaffId, setStudentOrStaffId] = useState(
    currentUser?.studentOrStaffId ?? ''
  );
  const [department, setDepartment] = useState(currentUser?.department ?? '');
  const [savedNotice, setSavedNotice] = useState(false);

  if (!currentUser) return null;

  const handleSave = (e: React.FormEvent) => {
    e.preventDefault();
    updateProfile({
      fullName: fullName.trim(),
      studentOrStaffId: studentOrStaffId.trim(),
      department: department.trim(),
    });
    setSavedNotice(true);
    setTimeout(() => setSavedNotice(false), 2500);
  };

  return (
    <div className="max-w-3xl mx-auto space-y-6">
      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-6 sm:p-8 transition-colors">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 pb-6 border-b border-slate-100 dark:border-slate-800">
          <div>
            <p className="text-xs font-semibold text-blue-600 dark:text-blue-400">
              Verified University Identity
            </p>
            <h1 className="text-2xl font-bold text-slate-900 dark:text-white tracking-tight mt-1">
              {currentUser.fullName}
            </h1>
            <p className="text-xs text-slate-500 dark:text-slate-400 mt-1 font-mono">
              {currentUser.email} · {currentUser.studentOrStaffId} · UID: {currentUser.uid}
            </p>
          </div>

          <button
            type="button"
            onClick={signOut}
            className="py-2 px-3.5 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 self-start sm:self-auto cursor-pointer"
          >
            <LogOut className="w-3.5 h-3.5" />
            <span>Sign Out</span>
          </button>
        </div>

        <form onSubmit={handleSave} className="mt-6 space-y-4">
          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                Full Name
              </label>
              <input
                type="text"
                required
                value={fullName}
                onChange={(e) => setFullName(e.target.value)}
                className="w-full px-3.5 py-2 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                Campus Email (Immutable in Firestore Rules)
              </label>
              <input
                type="email"
                disabled
                value={currentUser.email}
                className="w-full px-3.5 py-2 text-sm bg-slate-100 dark:bg-slate-800/60 border border-slate-200 dark:border-slate-800 rounded-lg text-slate-500 dark:text-slate-400 cursor-not-allowed"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                Student / Staff ID
              </label>
              <input
                type="text"
                required
                value={studentOrStaffId}
                onChange={(e) => setStudentOrStaffId(e.target.value)}
                className="w-full px-3.5 py-2 text-sm font-mono bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
              />
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                Academic Department / Unit
              </label>
              <input
                type="text"
                required
                value={department}
                onChange={(e) => setDepartment(e.target.value)}
                className="w-full px-3.5 py-2 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
              />
            </div>
          </div>

          <div className="pt-4 flex items-center justify-between">
            <div className="text-xs text-slate-500 dark:text-slate-400 font-mono tabular-nums">
              Reports submitted by you: {myReports.length}
            </div>
            <div className="flex items-center gap-3">
              {savedNotice && (
                <span className="text-xs font-medium text-emerald-600 dark:text-emerald-400">
                  Profile updated in `users/{currentUser.uid}`
                </span>
              )}
              <button
                type="submit"
                className="py-2 px-4 bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 text-white text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 cursor-pointer"
              >
                <Check className="w-3.5 h-3.5" />
                <span>Update Profile</span>
              </button>
            </div>
          </div>
        </form>
      </div>

      {/* Switch Campus Session / Reset Demo State */}
      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-6 sm:p-8 transition-colors">
        <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-3 mb-4">
          <div>
            <h2 className="text-base font-bold text-slate-900 dark:text-white">
              Switch Campus Account Session
            </h2>
            <p className="text-xs text-slate-500 dark:text-slate-400 mt-0.5">
              Test multi-user ownership and security rule boundaries across different campus reporters.
            </p>
          </div>
          <button
            type="button"
            onClick={resetDemoData}
            className="py-1.5 px-3 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-xs font-semibold rounded-lg inline-flex items-center gap-1.5 self-start sm:self-auto cursor-pointer"
          >
            <RotateCcw className="w-3.5 h-3.5" />
            <span>Reset Seed Data</span>
          </button>
        </div>

        <div className="divide-y divide-slate-100 dark:divide-slate-800">
          {INITIAL_DEMO_USERS.map((u) => {
            const isCurrent = u.uid === currentUser.uid;
            return (
              <div
                key={u.uid}
                className="py-3 flex items-center justify-between gap-4 text-xs"
              >
                <div>
                  <span className="font-semibold text-slate-900 dark:text-white">{u.fullName}</span>
                  <span className="mx-1.5 text-slate-300 dark:text-slate-700">·</span>
                  <span className="text-slate-600 dark:text-slate-300">{u.department}</span>
                  <span className="mx-1.5 text-slate-300 dark:text-slate-700">·</span>
                  <span className="font-mono text-slate-500 dark:text-slate-400">{u.email}</span>
                </div>
                {isCurrent ? (
                  <span className="text-emerald-600 dark:text-emerald-400 font-semibold">Active Session</span>
                ) : (
                  <button
                    type="button"
                    onClick={() => {
                      signInAsDemoUser(u);
                      setFullName(u.fullName);
                      setStudentOrStaffId(u.studentOrStaffId);
                      setDepartment(u.department);
                    }}
                    className="py-1 px-3 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-800 dark:text-slate-200 font-semibold rounded-md transition-colors cursor-pointer"
                  >
                    Switch User
                  </button>
                )}
              </div>
            );
          })}
        </div>
      </div>
    </div>
  );
};
