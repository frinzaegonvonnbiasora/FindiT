import React, { useState, useRef } from 'react';
import { useFindIt } from '../services/findItStore';
import {
  ITEM_CATEGORIES,
  ItemCategory,
  ItemReport,
  ItemType,
  ItemStatus,
  CAMPUS_LOCATIONS_SUGGESTIONS,
} from '../types/models';
import { Upload, X, Check, ArrowLeft, Camera, AlertCircle } from 'lucide-react';

interface ReportItemViewProps {
  initialType?: ItemType;
  editingItem?: ItemReport | null;
  onComplete: (createdOrUpdatedItem?: ItemReport) => void;
  onCancel: () => void;
}

export const ReportItemView: React.FC<ReportItemViewProps> = ({
  initialType = 'lost',
  editingItem = null,
  onComplete,
  onCancel,
}) => {
  const { currentUser, createItem, updateItem, uploadImageFile } = useFindIt();
  const fileInputRef = useRef<HTMLInputElement>(null);

  const [type, setType] = useState<ItemType>(editingItem?.type ?? initialType);
  const [title, setTitle] = useState(editingItem?.title ?? '');
  const [category, setCategory] = useState<ItemCategory>(
    editingItem?.category ?? 'Electronics'
  );
  const [location, setLocation] = useState(editingItem?.location ?? '');
  const [dateLostOrFound, setDateLostOrFound] = useState(() => {
    if (editingItem?.dateLostOrFound) {
      return editingItem.dateLostOrFound.slice(0, 16);
    }
    const now = new Date();
    now.setMinutes(now.getMinutes() - now.getTimezoneOffset());
    return now.toISOString().slice(0, 16);
  });
  const [description, setDescription] = useState(editingItem?.description ?? '');
  const [contactInfo, setContactInfo] = useState(
    editingItem?.contactInfo ?? currentUser?.email ?? 'maya.lin@university.edu'
  );
  const [status, setStatus] = useState<ItemStatus>(
    editingItem?.status ?? (initialType === 'lost' ? 'lost' : 'found')
  );
  const [imageUrl, setImageUrl] = useState(editingItem?.imageUrl ?? '');
  const [isUploading, setIsUploading] = useState(false);
  const [isPublishing, setIsPublishing] = useState(false);
  const [error, setError] = useState<string | null>(null);

  const handleFileChange = async (e: React.ChangeEvent<HTMLInputElement>) => {
    const file = e.target.files?.[0];
    if (!file) return;
    setIsUploading(true);
    setError(null);
    try {
      const dataUrl = await uploadImageFile(file);
      setImageUrl(dataUrl);
    } catch (err) {
      setError(err instanceof Error ? err.message : 'Failed to upload image.');
    } finally {
      setIsUploading(false);
    }
  };

  const publishReport = () => {
    setError(null);

    const trimmedTitle = title.trim();
    const trimmedLocation = location.trim();
    const trimmedDescription = description.trim();
    const trimmedContact =
      contactInfo.trim() || currentUser?.email || 'campus-helpdesk@university.edu';

    if (!trimmedTitle) {
      setError('Please enter an Item Title before publishing.');
      return;
    }
    if (!trimmedLocation) {
      setError('Please enter or select a Campus Location / Building.');
      return;
    }
    if (!trimmedDescription) {
      setError('Please enter a brief Description of the item.');
      return;
    }

    let isoDate: string;
    try {
      const parsed = dateLostOrFound ? new Date(dateLostOrFound) : new Date();
      isoDate = isNaN(parsed.getTime())
        ? new Date().toISOString()
        : parsed.toISOString();
    } catch {
      isoDate = new Date().toISOString();
    }

    setIsPublishing(true);
    try {
      if (editingItem) {
        updateItem({
          id: editingItem.id,
          title: trimmedTitle,
          description: trimmedDescription,
          type,
          category,
          location: trimmedLocation,
          dateLostOrFound: isoDate,
          imageUrl,
          contactInfo: trimmedContact,
          status,
        });
        onComplete({
          ...editingItem,
          title: trimmedTitle,
          description: trimmedDescription,
          type,
          category,
          location: trimmedLocation,
          dateLostOrFound: isoDate,
          imageUrl,
          contactInfo: trimmedContact,
          status,
          updatedAt: new Date().toISOString(),
        });
      } else {
        const created = createItem({
          title: trimmedTitle,
          description: trimmedDescription,
          type,
          category,
          location: trimmedLocation,
          dateLostOrFound: isoDate,
          imageUrl,
          contactInfo: trimmedContact,
        });
        onComplete(created);
      }
    } catch (err) {
      setError(
        err instanceof Error
          ? err.message
          : 'Unable to publish report. Please try again.'
      );
    } finally {
      setIsPublishing(false);
    }
  };

  const handleSubmit = (e: React.FormEvent) => {
    e.preventDefault();
    publishReport();
  };

  return (
    <div className="max-w-2xl mx-auto">
      <div className="mb-4">
        <button
          type="button"
          onClick={onCancel}
          className="inline-flex items-center gap-1.5 text-xs font-semibold text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white transition-colors cursor-pointer"
        >
          <ArrowLeft className="w-4 h-4" />
          <span>Back to Directory</span>
        </button>
      </div>

      <div className="bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-xl p-6 sm:p-8 transition-colors">
        <h1 className="text-2xl font-bold text-slate-900 dark:text-white tracking-tight">
          {editingItem ? 'Edit Campus Item Report' : 'Report a Lost or Found Item'}
        </h1>
        <p className="text-sm text-slate-600 dark:text-slate-400 mt-1">
          Provide location details and distinguishing characteristics to speed up campus verification.
        </p>

        {/* Interactive Segmented Control: "I Lost Something" vs "I Found Something" */}
        <div className="mt-6 flex items-center gap-1.5 p-1.5 bg-slate-100 dark:bg-slate-950 border border-transparent dark:border-slate-800 rounded-xl">
          <button
            type="button"
            onClick={() => {
              setType('lost');
              if (!editingItem) setStatus('lost');
            }}
            className={`flex-1 py-2.5 px-4 text-xs font-semibold rounded-lg transition-colors whitespace-nowrap cursor-pointer ${
              type === 'lost'
                ? 'bg-red-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
            }`}
          >
            I Lost Something
          </button>
          <button
            type="button"
            onClick={() => {
              setType('found');
              if (!editingItem) setStatus('found');
            }}
            className={`flex-1 py-2.5 px-4 text-xs font-semibold rounded-lg transition-colors whitespace-nowrap cursor-pointer ${
              type === 'found'
                ? 'bg-emerald-600 text-white shadow-xs'
                : 'text-slate-600 dark:text-slate-400 hover:text-slate-900 dark:hover:text-white'
            }`}
          >
            I Found Something
          </button>
        </div>

        <form onSubmit={handleSubmit} noValidate className="mt-6 space-y-5">
          <div>
            <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
              Item Title <span className="text-red-500">*</span>
            </label>
            <input
              type="text"
              value={title}
              onChange={(e) => {
                setTitle(e.target.value);
                if (error) setError(null);
              }}
              placeholder='e.g., Space Black MacBook Pro 14", AirPods Pro Case, Student ID Card'
              className="w-full px-3.5 py-2.5 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 placeholder:text-slate-400 dark:placeholder:text-slate-500 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
            />
          </div>

          <div className="grid grid-cols-1 sm:grid-cols-2 gap-4">
            <div>
              <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                Category
              </label>
              <select
                value={category}
                onChange={(e) => setCategory(e.target.value as ItemCategory)}
                className="w-full px-3.5 py-2.5 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
              >
                {ITEM_CATEGORIES.map((cat) => (
                  <option key={cat} value={cat}>
                    {cat}
                  </option>
                ))}
              </select>
            </div>

            <div>
              <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                Date & Time {type === 'lost' ? 'Lost' : 'Found'}
              </label>
              <input
                type="datetime-local"
                value={dateLostOrFound}
                onChange={(e) => setDateLostOrFound(e.target.value)}
                className="w-full px-3.5 py-2.5 text-sm font-mono bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
              />
            </div>
          </div>

          {editingItem && (
            <div>
              <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
                Lifecycle Status
              </label>
              <select
                value={status}
                onChange={(e) => setStatus(e.target.value as ItemStatus)}
                className="w-full px-3.5 py-2.5 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
              >
                <option value="lost">LOST — Unrecovered</option>
                <option value="found">FOUND — Located & Held</option>
                <option value="claimed">CLAIMED — Owner Verified</option>
                <option value="returned">RETURNED — Recovery Complete</option>
              </select>
            </div>
          )}

          <div>
            <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
              Campus Location / Building <span className="text-red-500">*</span>
            </label>
            <input
              type="text"
              value={location}
              onChange={(e) => {
                setLocation(e.target.value);
                if (error) setError(null);
              }}
              placeholder='e.g., Green Library 2nd Floor, Gymnasium Court 2'
              className="w-full px-3.5 py-2.5 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 placeholder:text-slate-400 dark:placeholder:text-slate-500 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
            />
            <div className="mt-2 flex flex-wrap items-center gap-1.5">
              <span className="text-[11px] text-slate-400 dark:text-slate-500">Quick locations:</span>
              {CAMPUS_LOCATIONS_SUGGESTIONS.slice(0, 4).map((loc) => (
                <button
                  key={loc}
                  type="button"
                  onClick={() => {
                    setLocation(loc);
                    if (error) setError(null);
                  }}
                  className="text-[11px] text-slate-600 dark:text-slate-300 hover:text-blue-600 dark:hover:text-blue-400 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200/70 dark:hover:bg-slate-700 px-2 py-0.5 rounded transition-colors cursor-pointer"
                >
                  {loc.split(' · ')[0]}
                </button>
              ))}
            </div>
          </div>

          <div>
            <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
              Detailed Description <span className="text-red-500">*</span>
            </label>
            <textarea
              rows={4}
              value={description}
              onChange={(e) => {
                setDescription(e.target.value);
                if (error) setError(null);
              }}
              placeholder="Include brand, model, color, stickers, case details, or which reception desk is holding the item..."
              className="w-full px-3.5 py-2.5 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 placeholder:text-slate-400 dark:placeholder:text-slate-500 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
            />
          </div>

          <div>
            <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
              Contact Information (Campus Email or Phone)
            </label>
            <input
              type="text"
              value={contactInfo}
              onChange={(e) => {
                setContactInfo(e.target.value);
                if (error) setError(null);
              }}
              placeholder="name@university.edu or (650) 555-0199"
              className="w-full px-3.5 py-2.5 text-sm bg-slate-50 dark:bg-slate-950 border border-slate-200 dark:border-slate-800 text-slate-900 dark:text-slate-100 placeholder:text-slate-400 dark:placeholder:text-slate-500 rounded-lg focus:bg-white dark:focus:bg-slate-950 focus:border-blue-600 dark:focus:border-blue-500 focus:outline-none"
            />
          </div>

          {/* Image Upload / Photo Picker with Preview */}
          <div>
            <label className="block text-xs font-semibold text-slate-700 dark:text-slate-300 mb-1.5">
              Item Photograph (Optional · Web & Mobile Upload)
            </label>
            <input
              ref={fileInputRef}
              type="file"
              accept="image/*"
              onChange={handleFileChange}
              className="hidden"
            />

            {imageUrl ? (
              <div className="relative rounded-xl overflow-hidden border border-slate-200 dark:border-slate-800 bg-slate-100 dark:bg-slate-950 aspect-16/9">
                <img
                  src={imageUrl}
                  alt="Uploaded preview"
                  referrerPolicy="no-referrer"
                  className="w-full h-full object-cover"
                />
                <div className="absolute top-3 right-3 flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => fileInputRef.current?.click()}
                    className="py-1.5 px-3 bg-slate-900/80 hover:bg-slate-900 text-white text-xs font-semibold rounded-lg backdrop-blur-xs transition-colors cursor-pointer"
                  >
                    Replace Photo
                  </button>
                  <button
                    type="button"
                    onClick={() => setImageUrl('')}
                    className="p-1.5 bg-red-600/90 hover:bg-red-600 text-white rounded-lg transition-colors cursor-pointer"
                    aria-label="Remove photo"
                  >
                    <X className="w-4 h-4" />
                  </button>
                </div>
              </div>
            ) : (
              <div
                onClick={() => fileInputRef.current?.click()}
                className="border border-dashed border-slate-300 dark:border-slate-700 hover:border-slate-400 dark:hover:border-slate-600 bg-slate-50 dark:bg-slate-950 hover:bg-slate-100/60 dark:hover:bg-slate-900 rounded-xl p-8 text-center transition-colors cursor-pointer"
              >
                <div className="w-10 h-10 rounded-lg bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 flex items-center justify-center mx-auto text-slate-600 dark:text-slate-300">
                  {isUploading ? (
                    <span className="w-4 h-4 border-2 border-slate-900 dark:border-white border-t-transparent rounded-full animate-spin" />
                  ) : (
                    <Camera className="w-5 h-5" />
                  )}
                </div>
                <p className="text-xs font-semibold text-slate-800 dark:text-slate-200 mt-3">
                  {isUploading ? 'Processing photo...' : 'Click to upload or capture an item photo'}
                </p>
                <p className="text-[11px] text-slate-500 dark:text-slate-400 mt-1">
                  Supports JPG, PNG, WebP (synced via Firebase Storage in production)
                </p>
                <button
                  type="button"
                  onClick={(e) => {
                    e.stopPropagation();
                    fileInputRef.current?.click();
                  }}
                  className="mt-3 py-1.5 px-3 bg-white dark:bg-slate-900 border border-slate-200 dark:border-slate-800 rounded-md text-xs font-semibold text-slate-700 dark:text-slate-200 inline-flex items-center gap-1.5 cursor-pointer"
                >
                  <Upload className="w-3.5 h-3.5" />
                  <span>Select Image File</span>
                </button>
              </div>
            )}
          </div>

          {/* Inline Error Banner Directly Above the Action Buttons */}
          {error && (
            <div
              role="alert"
              className="p-3.5 bg-red-50 dark:bg-red-950/60 border border-red-200 dark:border-red-900 rounded-lg text-xs font-medium text-red-700 dark:text-red-300 flex items-center gap-2"
            >
              <AlertCircle className="w-4 h-4 shrink-0" />
              <span>{error}</span>
            </div>
          )}

          <div className="pt-4 border-t border-slate-100 dark:border-slate-800 flex items-center justify-end gap-3">
            <button
              type="button"
              onClick={onCancel}
              className="py-2.5 px-4 bg-slate-100 dark:bg-slate-800 hover:bg-slate-200 dark:hover:bg-slate-700 text-slate-700 dark:text-slate-200 text-xs font-semibold rounded-lg transition-colors whitespace-nowrap cursor-pointer"
            >
              Cancel
            </button>
            <button
              type="submit"
              disabled={isPublishing || isUploading}
              onClick={(e) => {
                e.preventDefault();
                publishReport();
              }}
              className="py-2.5 px-5 bg-slate-900 dark:bg-blue-600 hover:bg-slate-800 dark:hover:bg-blue-500 disabled:opacity-50 text-white text-xs font-semibold rounded-lg transition-colors inline-flex items-center gap-2 whitespace-nowrap cursor-pointer"
            >
              <Check className="w-4 h-4" />
              <span>
                {isPublishing
                  ? 'Publishing...'
                  : editingItem
                  ? 'Save Report Changes'
                  : 'Publish Campus Report'}
              </span>
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
