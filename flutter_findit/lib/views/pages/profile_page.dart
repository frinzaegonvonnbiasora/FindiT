import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../../data/notifiers.dart';
import '../../models/item_model.dart';
import '../../services/auth_service.dart';
import '../../services/database_service.dart';

class ProfilePage extends StatefulWidget {
  const ProfilePage({super.key});

  @override
  State<ProfilePage> createState() => _ProfilePageState();
}

class _ProfilePageState extends State<ProfilePage> {
  final _formKey = GlobalKey<FormState>();

  late final TextEditingController _nameController;
  late final TextEditingController _emailController;
  late final TextEditingController _studentIdController;
  late final TextEditingController _departmentController;
  late final TextEditingController _phoneController;
  late final TextEditingController _messengerController;
  late final TextEditingController _discordController;

  bool _isUpdating = false;
  bool _initialized = false;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController();
    _emailController = TextEditingController();
    _studentIdController = TextEditingController();
    _departmentController = TextEditingController();
    _phoneController = TextEditingController();
    _messengerController = TextEditingController();
    _discordController = TextEditingController();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_initialized) {
      _loadInitialData();
      _initialized = true;
    }
  }

  void _loadInitialData() {
    final authService = context.read<AuthService>();
    final authUser = authService.firebaseUser;
    final profile = authService.currentUserProfile;

    final initialName = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : (authUser?.displayName ?? '');

    final initialEmail = authUser?.email ?? profile?.email ?? '';

    final initialStudentId = profile?.studentOrStaffId.isNotEmpty == true
        ? profile!.studentOrStaffId
        : (authUser != null
            ? 'STU-${authUser.uid.substring(0, authUser.uid.length.clamp(0, 6)).toUpperCase()}'
            : '');

    final initialDepartment = profile?.department.isNotEmpty == true
        ? profile!.department
        : 'College of Arts & Sciences';

    _nameController.text = initialName;
    _emailController.text = initialEmail;
    _studentIdController.text = initialStudentId;
    _departmentController.text = initialDepartment;
    _phoneController.text = profile?.contactPhone ?? '';
    _messengerController.text = profile?.messengerHandle ?? '';
    _discordController.text = profile?.discordHandle ?? '';
  }

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _studentIdController.dispose();
    _departmentController.dispose();
    _phoneController.dispose();
    _messengerController.dispose();
    _discordController.dispose();
    super.dispose();
  }

  Future<void> _copyToClipboard(
    BuildContext context,
    String value,
    String feedback,
  ) async {
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        backgroundColor: const Color(0xFF1E293B),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        content: Row(
          children: [
            const Icon(Icons.copy_rounded, color: Color(0xFF38BDF8), size: 17),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                feedback,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
              ),
            ),
          ],
        ),
        duration: const Duration(seconds: 2),
      ),
    );
    try {
      await Clipboard.setData(ClipboardData(text: value));
    } catch (_) {
      // Clipboard restrictions should not crash feedback UI.
    }
  }

  Future<void> _handleUpdateProfile() async {
    if (!_formKey.currentState!.validate()) return;
    if (_isUpdating) return;

    setState(() {
      _isUpdating = true;
    });

    try {
      final authService = context.read<AuthService>();
      await authService.updateUserProfile(
        fullName: _nameController.text.trim(),
        studentOrStaffId: _studentIdController.text.trim(),
        department: _departmentController.text.trim(),
        contactPhone: _phoneController.text.trim(),
        messengerHandle: _messengerController.text.trim(),
        discordHandle: _discordController.text.trim(),
      );

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF1E293B),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: const Row(
              children: [
                Icon(Icons.check_circle_rounded, color: Color(0xFF10B981), size: 20),
                SizedBox(width: 10),
                Expanded(
                  child: Text(
                    'Campus profile updated successfully in Cloud Firestore.',
                    style: TextStyle(color: Colors.white, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            backgroundColor: const Color(0xFF7F1D1D),
            behavior: SnackBarBehavior.floating,
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            content: Text(
              'Failed to update profile: $e',
              style: const TextStyle(color: Colors.white),
            ),
          ),
        );
      }
    } finally {
      if (mounted) {
        setState(() {
          _isUpdating = false;
        });
      }
    }
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: const Color(0xFF0D1526),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: const BorderSide(color: Color(0xFF1E293B)),
        ),
        title: const Row(
          children: [
            Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
            SizedBox(width: 10),
            Text('Sign Out', style: TextStyle(color: Colors.white, fontSize: 18)),
          ],
        ),
        content: const Text(
          'Are you sure you want to sign out of your FindIt campus session?',
          style: TextStyle(color: Color(0xFF94A3B8), fontSize: 14),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel', style: TextStyle(color: Color(0xFF94A3B8))),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: const Color(0xFFDC2626),
              foregroundColor: Colors.white,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign Out'),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted) {
      selectedPageNotifier.value = 0;
      await context.read<AuthService>().signOut();
    }
  }

  @override
  Widget build(BuildContext context) {
    final authService = context.watch<AuthService>();
    final dbService = context.read<DatabaseService>();
    final authUser = authService.firebaseUser;
    final profile = authService.currentUserProfile;
    final isDark = Theme.of(context).brightness == Brightness.dark;

    final displayName = profile?.fullName.isNotEmpty == true
        ? profile!.fullName
        : (authUser?.displayName ?? 'Campus Member');

    final email = authUser?.email ?? profile?.email ?? '';
    final userUid = authUser?.uid ?? profile?.uid ?? '';
    final studentId = profile?.studentOrStaffId.isNotEmpty == true
        ? profile!.studentOrStaffId
        : (userUid.isNotEmpty
            ? 'STU-${userUid.substring(0, userUid.length.clamp(0, 6)).toUpperCase()}'
            : 'STU-VERIFIED');

    final initials = displayName.trim().isNotEmpty
        ? displayName.trim().substring(0, 1).toUpperCase()
        : 'U';

    if (userUid.isEmpty) {
      return Scaffold(
        backgroundColor: isDark ? const Color(0xFF060B17) : const Color(0xFFF8FAFC),
        body: Center(
          child: Container(
            constraints: const BoxConstraints(maxWidth: 420),
            padding: const EdgeInsets.all(32),
            decoration: BoxDecoration(
              color: isDark ? const Color(0xFF0D1526) : Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
              ),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(Icons.lock_person_outlined, size: 54, color: Color(0xFF38BDF8)),
                const SizedBox(height: 16),
                const Text(
                  'Campus Profile Sign-In Required',
                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 8),
                const Text(
                  'Please sign in with your campus Google or verified email account to view and edit your profile.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Color(0xFF94A3B8), fontSize: 13),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: () => selectedPageNotifier.value = 0,
                  icon: const Icon(Icons.home_rounded, size: 16),
                  label: const Text('Go to Campus Feed'),
                ),
              ],
            ),
          ),
        ),
      );
    }

    final canPop = ModalRoute.of(context)?.canPop ?? false;

    return Scaffold(
      backgroundColor: isDark ? const Color(0xFF060B17) : const Color(0xFFF8FAFC),
      appBar: canPop
          ? AppBar(
              title: const Text('Campus Profile'),
              backgroundColor: isDark ? const Color(0xFF060B17) : Colors.white,
              elevation: 0,
              actions: [
                IconButton(
                  tooltip: 'Sign Out',
                  icon: const Icon(Icons.logout_rounded, color: Color(0xFFEF4444)),
                  onPressed: () => _confirmSignOut(context),
                ),
                const SizedBox(width: 8),
              ],
            )
          : null,
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 680),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                // 1. HEADER & IDENTITY SUMMARY CARD
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0D1526) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Top Row: Section Badge + Sign Out Button (wraps cleanly on narrow mobile widths)
                      SizedBox(
                        width: double.infinity,
                        child: Wrap(
                          alignment: WrapAlignment.spaceBetween,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 8,
                          runSpacing: 8,
                          children: [
                            Container(
                              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                              decoration: BoxDecoration(
                                color: const Color(0xFF0F172A),
                                borderRadius: BorderRadius.circular(20),
                                border: Border.all(
                                  color: const Color(0xFF38BDF8).withValues(alpha: 0.4),
                                ),
                              ),
                              child: const Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.verified_rounded, size: 12, color: Color(0xFF38BDF8)),
                                  SizedBox(width: 6),
                                  Flexible(
                                    child: Text(
                                      'VERIFIED UNIVERSITY IDENTITY',
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 10,
                                        fontWeight: FontWeight.w700,
                                        letterSpacing: 0.8,
                                        color: Color(0xFF38BDF8),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            OutlinedButton.icon(
                              style: OutlinedButton.styleFrom(
                                foregroundColor: const Color(0xFFEF4444),
                                side: BorderSide(color: const Color(0xFFEF4444).withValues(alpha: 0.35)),
                                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                                minimumSize: const Size(0, 36),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(8),
                                ),
                              ),
                              onPressed: () => _confirmSignOut(context),
                              icon: const Icon(Icons.logout_rounded, size: 14),
                              label: const Text('Sign Out', style: TextStyle(fontSize: 12)),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 18),

                      // User Identity Row
                      Row(
                        children: [
                          CircleAvatar(
                            radius: 30,
                            backgroundColor: const Color(0xFF2563EB),
                            foregroundColor: Colors.white,
                            child: Text(
                              initials,
                              style: const TextStyle(
                                fontSize: 24,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  displayName,
                                  style: TextStyle(
                                    fontSize: 18,
                                    fontWeight: FontWeight.w700,
                                    color: isDark ? Colors.white : const Color(0xFF0F172A),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 3),
                                Text(
                                  email,
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                  ),
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 6),
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 4,
                                  children: [
                                    Tooltip(
                                      message: 'Tap to copy Student / Staff ID',
                                      child: InkWell(
                                        borderRadius: BorderRadius.circular(6),
                                        onTap: () => _copyToClipboard(
                                          context,
                                          studentId,
                                          'Student / Staff ID copied: $studentId',
                                        ),
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 3,
                                          ),
                                          decoration: BoxDecoration(
                                            color: isDark
                                                ? const Color(0xFF131D33)
                                                : const Color(0xFFF1F5F9),
                                            borderRadius: BorderRadius.circular(6),
                                            border: Border.all(
                                              color: isDark
                                                  ? const Color(0xFF1E293B)
                                                  : const Color(0xFFE2E8F0),
                                            ),
                                          ),
                                          child: Row(
                                            mainAxisSize: MainAxisSize.min,
                                            children: [
                                              Flexible(
                                                child: Text(
                                                  'ID: $studentId',
                                                  style: TextStyle(
                                                    fontSize: 11,
                                                    fontWeight: FontWeight.w600,
                                                    color: isDark
                                                        ? const Color(0xFF38BDF8)
                                                        : const Color(0xFF0284C7),
                                                  ),
                                                  overflow: TextOverflow.ellipsis,
                                                ),
                                              ),
                                              const SizedBox(width: 5),
                                              Icon(
                                                Icons.copy_rounded,
                                                size: 11,
                                                color: isDark
                                                    ? const Color(0xFF38BDF8)
                                                    : const Color(0xFF0284C7),
                                              ),
                                            ],
                                          ),
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 12),

                      // Tap-to-copy UID info capsule
                      Tooltip(
                        message: 'Tap to copy account UID',
                        child: InkWell(
                          borderRadius: BorderRadius.circular(8),
                          onTap: () => _copyToClipboard(
                            context,
                            userUid,
                            'Account UID copied to clipboard.',
                          ),
                          child: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
                            decoration: BoxDecoration(
                              color: isDark ? const Color(0xFF080D1A) : const Color(0xFFF8FAFC),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                              ),
                            ),
                            child: Row(
                              children: [
                                Icon(
                                  Icons.fingerprint_rounded,
                                  size: 14,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    'UID: $userUid',
                                    style: TextStyle(
                                      fontSize: 11,
                                      fontFamily: 'monospace',
                                      color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                    ),
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                                const SizedBox(width: 8),
                                Icon(
                                  Icons.copy_rounded,
                                  size: 13,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 20),

                // 2. EDITABLE PROFILE FIELDS CARD
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: isDark ? const Color(0xFF0D1526) : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                    ),
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: isDark ? 0.25 : 0.05),
                        blurRadius: 10,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Form(
                    key: _formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'Profile Details',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Update your campus identity so recovery desks and students can coordinate handoffs accurately.',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 20),

                        // Full Name Field (Editable)
                        _buildLabel('Full Name', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _nameController,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            hint: 'e.g., Maya Lin',
                            prefixIcon: Icons.person_outline_rounded,
                            isDark: isDark,
                          ),
                          validator: (val) {
                            final trimmed = val?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return 'Please enter your full name.';
                            }
                            if (trimmed.length < 2) {
                              return 'Full name must be at least 2 characters.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Campus Email Field (Read-Only / Disabled)
                        _buildLabel('Campus Email (Immutable in Firestore Rules)', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _emailController,
                          readOnly: true,
                          enabled: false,
                          style: TextStyle(
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            hint: 'campus.email@gmail.com',
                            prefixIcon: Icons.lock_outline_rounded,
                            isDark: isDark,
                            isReadOnly: true,
                          ),
                        ),
                        const SizedBox(height: 6),
                        Text(
                          'Your campus email is permanently linked to your verified authentication credentials.',
                          style: TextStyle(
                            fontSize: 11,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 16),

                        // Student / Staff ID Field (Editable)
                        _buildLabel('Student / Staff ID', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _studentIdController,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            hint: 'e.g., STU-2026-4819',
                            prefixIcon: Icons.badge_outlined,
                            isDark: isDark,
                          ),
                          validator: (val) {
                            final trimmed = val?.trim() ?? '';
                            if (trimmed.isEmpty) {
                              return 'Please enter your student or staff ID.';
                            }
                            if (trimmed.length < 3) {
                              return 'Enter a valid Student / Staff ID (at least 3 characters).';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 16),

                        // Academic Department / Unit Field (Editable)
                        _buildLabel('Academic Department / Unit', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _departmentController,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            hint: 'e.g., Computer Science & Engineering',
                            prefixIcon: Icons.school_outlined,
                            isDark: isDark,
                          ),
                          validator: (val) {
                            if (val == null || val.trim().isEmpty) {
                              return 'Please enter your department or college unit.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 22),

                        // Optional Reach-Out Contact Details
                        Divider(
                          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Optional Reach-Out Contacts',
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w700,
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Used as quick-fill defaults when publishing reports so finders/owners can coordinate directly.',
                          style: TextStyle(
                            fontSize: 11.5,
                            color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                          ),
                        ),
                        const SizedBox(height: 14),

                        _buildLabel('Contact Number (Optional)', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _phoneController,
                          keyboardType: TextInputType.phone,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            hint: 'e.g., +63 917 555 0142',
                            prefixIcon: Icons.phone_outlined,
                            isDark: isDark,
                          ),
                          validator: (val) {
                            final trimmed = val?.trim() ?? '';
                            if (trimmed.isEmpty) return null;
                            final digits = trimmed.replaceAll(RegExp(r'\D'), '');
                            if (digits.length < 7) {
                              return 'Enter a valid phone number or leave blank.';
                            }
                            return null;
                          },
                        ),
                        const SizedBox(height: 14),

                        _buildLabel('Messenger Handle / Link (Optional)', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _messengerController,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            hint: 'e.g., @maya.lin or m.me/maya.lin',
                            prefixIcon: Icons.chat_bubble_outline_rounded,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(height: 14),

                        _buildLabel('Discord Username / Link (Optional)', isDark),
                        const SizedBox(height: 6),
                        TextFormField(
                          controller: _discordController,
                          style: TextStyle(
                            color: isDark ? Colors.white : const Color(0xFF0F172A),
                            fontSize: 14,
                          ),
                          decoration: _inputDecoration(
                            hint: 'e.g., mayalin#0420 or discord.gg/...',
                            prefixIcon: Icons.forum_outlined,
                            isDark: isDark,
                          ),
                        ),
                        const SizedBox(height: 24),

                        // 3. SUBMISSION COUNT & SAVE ACTION ROW
                        StreamBuilder<List<ItemModel>>(
                          initialData: dbService.getCachedUserReports(userUid),
                          stream: dbService.streamUserReports(userUid),
                          builder: (context, snapshot) {
                            final reportCount = snapshot.data?.length ?? 0;

                            return Container(
                              padding: const EdgeInsets.all(14),
                              decoration: BoxDecoration(
                                color: isDark ? const Color(0xFF080D1A) : const Color(0xFFF8FAFC),
                                borderRadius: BorderRadius.circular(12),
                                border: Border.all(
                                  color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                                ),
                              ),
                              child: LayoutBuilder(
                                builder: (context, constraints) {
                                  final stackAction = constraints.maxWidth < 460;
                                  final countSummary = Row(
                                    children: [
                                      Container(
                                        padding: const EdgeInsets.all(8),
                                        decoration: BoxDecoration(
                                          color: const Color(0xFF38BDF8).withValues(alpha: 0.12),
                                          borderRadius: BorderRadius.circular(8),
                                        ),
                                        child: const Icon(
                                          Icons.assignment_turned_in_outlined,
                                          size: 18,
                                          color: Color(0xFF38BDF8),
                                        ),
                                      ),
                                      const SizedBox(width: 10),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment: CrossAxisAlignment.start,
                                          children: [
                                            Text(
                                              'Reports submitted by you: $reportCount',
                                              style: TextStyle(
                                                fontSize: 13,
                                                fontWeight: FontWeight.w700,
                                                color: isDark
                                                    ? Colors.white
                                                    : const Color(0xFF0F172A),
                                              ),
                                            ),
                                            const SizedBox(height: 2),
                                            Text(
                                              'Live campus activity',
                                              style: TextStyle(
                                                fontSize: 11,
                                                color: isDark
                                                    ? const Color(0xFF94A3B8)
                                                    : const Color(0xFF64748B),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  );

                                  final updateCta = FilledButton.icon(
                                    style: FilledButton.styleFrom(
                                      backgroundColor: const Color(0xFF2563EB),
                                      foregroundColor: Colors.white,
                                      minimumSize: const Size(0, 46),
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 18,
                                        vertical: 12,
                                      ),
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(10),
                                      ),
                                    ),
                                    onPressed: _isUpdating ? null : _handleUpdateProfile,
                                    icon: _isUpdating
                                        ? const SizedBox(
                                            width: 14,
                                            height: 14,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                              color: Colors.white,
                                            ),
                                          )
                                        : const Icon(Icons.save_rounded, size: 16),
                                    label: Text(
                                      _isUpdating ? 'Saving...' : 'Update Profile',
                                      style: const TextStyle(
                                        fontSize: 13,
                                        fontWeight: FontWeight.w700,
                                      ),
                                    ),
                                  );

                                  if (stackAction) {
                                    return Column(
                                      crossAxisAlignment: CrossAxisAlignment.stretch,
                                      children: [
                                        countSummary,
                                        const SizedBox(height: 12),
                                        updateCta,
                                      ],
                                    );
                                  }

                                  return Row(
                                    children: [
                                      Expanded(child: countSummary),
                                      const SizedBox(width: 12),
                                      updateCta,
                                    ],
                                  );
                                },
                              ),
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // 4. PREFERENCES & QUICK ACTIONS CARD
                Material(
                  color: isDark ? const Color(0xFF0D1526) : Colors.white,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(16),
                    side: BorderSide(
                      color: isDark ? const Color(0xFF1E293B) : const Color(0xFFE2E8F0),
                    ),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      children: [
                        ValueListenableBuilder<bool>(
                          valueListenable: isDarkModeNotifier,
                          builder: (context, darkVal, _) {
                            return SwitchListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                'Dark Theme Interface',
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w600,
                                  color: isDark ? Colors.white : const Color(0xFF0F172A),
                                ),
                              ),
                              subtitle: Text(
                                darkVal ? 'Dark Navy campus theme active' : 'Light theme active',
                                style: TextStyle(
                                  fontSize: 12,
                                  color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
                                ),
                              ),
                              secondary: Container(
                                padding: const EdgeInsets.all(8),
                                decoration: BoxDecoration(
                                  color: darkVal
                                      ? const Color(0xFF1E293B)
                                      : const Color(0xFFF1F5F9),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Icon(
                                  darkVal ? Icons.dark_mode_rounded : Icons.light_mode_rounded,
                                  color: darkVal ? const Color(0xFF38BDF8) : const Color(0xFFD97706),
                                  size: 18,
                                ),
                              ),
                              value: darkVal,
                              onChanged: (val) => isDarkModeNotifier.value = val,
                            );
                          },
                        ),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, bool isDark) {
    return Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w700,
        letterSpacing: 0.2,
        color: isDark ? const Color(0xFFCBD5E1) : const Color(0xFF334155),
      ),
    );
  }

  InputDecoration _inputDecoration({
    required String hint,
    required IconData prefixIcon,
    required bool isDark,
    bool isReadOnly = false,
  }) {
    return InputDecoration(
      hintText: hint,
      hintStyle: TextStyle(
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
        fontSize: 13,
      ),
      prefixIcon: Icon(
        prefixIcon,
        size: 18,
        color: isDark ? const Color(0xFF94A3B8) : const Color(0xFF64748B),
      ),
      filled: true,
      fillColor: isReadOnly
          ? (isDark ? const Color(0xFF080D1A) : const Color(0xFFF1F5F9))
          : (isDark ? const Color(0xFF0B1220) : const Color(0xFFF8FAFC)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFCBD5E1),
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF1E293B) : const Color(0xFFCBD5E1),
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: isDark ? const Color(0xFF1E293B).withValues(alpha: 0.5) : const Color(0xFFE2E8F0),
        ),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: const BorderSide(
          color: Color(0xFF3B82F6),
          width: 1.5,
        ),
      ),
    );
  }
}
