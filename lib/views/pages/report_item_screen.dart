import 'dart:async';
import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../data/notifiers.dart';
import '../../models/item_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';
import '../../services/storage_service.dart';

class ReportItemScreen extends StatefulWidget {
  final ItemModel? existingItem;

  const ReportItemScreen({super.key, this.existingItem});

  @override
  State<ReportItemScreen> createState() => _ReportItemScreenState();
}

class _ReportItemScreenState extends State<ReportItemScreen> {
  final _formKey = GlobalKey<FormState>();

  // TextEditingControllers for item details
  final TextEditingController _titleController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  final TextEditingController _descriptionController = TextEditingController();
  final TextEditingController _contactController = TextEditingController();
  final TextEditingController _phoneController = TextEditingController();
  final TextEditingController _messengerController = TextEditingController();
  final TextEditingController _discordController = TextEditingController();

  ItemType _selectedType = ItemType.lost;
  String _selectedCategory = ItemCategories.electronics;
  DateTime _selectedDateTime = DateTime.now();

  XFile? _pickedImageFile;
  Uint8List? _imagePreviewBytes;
  bool _isPublishing = false;

  @override
  void initState() {
    super.initState();
    final existing = widget.existingItem;
    if (existing != null) {
      _titleController.text = existing.title;
      _locationController.text = existing.location;
      _descriptionController.text = existing.description;
      _contactController.text = existing.contactInfo;
      _phoneController.text = existing.contactPhone;
      _messengerController.text = existing.messengerHandle;
      _discordController.text = existing.discordHandle;
      _selectedType = existing.type;
      _selectedCategory = existing.category;
      _selectedDateTime = existing.dateLostOrFound;
    } else {
      final authService = context.read<AuthService>();
      final authEmail = authService.firebaseUser?.email ??
          authService.currentUserProfile?.email ??
          '';
      if (authEmail.isNotEmpty) {
        _contactController.text = authEmail;
      }
      final profile = authService.currentUserProfile;
      if (profile != null) {
        if (profile.contactPhone.isNotEmpty) {
          _phoneController.text = profile.contactPhone;
        }
        if (profile.messengerHandle.isNotEmpty) {
          _messengerController.text = profile.messengerHandle;
        }
        if (profile.discordHandle.isNotEmpty) {
          _discordController.text = profile.discordHandle;
        }
      }

      if (preselectedReportTypeNotifier.value == 'lost') {
        _selectedType = ItemType.lost;
      } else if (preselectedReportTypeNotifier.value == 'found') {
        _selectedType = ItemType.found;
      }
      preselectedReportTypeNotifier.addListener(_onPreselectedTypeChanged);
    }
  }

  void _onPreselectedTypeChanged() {
    final type = preselectedReportTypeNotifier.value;
    if (type != null && widget.existingItem == null && mounted) {
      setState(() {
        _selectedType = type == 'found' ? ItemType.found : ItemType.lost;
      });
    }
  }

  @override
  void dispose() {
    preselectedReportTypeNotifier.removeListener(_onPreselectedTypeChanged);
    // Dispose all TextEditingControllers when leaving the screen to prevent memory leaks
    _titleController.dispose();
    _locationController.dispose();
    _descriptionController.dispose();
    _contactController.dispose();
    _phoneController.dispose();
    _messengerController.dispose();
    _discordController.dispose();
    super.dispose();
  }

  Future<void> _pickImage(ImageSource source) async {
    final picker = ImagePicker();
    final picked = await picker.pickImage(
      source: source,
      maxWidth: 960,
      imageQuality: 75,
    );
    if (picked != null) {
      final bytes = await picked.readAsBytes();
      setState(() {
        _pickedImageFile = picked;
        _imagePreviewBytes = bytes;
      });
    }
  }

