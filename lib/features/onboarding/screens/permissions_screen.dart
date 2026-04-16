// lib/features/onboarding/screens/permissions_screen.dart (FIXED)

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:lucide_flutter/lucide_flutter.dart';
import 'package:permission_handler/permission_handler.dart' as ph;
import 'package:walkmate/features/onboarding/providers/onboarding_provider.dar.dart' show onboardingProvider;
import '../../../core/constants/app_colors.dart';

enum PermissionState { pending, granted, denied }

class PermissionItem {
  final IconData icon;
  final String title;
  final String description;
  final bool isRequired;
  PermissionState status;

  PermissionItem({
    required this.icon,
    required this.title,
    required this.description,
    required this.isRequired,
    this.status = PermissionState.pending,
  });
}

class PermissionsScreen extends ConsumerStatefulWidget {
  const PermissionsScreen({super.key});

  @override
  ConsumerState<PermissionsScreen> createState() => _PermissionsScreenState();
}

class _PermissionsScreenState extends ConsumerState<PermissionsScreen> {
  bool _isLoading = false;

  final List<PermissionItem> _permissions = [
    PermissionItem(
      icon: LucideIcons.mapPin,
      title: 'Location',
      description: 'Required for GPS distance tracking',
      isRequired: true,
    ),
    PermissionItem(
      icon: LucideIcons.activity,
      title: 'Activity Recognition',
      description: 'Detects walking vs driving',
      isRequired: false,
    ),
    PermissionItem(
      icon: LucideIcons.bell,
      title: 'Notifications',
      description: 'Streak reminders & milestones',
      isRequired: false,
    ),
  ];

  @override
  void initState() {
    super.initState();
    _checkCurrentPermissions();
  }

  Future<void> _checkCurrentPermissions() async {
    final locationStatus = await ph.Permission.locationWhenInUse.status;
    final activityStatus = await ph.Permission.activityRecognition.status;
    final notificationStatus = await ph.Permission.notification.status;

    setState(() {
      _permissions[0].status = _mapStatus(locationStatus);
      _permissions[1].status = _mapStatus(activityStatus);
      _permissions[2].status = _mapStatus(notificationStatus);
    });
  }

  PermissionState _mapStatus(ph.PermissionStatus status) {
    if (status.isGranted) {
      return PermissionState.granted;
    } else if (status.isDenied || status.isPermanentlyDenied) {
      return PermissionState.denied;
    }
    return PermissionState.pending;
  }

  Future<void> _requestAllPermissions() async {
    HapticFeedback.lightImpact();
    setState(() => _isLoading = true);

    final locationStatus = await ph.Permission.locationWhenInUse.request();
    setState(() {
      _permissions[0].status = _mapStatus(locationStatus);
    });

    if (locationStatus.isGranted) {
      await ph.Permission.locationAlways.request();
    }

    final activityStatus = await ph.Permission.activityRecognition.request();
    setState(() {
      _permissions[1].status = _mapStatus(activityStatus);
    });

    final notificationStatus = await ph.Permission.notification.request();
    setState(() {
      _permissions[2].status = _mapStatus(notificationStatus);
    });

    setState(() => _isLoading = false);

    if (_permissions[0].status != PermissionState.granted) {
      _showLocationRequiredDialog();
      return;
    }

    await _saveAndNavigate();
  }

  Future<void> _saveAndNavigate() async {
    final userId = await ref.read(onboardingProvider.notifier).saveToDatabase();
    if (userId > 0 && mounted) {
      context.go('/home');
    }
  }

  void _showLocationRequiredDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.bgCard,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Location Required',
          style: GoogleFonts.poppins(
            fontSize: 18,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'WalkMate needs location access to track your walking distance and route. Please grant location permission in Settings.',
          style: GoogleFonts.inter(
            fontSize: 14,
            fontWeight: FontWeight.w400,
            color: AppColors.textSecondary,
            height: 1.6,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: Text(
              'Cancel',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w500,
                color: AppColors.textMuted,
              ),
            ),
          ),
          TextButton(
            onPressed: () {
              Navigator.of(context).pop();
              ph.openAppSettings();
            },
            child: Text(
              'Open Settings',
              style: GoogleFonts.inter(
                fontSize: 14,
                fontWeight: FontWeight.w600,
                color: AppColors.primary,
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;

    return Scaffold(
      backgroundColor: AppColors.bgDark,
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: screenWidth,
              height: 3,
              color: AppColors.bgCard,
              child: Align(
                alignment: Alignment.centerLeft,
                child: Container(
                  width: screenWidth * 0.75,
                  height: 3,
                  decoration: const BoxDecoration(
                    gradient: LinearGradient(
                      colors: AppColors.primaryGradient,
                    ),
                  ),
                ),
              ),
            ),
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SizedBox(height: 24),
                    Text(
                      'Grant permissions',
                      style: GoogleFonts.poppins(
                        fontSize: 26,
                        fontWeight: FontWeight.w700,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'WalkMate needs these to track your walks accurately.',
                      style: GoogleFonts.inter(
                        fontSize: 14,
                        fontWeight: FontWeight.w400,
                        color: AppColors.textMuted,
                      ),
                    ),
                    const SizedBox(height: 32),
                    ...List.generate(
                      _permissions.length,
                          (index) => _buildPermissionCard(_permissions[index]),
                    ),
                    const SizedBox(height: 40),
                  ],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: GestureDetector(
                onTap: _isLoading ? null : _requestAllPermissions,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: AppColors.primaryGradient,
                    ),
                    borderRadius: BorderRadius.circular(14),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withOpacity(0.3),
                        blurRadius: 12,
                        offset: const Offset(0, 4),
                      ),
                    ],
                  ),
                  child: Center(
                    child: _isLoading
                        ? const SizedBox(
                      height: 20,
                      width: 20,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        valueColor: AlwaysStoppedAnimation<Color>(
                          AppColors.textPrimary,
                        ),
                      ),
                    )
                        : Text(
                      'Grant All Permissions',
                      style: GoogleFonts.poppins(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPermissionCard(PermissionItem permission) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.bgCard,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: AppColors.primary.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: Icon(
                permission.icon,
                size: 24,
                color: AppColors.primary,
              ),
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  permission.title,
                  style: GoogleFonts.poppins(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  permission.description,
                  style: GoogleFonts.inter(
                    fontSize: 12,
                    fontWeight: FontWeight.w400,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          _buildStatusBadge(permission),
        ],
      ),
    );
  }

  Widget _buildStatusBadge(PermissionItem permission) {
    Color bgColor;
    Color textColor;
    String text;

    switch (permission.status) {
      case PermissionState.granted:
        bgColor = AppColors.success.withOpacity(0.2);
        textColor = AppColors.success;
        text = 'Granted';
        break;
      case PermissionState.denied:
        bgColor = AppColors.error.withOpacity(0.2);
        textColor = AppColors.error;
        text = 'Denied';
        break;
      case PermissionState.pending:
        bgColor = permission.isRequired
            ? AppColors.amber.withOpacity(0.2)
            : AppColors.textMuted.withOpacity(0.2);
        textColor = permission.isRequired ? AppColors.amber : AppColors.textMuted;
        text = permission.isRequired ? 'Required' : 'Recommended';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: bgColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Text(
        text,
        style: GoogleFonts.inter(
          fontSize: 11,
          fontWeight: FontWeight.w600,
          color: textColor,
        ),
      ),
    );
  }
}