  Future<void> _pickDateTime() async {
    final pickedDate = await showDatePicker(
      context: context,
      initialDate: _selectedDateTime,
      firstDate: DateTime.now().subtract(const Duration(days: 365)),
      lastDate: DateTime.now(),
    );
    if (pickedDate == null || !mounted) return;

    final pickedTime = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_selectedDateTime),
    );
    if (pickedTime == null) return;

    setState(() {
      _selectedDateTime = DateTime(
        pickedDate.year,
        pickedDate.month,
        pickedDate.day,
        pickedTime.hour,
        pickedTime.minute,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isEditing = widget.existingItem != null;

    return Scaffold(
      appBar: AppBar(
        title: Text(isEditing ? 'Edit Campus Report' : 'Report Item'),
        leading: isEditing
            ? IconButton(
                icon: const Icon(Icons.arrow_back),
                onPressed: () => Navigator.of(context).pop(),
              )
            : null,
      ),
      // SingleChildScrollView + Padding + Column prevents overflow on small screens / keyboard popups
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Container(
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                color: theme.colorScheme.surface,
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: theme.dividerColor.withValues(alpha: 0.15),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.04),
                    blurRadius: 12,
                    offset: const Offset(0, 4),
                  ),
                ],
              ),
              child: Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      isEditing
                          ? 'Update Item Information'
                          : 'Report a Lost or Found Belonging',
                      style: theme.textTheme.titleLarge?.copyWith(
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Provide detailed clues to assist fellow campus members in identifying and returning the item.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: theme.textTheme.bodyMedium?.color?.withValues(alpha: 0.7),
                      ),
                    ),
                    if (isEditing && widget.existingItem!.status.isFinalized) ...[
                      const SizedBox(height: 14),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: const Color(0xFF3B82F6).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(
                            color: const Color(0xFF3B82F6).withValues(alpha: 0.35),
                          ),
                        ),
                        child: const Row(
                          children: [
                            Icon(
                              Icons.lock_outline_rounded,
                              size: 18,
                              color: Color(0xFF3B82F6),
                            ),
                            SizedBox(width: 10),
                            Expanded(
                              child: Text(
                                'This report is archived as RETURNED. Saving updates will ask for confirmation and preserve its RETURNED status.',
                                style: TextStyle(fontSize: 12.5, height: 1.35),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Type Selector (Lost / Found) — locked once lifecycle progresses beyond initial stage
                    SegmentedButton<ItemType>(
                      segments: const [
                        ButtonSegment(
                          value: ItemType.lost,
                          label: Text('I Lost an Item'),
                          icon: Icon(Icons.help_outline_rounded),
                        ),
                        ButtonSegment(
                          value: ItemType.found,
                          label: Text('I Found an Item'),
                          icon: Icon(Icons.check_circle_outline_rounded),
                        ),
                      ],
                      selected: {_selectedType},
                      onSelectionChanged: (isEditing &&
                              widget.existingItem!.status !=
                                  ItemStatus.initialStatusFor(widget.existingItem!.type))
                          ? null
                          : (selection) {
                              setState(() => _selectedType = selection.first);
                            },
                    ),
                    if (isEditing &&
                        widget.existingItem!.status !=
                            ItemStatus.initialStatusFor(widget.existingItem!.type)) ...[
                      const SizedBox(height: 6),
                      Text(
                        'Report origin type is locked while in ${widget.existingItem!.status.displayLabel} stage.',
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.textTheme.bodySmall?.color?.withValues(alpha: 0.7),
                        ),
                      ),
                    ],
                    const SizedBox(height: 20),

                    // Title Field
                    TextFormField(
                      controller: _titleController,
                      decoration: const InputDecoration(
                        labelText: 'Item Title *',
                        hintText: 'e.g., Space Black MacBook Pro 14"',
                        prefixIcon: Icon(Icons.title_rounded),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().length < 3) {
                          return 'Please enter a title (at least 3 characters)';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Category & Date Row
                    Row(
                      children: [
                        Expanded(
                          child: DropdownButtonFormField<String>(
                            initialValue: _selectedCategory,
                            decoration: const InputDecoration(
                              labelText: 'Category *',
                              border: OutlineInputBorder(),
                            ),
                            items: ItemCategories.all
                                .map(
                                  (cat) => DropdownMenuItem(
                                    value: cat,
                                    child: Text(cat),
                                  ),
                                )
                                .toList(),
                            onChanged: (val) {
                              if (val != null) {
                                setState(() => _selectedCategory = val);
                              }
                            },
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: InkWell(
                            onTap: _pickDateTime,
                            child: InputDecorator(
                              decoration: const InputDecoration(
                                labelText: 'Date & Time *',
                                border: OutlineInputBorder(),
                                suffixIcon: Icon(Icons.calendar_today_rounded),
                              ),
                              child: Text(
                                DateFormat('MMM d, h:mm a').format(_selectedDateTime),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Quick Building Selector Chips
                    Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Campus Building / Zone *',
                          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 13),
                        ),
                        const SizedBox(height: 8),
                        SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: Row(
                            children: CampusLocations.all.map((building) {
                              final isSelected = _locationController.text.contains(building);
                              return Padding(
                                padding: const EdgeInsets.only(right: 8),
                                child: ChoiceChip(
                                  label: Text(building),
                                  selected: isSelected,
                                  onSelected: (selected) {
                                    if (selected) {
                                      final currentText = _locationController.text;
                                      if (currentText.contains('·')) {
                                        final specific = currentText.split('·').last.trim();
                                        _locationController.text = '$building · $specific';
                                      } else {
                                        _locationController.text = '$building · ';
                                      }
                                      setState(() {});
                                    }
                                  },
                                ),
                              );
                            }).toList(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),

                    // Location Field
                    TextFormField(
                      controller: _locationController,
                      decoration: const InputDecoration(
                        labelText: 'Specific Campus Location *',
                        hintText: 'e.g., Main Campus · 2nd Floor Room 204 near water station',
                        prefixIcon: Icon(Icons.location_on_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().length < 2) {
                          return 'Please provide the campus location';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Detailed Description Field
                    TextFormField(
                      controller: _descriptionController,
                      maxLines: 4,
                      decoration: const InputDecoration(
                        labelText: 'Detailed Description *',
                        hintText: 'Include stickers, case color, scratches, serial numbers, or pickup desk...',
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().length < 10) {
                          return 'Please provide at least 10 characters of detail';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 16),

                    // Contact Info Field
                    TextFormField(
                      controller: _contactController,
                      decoration: const InputDecoration(
                        labelText: 'Contact Information *',
                        hintText: 'student@university.edu or (650) 555-0192',
                        prefixIcon: Icon(Icons.contact_mail_outlined),
                        border: OutlineInputBorder(),
                      ),
                      validator: (val) {
                        if (val == null || val.trim().length < 5) {
                          return 'Valid campus email or phone is required';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),

                    // Optional Social & Direct Channels
                    ExpansionTile(
                      tilePadding: EdgeInsets.zero,
                      childrenPadding: const EdgeInsets.only(top: 6, bottom: 8),
                      shape: const Border(),
                      collapsedShape: const Border(),
                      title: const Text(
                        'Additional Reach-Out Channels (Optional)',
                        style: TextStyle(
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      subtitle: const Text(
                        'Add a phone number, Messenger link/handle, or Discord tag',
                        style: TextStyle(fontSize: 12),
                      ),
                      children: [
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          decoration: const InputDecoration(
                            labelText: 'Contact Number (Optional)',
                            hintText: 'e.g., +63 912 345 6789',
                            prefixIcon: Icon(Icons.phone_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _messengerController,
                          decoration: const InputDecoration(
                            labelText: 'Messenger Handle or m.me Link (Optional)',
                            hintText: 'e.g., m.me/alex.rivera or @alex.rivera',
                            prefixIcon: Icon(Icons.chat_bubble_outline_rounded),
                            border: OutlineInputBorder(),
                          ),
                        ),
                        const SizedBox(height: 12),
                        TextFormField(
                          controller: _discordController,
                          decoration: const InputDecoration(
                            labelText: 'Discord Tag or Invite Link (Optional)',
                            hintText: 'e.g., @alexrivera or discord.gg/...',
                            prefixIcon: Icon(Icons.forum_outlined),
                            border: OutlineInputBorder(),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),

                    // Image Picker Area
                    Container(
                      height: 180,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surfaceContainerHighest.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: theme.dividerColor.withValues(alpha: 0.3),
                        ),
                      ),
                      child: _imagePreviewBytes != null
                          ? Stack(
                              fit: StackFit.expand,
                              children: [
                                ClipRRect(
                                  borderRadius: BorderRadius.circular(11),
                                  child: Image.memory(
                                    _imagePreviewBytes!,
                                    fit: BoxFit.cover,
                                  ),
                                ),
                                Positioned(
                                  top: 8,
                                  right: 8,
                                  child: IconButton.filled(
                                    onPressed: () {
                                      setState(() {
                                        _pickedImageFile = null;
                                        _imagePreviewBytes = null;
                                      });
                                    },
                                    icon: const Icon(Icons.close_rounded),
                                  ),
                                ),
                              ],
                            )
                          : Center(
                              child: Wrap(
                                spacing: 12,
                                children: [
                                  OutlinedButton.icon(
                                    onPressed: () => _pickImage(ImageSource.gallery),
                                    icon: const Icon(Icons.photo_library_outlined),
                                    label: const Text('Choose Photo'),
                                  ),
                                  OutlinedButton.icon(
                                    onPressed: () => _pickImage(ImageSource.camera),
                                    icon: const Icon(Icons.camera_alt_outlined),
                                    label: const Text('Take Photo'),
                                  ),
                                ],
                              ),
                            ),
                    ),
                    const SizedBox(height: 24),

                    // Submit Button with Double-Tap Protection & Safe Lifecycle
                    ElevatedButton(
                      style: ElevatedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(10),
                        ),
                      ),
                      onPressed: _isPublishing
                          ? null
                          : () async {
                              // 1. Validate form fields & guard edits on RETURNED reports
                              if (!_formKey.currentState!.validate()) return;
                              final messenger = ScaffoldMessenger.of(context);
                              final navigator = Navigator.of(context);
                              final authService = context.read<AuthService>();
                              final dbService = context.read<DatabaseService>();
                              final storageService = context.read<StorageService>();

                              if (widget.existingItem != null &&
                                  widget.existingItem!.status.isFinalized) {
                                final confirmArchivedSave = await showDialog<bool>(
                                  context: context,
                                  builder: (ctx) => AlertDialog(
                                    title: const Text('Save Changes to Archived Report?'),
                                    content: Text(
                                      '"${widget.existingItem!.title}" is marked RETURNED. Confirm updating its archived details.',
                                    ),
                                    actions: [
                                      TextButton(
                                        onPressed: () => Navigator.of(ctx).pop(false),
                                        child: const Text('Cancel'),
                                      ),
                                      FilledButton(
                                        onPressed: () => Navigator.of(ctx).pop(true),
                                        child: const Text('Save Changes'),
                                      ),
                                    ],
                                  ),
                                );
                                if (confirmArchivedSave != true || !mounted) return;
                              }

                              setState(() => _isPublishing = true);

                              try {
                                debugPrint('[ReportSubmit] 1/4: Resolving authenticated reporter details...');
                                final currentUser = authService.currentUserProfile;
                                final authUser = authService.firebaseUser;

                                final reporterId = authUser?.uid ?? currentUser?.uid ?? '';
                                if (reporterId.isEmpty) {
                                  throw StateError(
                                    'Please sign in with your verified campus account before submitting.',
                                  );
                                }
                                final reporterName = authUser?.displayName ??
                                    currentUser?.fullName ??
                                    (authUser?.email?.split('@').first ?? 'Campus Student');
                                debugPrint('[ReportSubmit] 1/4: Reporter identified as: $reporterName ($reporterId)');

                                // 2. Prepare image URL without blocking UI on slow/unavailable Cloud Storage.
                                // If the picked photo fits inline as a compact Data URI, publish immediately
                                // and upgrade to a Cloud Storage URL in the background when reachable.
                                String imageUrl = widget.existingItem?.imageUrl ?? '';
                                XFile? backgroundUploadFile;
                                Uint8List? backgroundUploadBytes;
                                bool shouldUpgradeInBackground = false;

                                if (_pickedImageFile != null) {
                                  final pickedFile = _pickedImageFile!;
                                  final previewBytes = _imagePreviewBytes;
                                  debugPrint('[ReportSubmit] 2/4: Preparing image (${pickedFile.name})...');

                                  final inlineFallback = await storageService.buildDataUriFallback(
                                    pickedFile: pickedFile,
                                    imageBytes: previewBytes,
                                  );

                                  if (inlineFallback.isNotEmpty) {
                                    imageUrl = inlineFallback;
                                    backgroundUploadFile = pickedFile;
                                    backgroundUploadBytes = previewBytes;
                                    shouldUpgradeInBackground = true;
                                    debugPrint('[ReportSubmit] 2/4: Inline Data URI ready (${imageUrl.length} chars); publishing immediately.');
                                  } else {
                                    // Oversized image (>680 KB): wait up to 5s for Cloud Storage upload.
                                    final uploadedUrl = await storageService
                                        .uploadItemImage(
                                          pickedFile: pickedFile,
                                          userId: reporterId,
                                          imageBytes: previewBytes,
                                        )
                                        .timeout(
                                          const Duration(seconds: 5),
                                          onTimeout: () {
                                            debugPrint('[ReportSubmit] Oversized image upload timed out after 5s.');
                                            return '';
                                          },
                                        );
                                    if (uploadedUrl.isNotEmpty) {
                                      imageUrl = uploadedUrl;
                                    } else if (mounted) {
                                      messenger.showSnackBar(
                                        const SnackBar(
                                          content: Text('Photo was too large to store inline and upload timed out; report saved without new photo.'),
                                          behavior: SnackBarBehavior.floating,
                                        ),
                                      );
                                    }
                                  }
                                } else {
                                  debugPrint('[ReportSubmit] 2/4: No image selected.');
                                }

                                // 3. Save or update item in Firestore / database
                                debugPrint('[ReportSubmit] 3/4: Saving report to Firestore / database...');
                                late final String savedItemId;
                                if (widget.existingItem != null) {
                                  final updated = widget.existingItem!.copyWith(
                                    title: _titleController.text.trim(),
                                    description: _descriptionController.text.trim(),
                                    type: _selectedType,
                                    category: _selectedCategory,
                                    location: _locationController.text.trim(),
                                    dateLostOrFound: _selectedDateTime,
                                    imageUrl: imageUrl,
                                    contactInfo: _contactController.text.trim(),
                                    contactPhone: _phoneController.text.trim(),
                                    messengerHandle: _messengerController.text.trim(),
                                    discordHandle: _discordController.text.trim(),
                                    updatedAt: DateTime.now(),
                                  );
                                  savedItemId = updated.id;
                                  await dbService.updateItemDetails(
                                    updated,
                                    allowFinalizedEdit:
                                        widget.existingItem!.status.isFinalized,
                                  );
                                  debugPrint('[ReportSubmit] 3/4: Report updated.');
                                } else {
                                  final created = await dbService.createItemReport(
                                    title: _titleController.text.trim(),
                                    description: _descriptionController.text.trim(),
                                    type: _selectedType,
                                    category: _selectedCategory,
                                    location: _locationController.text.trim(),
                                    dateLostOrFound: _selectedDateTime,
                                    imageUrl: imageUrl,
                                    contactInfo: _contactController.text.trim(),
                                    contactPhone: _phoneController.text.trim(),
                                    messengerHandle: _messengerController.text.trim(),
                                    discordHandle: _discordController.text.trim(),
                                    reportedByUserId: reporterId,
                                    reporterName: reporterName,
                                  );
                                  savedItemId = created.id;
                                  debugPrint('[ReportSubmit] 3/4: Report created successfully ($savedItemId).');
                                }

                                // Non-blocking background upgrade to Cloud Storage URL if available
                                if (shouldUpgradeInBackground && backgroundUploadFile != null) {
                                  unawaited(
                                    storageService
                                        .uploadToCloudStorageOnly(
                                          pickedFile: backgroundUploadFile,
                                          userId: reporterId,
                                          imageBytes: backgroundUploadBytes,
                                        )
                                        .then((cloudUrl) async {
                                      if (cloudUrl.isNotEmpty) {
                                        await dbService.updateItemImageUrl(
                                          itemId: savedItemId,
                                          imageUrl: cloudUrl,
                                        );
                                        debugPrint('[ReportSubmit] Background Storage URL upgrade complete.');
                                      }
                                    }).catchError((e) {
                                      debugPrint('[ReportSubmit] Background Storage upgrade skipped: $e');
                                    }),
                                  );
                                }

                                debugPrint('[ReportSubmit] 4/4: Resetting form fields and presenting feedback...');
                                if (!mounted) return;

                                messenger.showSnackBar(
                                  SnackBar(
                                    content: Text(
                                      widget.existingItem != null
                                          ? 'Campus report updated successfully!'
                                          : 'Item report published cleanly on campus feed!',
                                    ),
                                    backgroundColor: const Color(0xFF16A34A),
                                    behavior: SnackBarBehavior.floating,
                                  ),
                                );

                                _titleController.clear();
                                _locationController.clear();
                                _descriptionController.clear();
                                _phoneController.clear();
                                _messengerController.clear();
                                _discordController.clear();
                                setState(() {
                                  _pickedImageFile = null;
                                  _imagePreviewBytes = null;
                                });

                                if (widget.existingItem != null) {
                                  navigator.pop();
                                } else {
                                  selectedPageNotifier.value = 0;
                                }
                              } catch (e, stack) {
                                debugPrint('[ReportSubmit] Publish error: $e\n$stack');
                                if (mounted) {
                                  messenger.showSnackBar(
                                    SnackBar(
                                      content: Text('Failed to publish report: $e'),
                                      backgroundColor: Colors.red.shade700,
                                      behavior: SnackBarBehavior.floating,
                                    ),
                                  );
                                }
                              } finally {
                                debugPrint('[ReportSubmit] Finally: Resetting _isPublishing (mounted=$mounted)');
                                if (mounted) {
                                  setState(() => _isPublishing = false);
                                }
                              }
                            },
                      child: _isPublishing
                          ? const SizedBox(
                              width: 18,
                              height: 18,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: Colors.white,
                              ),
                            )
                          : Text(
                              widget.existingItem != null
                                  ? 'Save Changes'
                                  : 'Publish Campus Report',
                              style: const TextStyle(
                                fontWeight: FontWeight.w600,
                                fontSize: 16,
                              ),
                            ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
